/** Prompt building for Endless Live clips (contract: "Live clip pipeline"). */

export const CONTINUE_SUFFIX = 'The scene continues, same characters and setting, camera keeps moving.';
const NEXT = ' Next: ';

/** Longest scene prompt we keep in `currentScenePrompt`. */
export const SCENE_PROMPT_MAX = 1500;

/** Clip doc id: slot zero-padded to 5 digits (`00007`). */
export const slotId = (slot: number): string => String(slot).padStart(5, '0');

/**
 * Keeps a scene prompt bounded. A FLUX scene (no expanded_prompt) grows by
 * " Next: <request>" per viewer prompt; drop the oldest requests first and
 * keep the opening scene, then hard-trim as a last resort.
 */
export function capScenePrompt(prompt: string, max: number = SCENE_PROMPT_MAX): string {
  const p = prompt.trim();
  if (p.length <= max) return p;
  const [base, ...requests] = p.split(NEXT);
  while (requests.length > 1 && [base, ...requests].join(NEXT).length > max) requests.shift();
  let out = [base, ...requests].join(NEXT);
  if (out.length > max && requests.length) {
    const tail = NEXT + requests.join(NEXT);
    const room = Math.max(200, max - tail.length);
    out = base.slice(0, room).trimEnd() + tail;
  }
  return out.length > max ? out.slice(0, max).trimEnd() : out;
}

/** Prompt sent to fal for a slot. Slot 0 uses the opening prompt as is. */
export function falPromptFor(scene: string, request: string | null, opening = false): string {
  if (opening) return scene;
  return request ? `${scene}${NEXT}${request}` : `${scene} ${CONTINUE_SUFFIX}`;
}

/**
 * Scene prompt shown on the clip until fal returns `expanded_prompt` (and the
 * fallback when it never does, i.e. FLUX). A continuation keeps the scene
 * unchanged instead of stacking the continuation sentence on every clip.
 */
export function shownPromptFor(scene: string, request: string | null): string {
  return capScenePrompt(request ? `${scene}${NEXT}${request}` : scene);
}
