import { logger } from 'firebase-functions';
import { db } from './admin';
import { FAL_API_KEY, isEmulator } from './config';
import { REEL_MODELS, type ReelModelId } from './pricing';

/**
 * "Auto" model suggestion: a small LLM on fal (fal-ai/any-llm, flat
 * $0.001 per request) reads the prompt and picks one reel model with a short
 * reason. The app shows it in a pop-up; the user accepts or picks another.
 * If the LLM fails, times out or answers something invalid, keyword rules
 * decide, so Auto never blocks. See docs/backend-contract.md "Auto suggestion".
 */

export const RECOMMEND_ENDPOINT = 'fal-ai/any-llm';
export const RECOMMEND_LLM = 'google/gemini-2.5-flash';
const TIMEOUT_MS = 8_000;

/** What the LLM knows about each model (strengths, sound, coins). */
const GUIDE: Record<ReelModelId, string> = {
  'grok-lite': 'cheapest; quick rough drafts; has sound',
  'h3-max-turbo': 'very fast and cheap; decent motion; silent',
  'pixverse-v6': 'stylized, anime and cartoon looks, dynamic motion; has sound',
  'h3-max': 'balanced default; cinematic, good prompt following; silent',
  'gemini-omni-flash': 'good all-rounder with built-in sound, ambience and music',
  'wan-3': 'rich detailed scenes, many elements; has sound',
  'kling-3-standard': 'lifelike people and natural motion; has sound',
  'grok-1.5': 'sharper detail and realism; has sound',
  'kling-3-pro': "Kling's best human motion and faces, dialogue; has sound",
  'flux-3-max': 'very cinematic look and lighting; has sound',
  'veo-3.1-fast': 'Google Veo, strong realism and speech/lip sync, 6 s; has sound',
  'veo-3.1': 'top quality realism, speech and lip sync, 6 s; very expensive; has sound',
};

const SOUND_WORDS =
  /\b(say|says|said|saying|talk|talks|talking|speak|speaks|speech|dialogue|conversation|interview|sing|sings|singing|song|music|musical|concert|rap|voice|narrat\w*|sound|sounds|asmr|laugh\w*|scream\w*|shout\w*|whisper\w*|podcast|crowd cheer\w*|applause)\b/i;
const STYLIZED_WORDS = /\b(anime|cartoon|pixar|3d animation|claymation|comic|manga|cel[- ]shaded|toon)\b/i;

export interface Recommendation {
  model: ReelModelId;
  reason: string;
  source: 'llm' | 'rules';
}

/** Keyword fallback: sound → an audio model, stylized → PixVerse, else H3 Max. */
export function rulePick(prompt: string): Recommendation {
  if (SOUND_WORDS.test(prompt)) {
    return { model: 'gemini-omni-flash', reason: 'Your idea needs sound, and this model makes it.', source: 'rules' };
  }
  if (STYLIZED_WORDS.test(prompt)) {
    return { model: 'pixverse-v6', reason: 'Great at stylized and animated looks.', source: 'rules' };
  }
  return { model: 'h3-max', reason: 'A strong all-round pick for cinematic reels.', source: 'rules' };
}

export function systemPrompt(): string {
  const lines = (Object.keys(GUIDE) as ReelModelId[]).map(
    (id) => `- ${id} (${REEL_MODELS[id].coins} coins): ${GUIDE[id]}`,
  );
  return [
    'You pick the best text-to-video model for a short vertical social reel.',
    'Models (id, price, strengths):',
    ...lines,
    'Rules:',
    '- Choose the cheapest model that will do this prompt well.',
    '- Choose a model with sound only if the prompt implies speech, singing, music or important sound. Having sound is never a reason on its own.',
    '- For realistic or cinematic scenes without important sound, prefer h3-max.',
    '- Use pixverse-v6 only for stylized looks (anime, cartoon, 3D animation).',
    '- Use premium models only for realistic people, faces, dialogue or demanding cinematic shots.',
    '- Never choose veo-3.1 unless the prompt clearly asks for the very highest quality.',
    'The reason is shown to the user next to the model name: do not mention model names or ids in it; say why this prompt suits it.',
    'Answer with JSON only, no other text: {"model":"<id>","reason":"<one short sentence for the user, max 12 words>"}',
  ].join('\n');
}

/** Pulls {"model","reason"} out of the LLM text; null if unusable. */
export function parseRecommendation(output: unknown): Recommendation | null {
  if (typeof output !== 'string') return null;
  const match = /\{[\s\S]*\}/.exec(output);
  if (!match) return null;
  try {
    const obj = JSON.parse(match[0]) as { model?: unknown; reason?: unknown };
    const model = typeof obj.model === 'string' ? obj.model.trim() : '';
    if (!Object.prototype.hasOwnProperty.call(REEL_MODELS, model)) return null;
    let reason = typeof obj.reason === 'string' ? obj.reason.replace(/\s+/g, ' ').trim() : '';
    if (!reason) reason = 'The best fit for this idea.';
    if (reason.length > 120) reason = `${reason.slice(0, 117).trimEnd()}…`;
    return { model: model as ReelModelId, reason, source: 'llm' };
  } catch {
    return null;
  }
}

/**
 * Per-user cap on LLM suggestions: each one costs real fal credit while the
 * user pays nothing, so a script could otherwise drain the account. Over the
 * cap the keyword rules answer (free), so Auto keeps working.
 * State: rateLimits/{uid} { recommendWindowStart (ms), recommendCount }.
 */
export const RECOMMEND_LIMIT_PER_HOUR = 30;
const WINDOW_MS = 60 * 60 * 1000;

export interface WindowState {
  windowStart: number;
  count: number;
}

/** Fixed one-hour window: allowed while count < limit. Pure for tests. */
export function takeFromWindow(
  prev: Partial<WindowState> | undefined,
  now: number,
  limit: number = RECOMMEND_LIMIT_PER_HOUR,
): { allowed: boolean; next: WindowState } {
  const start = typeof prev?.windowStart === 'number' ? prev.windowStart : 0;
  const count = typeof prev?.count === 'number' ? prev.count : 0;
  if (now - start >= WINDOW_MS) return { allowed: true, next: { windowStart: now, count: 1 } };
  if (count >= limit) return { allowed: false, next: { windowStart: start, count } };
  return { allowed: true, next: { windowStart: start, count: count + 1 } };
}

/** Takes one LLM suggestion slot for `uid`; false when over the cap. */
export async function takeRecommendSlot(uid: string, now: number = Date.now()): Promise<boolean> {
  const ref = db().collection('rateLimits').doc(uid);
  try {
    return await db().runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const { allowed, next } = takeFromWindow(
        { windowStart: snap.get('recommendWindowStart'), count: snap.get('recommendCount') },
        now,
      );
      if (allowed) {
        tx.set(ref, { recommendWindowStart: next.windowStart, recommendCount: next.count }, { merge: true });
      }
      return allowed;
    });
  } catch (err) {
    // If the counter itself fails, don't spend fal credit blindly.
    logger.warn('auto suggestion: rate limit check failed', { error: String(err).slice(0, 200) });
    return false;
  }
}

/** LLM suggestion with keyword fallback. Never throws. */
export async function recommendReelModel(prompt: string): Promise<Recommendation> {
  if (isEmulator()) return rulePick(prompt); // fal is never called from the emulator
  try {
    const apiKey = FAL_API_KEY.value();
    if (!apiKey) return rulePick(prompt);
    const res = await fetch(`https://fal.run/${RECOMMEND_ENDPOINT}`, {
      method: 'POST',
      headers: { Authorization: `Key ${apiKey}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: RECOMMEND_LLM,
        system_prompt: systemPrompt(),
        prompt: `Video prompt: """${prompt}"""`,
        temperature: 0.2,
        max_tokens: 120,
      }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!res.ok) {
      logger.warn('auto suggestion: fal error', { status: res.status, body: (await res.text()).slice(0, 300) });
      return rulePick(prompt);
    }
    const data = (await res.json()) as { output?: unknown };
    const rec = parseRecommendation(data.output);
    if (!rec) logger.warn('auto suggestion: unusable LLM output', { output: String(data.output).slice(0, 300) });
    return rec ?? rulePick(prompt);
  } catch (err) {
    logger.warn('auto suggestion failed, using rules', { error: String(err).slice(0, 300) });
    return rulePick(prompt);
  }
}
