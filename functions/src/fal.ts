import { logger } from 'firebase-functions';
import { randomUUID } from 'crypto';
import { db } from './admin';
import { FAL_API_KEY, FAL_WEBHOOK_SECRET, isEmulator, isFakeFal, projectId, REGION } from './config';
import type { FalInput } from './pricing';

/** Where a fal result goes: a post, or one slot of a live. */
export type FalTarget = { kind: 'post'; id: string } | { kind: 'liveClip'; id: string; slot: number };

export interface FalSubmission {
  requestId: string;
  statusUrl: string | null;
  responseUrl: string | null;
}

export type FalOutcome =
  | { ok: true; videoUrl: string; expandedPrompt: string | null }
  | { ok: false; error: string };

/** Body fal POSTs to the webhook (and the fake mode imitates). */
export interface FalWebhookBody {
  request_id?: string;
  gateway_request_id?: string;
  status?: string;
  payload?: unknown;
  error?: unknown;
  payload_error?: unknown;
}

const QUEUE = 'https://queue.fal.run';

export function webhookUrl(target: FalTarget): string {
  const params = new URLSearchParams({
    secret: FAL_WEBHOOK_SECRET.value(),
    kind: target.kind,
    id: target.id,
  });
  if (target.kind === 'liveClip') params.set('slot', String(target.slot));
  return `https://${REGION}-${projectId()}.cloudfunctions.net/falWebhook?${params.toString()}`;
}

/**
 * Submits a job to the fal queue with a webhook (same as Genso).
 * In the emulator fal is never called: with FAKE_FAL=1 the job completes
 * with a seeded video, otherwise the submit fails.
 */
export async function submitToFal(
  endpoint: string,
  input: FalInput,
  target: FalTarget,
  fake: { videoUrl?: string | null } = {},
): Promise<FalSubmission> {
  if (isFakeFal()) return fakeSubmit(endpoint, input, target, fake.videoUrl ?? null);
  if (isEmulator()) {
    throw new Error('fal is disabled in the emulator. Set FAKE_FAL=1 in functions/.env.local.');
  }
  const apiKey = FAL_API_KEY.value();
  if (!apiKey) throw new Error('FAL_API_KEY is not set.');

  const res = await fetch(
    `${QUEUE}/${endpoint}?fal_webhook=${encodeURIComponent(webhookUrl(target))}`,
    {
      method: 'POST',
      headers: { Authorization: `Key ${apiKey}`, 'Content-Type': 'application/json' },
      body: JSON.stringify(input),
      signal: AbortSignal.timeout(30_000),
    },
  );
  if (!res.ok) {
    const text = (await res.text()).slice(0, 500);
    throw new Error(`fal submit failed (${res.status}): ${text}`);
  }
  const data = (await res.json()) as { request_id?: string; status_url?: string; response_url?: string };
  if (!data.request_id) throw new Error('fal submit returned no request_id.');
  logger.info('fal submitted', { endpoint, target: { ...target }, requestId: data.request_id });
  return {
    requestId: data.request_id,
    statusUrl: data.status_url ?? null,
    responseUrl: data.response_url ?? null,
  };
}

function messageOf(v: unknown): string | null {
  if (v == null) return null;
  if (typeof v === 'string') return v || null;
  if (Array.isArray(v)) {
    const parts = v.map((x) => messageOf(x)).filter((x): x is string => !!x);
    return parts.length ? parts.join('; ') : null;
  }
  if (typeof v === 'object') {
    const o = v as Record<string, unknown>;
    return messageOf(o.msg) ?? messageOf(o.message) ?? messageOf(o.detail) ?? messageOf(o.error) ?? JSON.stringify(o);
  }
  return String(v);
}

/** Output object (`payload` of a webhook, or the queue result) → outcome. */
export function outcomeFromOutput(output: unknown): FalOutcome {
  const o = (output ?? {}) as {
    video?: { url?: unknown };
    expanded_prompt?: unknown;
    actual_prompt?: unknown;
    detail?: unknown;
  };
  const url = o.video?.url;
  if (typeof url === 'string' && url) {
    // H3 returns `expanded_prompt`, Wan returns `actual_prompt`.
    const rewritten = typeof o.expanded_prompt === 'string' ? o.expanded_prompt : o.actual_prompt;
    const expanded = typeof rewritten === 'string' && rewritten.trim() ? rewritten.trim() : null;
    return { ok: true, videoUrl: url, expandedPrompt: expanded };
  }
  return { ok: false, error: messageOf(o.detail) ?? 'Generation finished without a video.' };
}

/**
 * Parses a fal webhook body (Genso's handler, plus `payload_error`):
 *   OK:    { status: "OK", request_id, payload: { video: { url }, expanded_prompt? } }
 *   ERROR: { status: "ERROR", request_id, error, payload: { detail } }
 *   OK but the payload could not be serialized: { payload: null, payload_error }
 */
export function parseWebhookBody(body: FalWebhookBody): FalOutcome {
  const status = String(body.status ?? '').toUpperCase();
  if (status === 'OK') {
    if (body.payload == null && body.payload_error != null) {
      return { ok: false, error: messageOf(body.payload_error) ?? 'fal payload error.' };
    }
    return outcomeFromOutput(body.payload);
  }
  const detail = (body.payload as { detail?: unknown } | null | undefined)?.detail;
  return {
    ok: false,
    error: messageOf(body.error) ?? messageOf(detail) ?? messageOf(body.payload_error) ?? 'Generation failed.',
  };
}

export type FalPoll = { state: 'pending'; falStatus: string } | { state: 'done'; outcome: FalOutcome };

/** Safety net: asks fal for the status/result of a queued request. */
export async function pollFal(statusUrl: string, responseUrl: string): Promise<FalPoll> {
  if (isEmulator()) return { state: 'pending', falStatus: 'EMULATOR' };
  const headers = { Authorization: `Key ${FAL_API_KEY.value()}` };
  const statusRes = await fetch(statusUrl, { headers, signal: AbortSignal.timeout(20_000) });
  if (!statusRes.ok) return { state: 'pending', falStatus: `HTTP_${statusRes.status}` };
  const status = ((await statusRes.json()) as { status?: string }).status ?? 'UNKNOWN';
  if (status !== 'COMPLETED') return { state: 'pending', falStatus: status };

  const resultRes = await fetch(responseUrl, { headers, signal: AbortSignal.timeout(20_000) });
  const result = (await resultRes.json().catch(() => null)) as unknown;
  if (!resultRes.ok) {
    if (resultRes.status >= 500) return { state: 'pending', falStatus: `RESULT_HTTP_${resultRes.status}` };
    const detail = (result as { detail?: unknown } | null)?.detail;
    return { state: 'done', outcome: { ok: false, error: messageOf(detail) ?? `fal result ${resultRes.status}` } };
  }
  return { state: 'done', outcome: outcomeFromOutput(result) };
}

// ── Emulator-only fake fal ─────────────────────────────────────────────────

const FAKE_DELAY_MS = { post: 6_000, liveClip: 2_000 } as const;

async function pickSeededVideo(seed: string): Promise<string | null> {
  const snap = await db().collection('posts').where('isSeed', '==', true).limit(30).get();
  const urls = snap.docs.map((d) => d.get('videoUrl')).filter((u): u is string => typeof u === 'string' && !!u);
  if (!urls.length) return null;
  let h = 0;
  for (const ch of seed) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
  return urls[h % urls.length];
}

function fakeSubmit(
  endpoint: string,
  input: FalInput,
  target: FalTarget,
  hintVideoUrl: string | null,
): FalSubmission {
  if (!isFakeFal()) throw new Error('fake fal outside the emulator');
  const requestId = `fake-${randomUUID()}`;
  const prompt = typeof input.prompt === 'string' ? input.prompt : '';
  logger.info('FAKE_FAL: not calling fal', { endpoint, target: { ...target }, requestId });

  setTimeout(() => {
    void (async () => {
      // Put FAKE_FAL_ERROR in a prompt to test the error + refund path.
      const forceError = prompt.includes('FAKE_FAL_ERROR');
      const videoUrl = forceError ? null : hintVideoUrl ?? (await pickSeededVideo(prompt + requestId));
      const body: FalWebhookBody = videoUrl
        ? {
            request_id: requestId,
            status: 'OK',
            payload: {
              video: { url: videoUrl },
              // Only the H3 Max endpoints return expanded_prompt.
              ...(endpoint.startsWith('minimax/') ? { expanded_prompt: prompt } : {}),
            },
          }
        : {
            request_id: requestId,
            status: 'ERROR',
            error: forceError
              ? 'FAKE_FAL: forced error (prompt contains FAKE_FAL_ERROR).'
              : 'FAKE_FAL: no seeded video found. Run `npm run seed:emulator` first.',
          };
      const { processFalCallback } = await import('./completion');
      const result = await processFalCallback(target, body);
      logger.info('FAKE_FAL: completed', { target: { ...target }, requestId, result });
    })().catch((err) => logger.error('FAKE_FAL completion failed', err));
  }, FAKE_DELAY_MS[target.kind]);

  return { requestId, statusUrl: null, responseUrl: null };
}

// ── Synchronous step (Spells image edit, same as Genso) ───────────────────

/**
 * Submits to the fal queue without a webhook and polls until it finishes
 * (Genso's nano-banana step: every 5 s, at most 90 s). Returns fal's output.
 * In fake-fal mode it returns `fakeOutput` without calling fal.
 */
export async function runFalAndWait(
  endpoint: string,
  input: FalInput,
  opts: { maxWaitMs?: number; pollMs?: number; fakeOutput?: unknown } = {},
): Promise<unknown> {
  if (isFakeFal()) {
    logger.info('FAKE_FAL: not calling fal (sync step)', { endpoint });
    return opts.fakeOutput ?? {};
  }
  if (isEmulator()) {
    throw new Error('fal is disabled in the emulator. Set FAKE_FAL=1 in functions/.env.local.');
  }
  const apiKey = FAL_API_KEY.value();
  if (!apiKey) throw new Error('FAL_API_KEY is not set.');
  const headers = { Authorization: `Key ${apiKey}`, 'Content-Type': 'application/json' };

  const submit = await fetch(`${QUEUE}/${endpoint}`, {
    method: 'POST',
    headers,
    body: JSON.stringify(input),
    signal: AbortSignal.timeout(30_000),
  });
  if (!submit.ok) throw new Error(`fal submit failed (${submit.status}): ${(await submit.text()).slice(0, 300)}`);
  const sub = (await submit.json()) as { request_id?: string; status_url?: string; response_url?: string };
  if (!sub.status_url || !sub.response_url) throw new Error('fal submit returned no status url.');
  logger.info('fal submitted (sync step)', { endpoint, requestId: sub.request_id });

  const maxWait = opts.maxWaitMs ?? 90_000;
  const pollMs = opts.pollMs ?? 5_000;
  const start = Date.now();
  while (Date.now() - start < maxWait) {
    await new Promise((r) => setTimeout(r, pollMs));
    const st = await fetch(sub.status_url, { headers, signal: AbortSignal.timeout(15_000) }).catch(() => null);
    if (!st || !st.ok) continue;
    const status = ((await st.json()) as { status?: string }).status;
    if (status === 'COMPLETED') {
      const res = await fetch(sub.response_url, { headers, signal: AbortSignal.timeout(20_000) });
      const out = (await res.json().catch(() => null)) as unknown;
      if (!res.ok) throw new Error(`fal result failed (${res.status}): ${messageOf((out as { detail?: unknown })?.detail) ?? ''}`);
      return out;
    }
    if (status === 'FAILED' || status === 'ERROR') throw new Error(`fal ${endpoint} failed.`);
  }
  throw new Error(`fal ${endpoint} timed out.`);
}
