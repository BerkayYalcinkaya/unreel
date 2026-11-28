import { CLIP_SECONDS } from './config';

/**
 * Server-side price list (the source of truth; the app mirrors it for display).
 * See docs/backend-contract.md "Prices".
 */

/** $4.99 per 1,000 coins after the 16% store cut = $0.0041916 per coin. */
export const COIN_NET_VALUE_USD = (4.99 / 1000) * 0.84;

/** Margin on top of fal's price. 0 for now (decided later). */
export const MARGIN = 0;

/** coins = ceil(usdPerSecond × seconds × (1 + margin) / coinNetValue) */
export function coinsFor(usdPerSecond: number, seconds: number, margin: number = MARGIN): number {
  const raw = (usdPerSecond * seconds * (1 + margin)) / COIN_NET_VALUE_USD;
  // Absorb float noise (e.g. 95.99999999) before rounding up.
  return Math.ceil(Number(raw.toFixed(6)));
}

export type FalInput = Record<string, unknown>;

export interface FalProduct {
  endpoint: string;
  usdPerSecond: number;
  seconds: number;
  coins: number;
  /** True when the output carries `expanded_prompt`. */
  expandsPrompt: boolean;
}

function product(
  endpoint: string,
  usdPerSecond: number,
  expandsPrompt: boolean,
  seconds: number = CLIP_SECONDS,
): FalProduct {
  return {
    endpoint,
    usdPerSecond,
    seconds,
    coins: coinsFor(usdPerSecond, seconds),
    expandsPrompt,
  };
}

export const REEL = product('minimax/h3-max/text-to-video', 0.08, true);
/**
 * Spells: Genso's two-step flow, 1:1.
 *  1. fal-ai/nano-banana-2/edit: the card's reference image + the user's photo
 *     and the card's nanobananaPrompt make a new still (1K, $0.08).
 *  2. xai/grok-imagine-video/image-to-video animates it with the card's
 *     grokPrompt (6 s, 720p, aspect auto: $0.07/s + $0.002 image input).
 * A card without a nanobananaPrompt skips step 1 (the photo is animated
 * directly), as in Genso. With edit: $0.502 → 120 coins; without: 101.
 */
const SPELL_SECONDS = 6;
const SPELL_IMAGE_USD = 0.002;
export const SPELL_EDIT_ENDPOINT = 'fal-ai/nano-banana-2/edit';
const SPELL_EDIT_USD = 0.08;

function usdToCoins(usd: number): number {
  return Math.ceil(Number(((usd * (1 + MARGIN)) / COIN_NET_VALUE_USD).toFixed(6)));
}

export const SPELL: FalProduct = {
  endpoint: 'xai/grok-imagine-video/image-to-video',
  usdPerSecond: 0.07,
  seconds: SPELL_SECONDS,
  coins: usdToCoins(0.07 * SPELL_SECONDS + SPELL_IMAGE_USD),
  expandsPrompt: false,
};

/** Coins for a spell: 120 with the image-edit step, 101 without. */
export const SPELL_COINS_WITH_EDIT = usdToCoins(SPELL_EDIT_USD + 0.07 * SPELL_SECONDS + SPELL_IMAGE_USD);

/** Step 1 input (Genso's buildInspirationEditInput). */
export function spellEditInput(prompt: string, referenceUrl: string, userUrl: string): FalInput {
  return {
    prompt,
    image_urls: [referenceUrl, userUrl],
    aspect_ratio: 'auto',
    resolution: '1K',
    num_images: 1,
    limit_generations: true,
    enable_web_search: false,
  };
}

export function reelInput(prompt: string, seconds: number = CLIP_SECONDS): FalInput {
  return {
    prompt,
    duration: seconds,
    resolution: '768P',
    aspect_ratio: '9:16',
    prompt_expansion_mode: 'balanced',
  };
}

/** FLUX 3 Max reel: 720p with audio, high reasoning. No expanded_prompt in the output. */
export const REEL_FLUX = product('blackforestlabs/flux-3-max/text-to-video', 0.17, false);

export function reelFluxInput(prompt: string, seconds: number = CLIP_SECONDS): FalInput {
  return {
    prompt,
    duration: String(seconds),
    resolution: '720p',
    aspect_ratio: '9:16',
    generate_audio: true,
    reasoning_level: 'high',
  };
}

/**
 * Reel models in the picker, cheapest first. Prices are fal's official
 * per-second rates for one vertical clip (read 2026-11-28, margin 0); see
 * docs/backend-contract.md "Reel models". Seedance is never offered.
 */
export type ReelModelId =
  | 'grok-lite'
  | 'h3-max-turbo'
  | 'pixverse-v6'
  | 'h3-max'
  | 'gemini-omni-flash'
  | 'wan-3'
  | 'kling-3-standard'
  | 'grok-1.5'
  | 'kling-3-pro'
  | 'flux-3-max'
  | 'veo-3.1-fast'
  | 'veo-3.1';
export type ReelModelChoice = 'auto' | ReelModelId;

export interface ReelModel extends FalProduct {
  id: ReelModelId;
  /** Lengths the user can pick (seconds); `seconds` is the default. */
  durations: readonly number[];
  input: (prompt: string, seconds?: number) => FalInput;
}

const VEO_SECONDS = 6; // Veo 3.1 takes 4s, 6s or 8s only.
const STANDARD_DURATIONS = [5, 10] as const;
const VEO_DURATIONS = [4, 6, 8] as const;

function model(
  id: ReelModelId,
  p: FalProduct,
  input: (prompt: string, seconds?: number) => FalInput,
  durations: readonly number[] = STANDARD_DURATIONS,
): ReelModel {
  return { ...p, id, input, durations };
}

/** Coins for one reel of `seconds` with this model (same formula as `coins`). */
export function reelCoins(m: ReelModel, seconds: number): number {
  return coinsFor(m.usdPerSecond, seconds);
}

/** generateReel `seconds`: missing → the model default; not allowed → null. */
export function parseReelSeconds(m: ReelModel, value: unknown): number | null {
  if (value === undefined || value === null || value === '') return m.seconds;
  const n = Number(value);
  return m.durations.includes(n) ? n : null;
}

const grokInput = (prompt: string, seconds: number = CLIP_SECONDS): FalInput => ({
  prompt,
  duration: seconds,
  aspect_ratio: '9:16',
  resolution: '720p',
  generate_audio: true,
});

const h3Input = (prompt: string, seconds: number = CLIP_SECONDS): FalInput => ({
  prompt,
  duration: seconds,
  resolution: '768P',
  aspect_ratio: '9:16',
  prompt_expansion_mode: 'balanced',
});

const klingInput = (prompt: string, seconds: number = CLIP_SECONDS): FalInput => ({
  prompt,
  duration: String(seconds),
  aspect_ratio: '9:16',
  generate_audio: true,
});

const veoInput = (prompt: string, seconds: number = VEO_SECONDS): FalInput => ({
  prompt,
  duration: `${seconds}s`,
  aspect_ratio: '9:16',
  resolution: '720p',
  generate_audio: true,
});

export const REEL_MODELS: Record<ReelModelId, ReelModel> = {
  'grok-lite': model(
    'grok-lite',
    product('xai/grok-imagine-video/v1.5/lite/text-to-video', 0.03, false),
    grokInput,
  ),
  'h3-max-turbo': model(
    'h3-max-turbo',
    product('minimax/h3-max-turbo/text-to-video', 0.04, true),
    h3Input,
  ),
  'pixverse-v6': model(
    'pixverse-v6',
    product('fal-ai/pixverse/v6/text-to-video', 0.06, false),
    (prompt, seconds = CLIP_SECONDS) => ({
      prompt,
      duration: seconds,
      aspect_ratio: '9:16',
      resolution: '720p',
      generate_audio_switch: true,
    }),
  ),
  'h3-max': model('h3-max', REEL, reelInput),
  'gemini-omni-flash': model(
    'gemini-omni-flash',
    // Audio is always on. A tiny input-token charge ($1.50 / 1M) is ignored.
    product('google/gemini-omni-flash/v1.2/text-to-video', 0.0819, false),
    (prompt, seconds = CLIP_SECONDS) => ({
      prompt,
      duration: seconds,
      aspect_ratio: '9:16',
      resolution: '720p',
    }),
  ),
  'wan-3': model(
    'wan-3',
    // Returns the rewritten prompt as `actual_prompt`.
    product('alibaba/wan-3.0/text-to-video', 0.1, true),
    (prompt, seconds = CLIP_SECONDS) => ({
      prompt,
      duration: seconds,
      aspect_ratio: '9:16',
      resolution: '720p',
      audio: true,
      enable_prompt_expansion: true,
    }),
  ),
  'kling-3-standard': model(
    'kling-3-standard',
    product('fal-ai/kling-video/v3/standard/text-to-video', 0.126, false),
    klingInput,
  ),
  'grok-1.5': model(
    'grok-1.5',
    product('xai/grok-imagine-video/v1.5/text-to-video', 0.14, false),
    grokInput,
  ),
  'kling-3-pro': model(
    'kling-3-pro',
    product('fal-ai/kling-video/v3/pro/text-to-video', 0.168, false),
    klingInput,
  ),
  'flux-3-max': model('flux-3-max', REEL_FLUX, reelFluxInput),
  'veo-3.1-fast': model(
    'veo-3.1-fast',
    product('fal-ai/veo3.1/fast', 0.15, false, VEO_SECONDS),
    veoInput,
    VEO_DURATIONS,
  ),
  'veo-3.1': model(
    'veo-3.1',
    product('fal-ai/veo3.1', 0.4, false, VEO_SECONDS),
    veoInput,
    VEO_DURATIONS,
  ),
};

/** generateReel `model`: missing → 'auto'; unknown → null (invalid-argument). */
export function parseReelModel(value: unknown): ReelModelChoice | null {
  if (value === undefined || value === null || value === '') return 'auto';
  if (value === 'auto') return 'auto';
  if (typeof value === 'string' && Object.prototype.hasOwnProperty.call(REEL_MODELS, value)) {
    return value as ReelModelId;
  }
  return null;
}

/**
 * The one place that decides which model `auto` uses. For now always H3 Max;
 * later this can look at the prompt (e.g. send dialogue/music prompts to FLUX).
 */
export function routeReelModel(choice: ReelModelChoice, _prompt: string): ReelModelId {
  if (choice !== 'auto') return choice;
  return 'h3-max';
}

export function spellInput(prompt: string, imageUrl: string): FalInput {
  // Same settings as Genso: the photo decides the frame (aspect_ratio auto).
  return {
    prompt,
    image_url: imageUrl,
    duration: SPELL_SECONDS,
    resolution: '720p',
    aspect_ratio: 'auto',
  };
}

export type LiveModelId = 'h3-max' | 'flux-3-max';

export interface LiveModel extends FalProduct {
  id: LiveModelId;
  /** The slot's task runs this many seconds before the slot starts playing. */
  leadSeconds: number;
  input: (prompt: string) => FalInput;
}

export const LIVE_MODELS: Record<LiveModelId, LiveModel> = {
  'h3-max': {
    ...product('minimax/h3-max/text-to-video', 0.05, true),
    id: 'h3-max',
    leadSeconds: 10,
    input: (prompt) => ({
      prompt,
      duration: CLIP_SECONDS,
      resolution: '480P',
      aspect_ratio: '9:16',
      prompt_expansion_mode: 'balanced',
    }),
  },
  'flux-3-max': {
    ...product('blackforestlabs/flux-3-max/text-to-video', 0.17, false),
    id: 'flux-3-max',
    leadSeconds: 20,
    input: (prompt) => ({
      prompt,
      duration: String(CLIP_SECONDS),
      resolution: '720p',
      aspect_ratio: '9:16',
      generate_audio: true,
      reasoning_level: 'low',
    }),
  },
};

export function liveModel(id: unknown): LiveModel | null {
  return typeof id === 'string' && Object.prototype.hasOwnProperty.call(LIVE_MODELS, id)
    ? LIVE_MODELS[id as LiveModelId]
    : null;
}

/** Text-to-video styles, mirrored from the app's AppConstants.videoStyles. */
export const VIDEO_STYLES: Record<string, string> = {
  realistic: 'ultra realistic, photorealistic, 8K quality',
  anime: 'anime style, Japanese animation, vibrant colors',
  '3d rendering': '3D rendered, CGI, Pixar style animation',
  cyberpunk: 'cyberpunk aesthetic, neon lights, futuristic city',
  watercolor: 'watercolor painting style, artistic, soft edges',
  cinematic: 'cinematic, film grain, dramatic lighting, movie quality',
  vintage: 'vintage film, retro 80s aesthetic, VHS grain',
};

/** Returns the prompt modifier for a style name, or null (unknown / "No Style"). */
export function styleModifier(style: unknown): string | null {
  if (typeof style !== 'string') return null;
  return VIDEO_STYLES[style.trim().toLowerCase()] ?? null;
}
