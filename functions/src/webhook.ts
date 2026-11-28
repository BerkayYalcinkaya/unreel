import { onRequest } from 'firebase-functions/https';
import { logger } from 'firebase-functions';
import { timingSafeEqual } from 'crypto';
import { FAL_WEBHOOK_SECRET, REGION } from './config';
import { processFalCallback } from './completion';
import type { FalTarget, FalWebhookBody } from './fal';
import { errorMessage } from './util';

function sameSecret(got: string, expected: string): boolean {
  const a = Buffer.from(got);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

function targetFrom(query: Record<string, unknown>): FalTarget | null {
  const kind = String(query.kind ?? '');
  const id = String(query.id ?? '');
  if (!/^[A-Za-z0-9_-]{1,128}$/.test(id)) return null;
  if (kind === 'post') return { kind, id };
  if (kind === 'liveClip') {
    const slot = Number(query.slot);
    return Number.isInteger(slot) && slot >= 0 ? { kind, id, slot } : null;
  }
  return null;
}

/**
 * fal queue webhook:
 * POST /falWebhook?secret=…&kind=post|liveClip&id=…&slot=…
 * 2xx = handled (or nothing to do); 5xx = fal retries.
 */
export const falWebhook = onRequest(
  {
    region: REGION,
    secrets: [FAL_WEBHOOK_SECRET],
    memory: '1GiB',
    timeoutSeconds: 300,
    concurrency: 4, // each request may hold a video + ffmpeg in memory
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).send('Method Not Allowed');
      return;
    }
    const expected = FAL_WEBHOOK_SECRET.value();
    const got = typeof req.query.secret === 'string' ? req.query.secret : '';
    if (!expected || !got || !sameSecret(got, expected)) {
      logger.warn('falWebhook: bad secret');
      res.status(403).send('Forbidden');
      return;
    }
    const target = targetFrom(req.query as Record<string, unknown>);
    if (!target) {
      res.status(400).send('Bad target');
      return;
    }
    const body = (req.body && typeof req.body === 'object' ? req.body : {}) as FalWebhookBody;
    logger.info('falWebhook', { target: { ...target }, requestId: body.request_id, status: body.status });
    try {
      const result = await processFalCallback(target, body);
      res.status(result.status).send(result.message);
    } catch (err) {
      logger.error('falWebhook failed', { target: { ...target }, error: errorMessage(err) });
      res.status(500).send('Internal error');
    }
  },
);
