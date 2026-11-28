import { defineBoolean, defineSecret } from 'firebase-functions/params';

/** Every function, the Firestore database and the task queue live here. */
export const REGION = 'us-central1';

export const FAL_API_KEY = defineSecret('FAL_API_KEY');
export const FAL_WEBHOOK_SECRET = defineSecret('FAL_WEBHOOK_SECRET');

/** Mock purchase callables work only while this is true (until RevenueCat). */
export const ALLOW_MOCK_PURCHASES = defineBoolean('ALLOW_MOCK_PURCHASES', {
  default: true,
  description: 'Enables mockPurchaseCoins / mockPurchaseUnreelPlus / mockCancelUnreelPlus.',
});

export function projectId(): string {
  return process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT || 'orvion-unreel';
}

export const isEmulator = (): boolean => process.env.FUNCTIONS_EMULATOR === 'true';

/**
 * Emulator-only fake fal mode. Needs all three: running in the Functions
 * emulator, FAKE_FAL=1 (functions/.env.local, which deploys never read) and
 * the Firestore emulator. A deployed function never has a Firestore emulator,
 * so this cannot turn on in production.
 */
export const isFakeFal = (): boolean =>
  isEmulator() && process.env.FAKE_FAL === '1' && !!process.env.FIRESTORE_EMULATOR_HOST;

// Refuse to even load (and so refuse to deploy) if FAKE_FAL leaked into a
// deployable env file. Deploy-time discovery never runs inside the emulator.
if (process.env.FAKE_FAL && !isEmulator()) {
  throw new Error('FAKE_FAL is emulator-only. Remove it from functions/.env / .env.<project>.');
}

export const CLIP_SECONDS = 5;

/** Callable limits. */
export const LIMITS = {
  reelPromptMax: 2000,
  livePromptMax: 1000,
  liveCommentMax: 200,
  spellImageMaxBytes: 8 * 1024 * 1024,
  /** Guard against a runaway startLive (720 clips = 1 hour). */
  liveMaxStartSlots: 720,
} as const;

export const MOCK_COIN_PACKS = [1000, 2000, 5000, 10000] as const;
export const UNREEL_PLUS_COINS = 1000;
export const UNREEL_PLUS_DAYS = 7;

/** Safety-net timings for checkStuckGenerations. */
export const STUCK = {
  pollAfterMs: 10 * 60 * 1000,
  failAfterMs: 30 * 60 * 1000,
  clipFailAfterMs: 15 * 60 * 1000,
  /** A webhook run that claimed a post but died is retried after this. */
  claimTtlMs: 10 * 60 * 1000,
} as const;
