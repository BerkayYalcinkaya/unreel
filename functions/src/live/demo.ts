/**
 * Demo live (contract: "Demo live (presentation only)"). A live with
 * `isDemo: true` never calls fal: viewer prompts are answered at once with the
 * best-matching scene from `demoScenes`.
 */
import { CLIP_SECONDS } from '../config';

export interface DemoScene {
  videoUrl: string;
  prompt: string;
  thumbnailUrl?: string | null;
  tags?: string[];
}

const STOP_WORDS = new Set([
  'the', 'and', 'with', 'make', 'add', 'please', 'pls', 'into', 'turn', 'some', 'more', 'now', 'let', 'lets',
  'can', 'you', 'her', 'his', 'him', 'them', 'its', 'put', 'give', 'want', 'show', 'this', 'that', 'from',
  'for', 'over', 'like', 'very', 'just', 'again', 'next', 'then', 'there', 'what', 'about', 'style', 'mode',
  'scene', 'one', 'are', 'was', 'all', 'get', 'out', 'up', 'to', 'of', 'in', 'on', 'it', 'is', 'be', 'me',
  'my', 'our', 'an', 'at', 'by', 'do', 'go', 'so', 'or', 'as', 'we', 'us', 'he', 'she',
]);

/** Lower-cased content words of a text (punctuation and stop words dropped). */
export function contentWords(text: string): string[] {
  return text
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .split(/\s+/)
    .filter((w) => w.length > 1 && !STOP_WORDS.has(w));
}

const near = (a: string, b: string) => a.length > 3 && b.length > 3 && (a.startsWith(b) || b.startsWith(a));

/** Keyword score of a scene for a request: tags weigh most, then prompt words. */
export function sceneScore(words: string[], scene: DemoScene): number {
  const tags = (scene.tags ?? []).map((t) => t.toLowerCase());
  const promptWords = new Set(contentWords(scene.prompt));
  let score = 0;
  for (const w of words) {
    for (const t of tags) score += t === w ? 3 : near(t, w) ? 1 : 0;
    if (promptWords.has(w)) score += 2;
    else if ([...promptWords].some((p) => near(p, w))) score += 1;
  }
  return score;
}

/**
 * Best keyword match for a viewer request. Scenes whose videoUrl is in
 * `exclude` (what is playing) are never picked unless nothing else exists;
 * no match → a random scene from the rest.
 */
export function matchDemoScene(
  request: string,
  scenes: DemoScene[],
  exclude: Set<string> = new Set(),
  rand: () => number = Math.random,
): DemoScene | null {
  const valid = scenes.filter((s) => s && typeof s.videoUrl === 'string' && s.videoUrl && typeof s.prompt === 'string');
  const pool = valid.filter((s) => !exclude.has(s.videoUrl));
  const candidates = pool.length ? pool : valid;
  if (!candidates.length) return null;

  const words = contentWords(request);
  let best: DemoScene[] = [];
  let bestScore = 0;
  for (const s of candidates) {
    const score = sceneScore(words, s);
    if (score > bestScore) {
      bestScore = score;
      best = [s];
    } else if (score === bestScore && score > 0) {
      best.push(s);
    }
  }
  const from = best.length ? best : candidates;
  return from[Math.min(from.length - 1, Math.floor(rand() * from.length))];
}

/** Slot playing at `nowMs` (slot n plays from startedAt + n × 5 s). */
export function slotAt(startedAtMs: number, nowMs: number): number {
  return Math.max(0, Math.floor((nowMs - startedAtMs) / (CLIP_SECONDS * 1000)));
}

/**
 * Where a prompt answer goes: max(currentSlot + 1, last answered slot + 1).
 * Also never below the loop length, so an answer cannot overwrite one of the
 * seeded loop clips 0..N−1 (only matters in the first N × 5 s after seeding).
 */
export function demoTargetSlot(currentSlot: number, lastAnsweredSlot: number, loopLength: number): number {
  return Math.max(currentSlot + 1, lastAnsweredSlot + 1, loopLength);
}
