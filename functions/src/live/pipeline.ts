import { logger } from 'firebase-functions';
import { getFunctions } from 'firebase-admin/functions';
import type { DocumentData } from 'firebase-admin/firestore';
import { db, FieldValue, Timestamp } from '../admin';
import { CLIP_SECONDS, isEmulator, REGION } from '../config';
import { submitToFal, type FalOutcome } from '../fal';
import { liveModel, type LiveModel } from '../pricing';
import { errorMessage, forEachLimit } from '../util';
import { credit } from '../wallet';
import { capScenePrompt, falPromptFor, shownPromptFor, slotId } from './prompts';

export const livesCol = () => db().collection('lives');
export const clipRef = (liveId: string, slot: number) =>
  livesCol().doc(liveId).collection('clips').doc(slotId(slot));

export interface PendingPrompt {
  commentId: string;
  uid: string;
  text: string;
}

export type LiveTask = { liveId: string; slot: number } | { liveId: string; action: 'end' };

export const LIVE_TASK_FUNCTION = 'liveSlotTask';

const queue = () => getFunctions().taskQueue<LiveTask>(`locations/${REGION}/functions/${LIVE_TASK_FUNCTION}`);

/** When slot `n`'s task should run: `leadSeconds` before it starts playing. */
export function slotRunAtMs(startedAtMs: number, slot: number, model: LiveModel): number {
  return startedAtMs + slot * CLIP_SECONDS * 1000 - model.leadSeconds * 1000;
}

async function enqueueNow(task: LiveTask, runAtMs: number, id: string): Promise<void> {
  try {
    await queue().enqueue(task, {
      scheduleTime: new Date(Math.max(runAtMs, Date.now())),
      dispatchDeadlineSeconds: 120,
      id,
    });
  } catch (err) {
    const code = (err as { code?: string }).code ?? '';
    if (code.includes('task-already-exists')) return;
    throw err;
  }
}

async function enqueue(task: LiveTask, runAtMs: number, id: string): Promise<void> {
  const delay = runAtMs - Date.now();
  if (isEmulator() && delay > 500) {
    // The Cloud Tasks emulator ignores scheduleTime and runs tasks at once;
    // hold the task here so local lives keep real slot timing.
    setTimeout(() => {
      enqueueNow(task, runAtMs, id).catch((err) =>
        logger.error('emulator delayed enqueue failed', { id, error: errorMessage(err) }),
      );
    }, delay);
    return;
  }
  await enqueueNow(task, runAtMs, id);
}

export async function enqueueSlots(liveId: string, startedAtMs: number, model: LiveModel, slots: number[]) {
  const failed: number[] = [];
  await forEachLimit(slots, 25, async (slot) => {
    try {
      await enqueue({ liveId, slot }, slotRunAtMs(startedAtMs, slot, model), `${liveId}-s${slot}`);
    } catch (err) {
      failed.push(slot);
      logger.error('enqueue slot failed', { liveId, slot, error: errorMessage(err) });
    }
  });
  // Slots that never get a task are refunded when the live ends.
  return failed;
}

export async function enqueueEndCheck(liveId: string, endsAtMs: number): Promise<void> {
  try {
    await enqueue({ liveId, action: 'end' }, endsAtMs + 2000, `${liveId}-end-${endsAtMs}`);
  } catch (err) {
    // The scheduler's sweep ends the live later anyway.
    logger.error('enqueue end check failed', { liveId, error: errorMessage(err) });
  }
}

/**
 * Generates one slot just in time. Idempotent (task retries, duplicates):
 * skips if the clip exists, the live ended or the slot is no longer paid for.
 * Takes the first pending viewer prompt if any, else a continuation clip.
 */
export async function generateSlot(liveId: string, slot: number): Promise<'skipped' | 'submitted' | 'failed'> {
  const liveRef = livesCol().doc(liveId);
  const cRef = clipRef(liveId, slot);

  const plan = await db().runTransaction(async (tx) => {
    const [live, clip] = await tx.getAll(liveRef, cRef);
    if (!live.exists || clip.exists) return null;
    const L = live.data() as DocumentData;
    if (L.isDemo === true) return null; // demo lives never call fal
    if (L.status === 'ended' || slot >= (L.totalSlots ?? 0)) return null;
    const model = liveModel(L.modelId);
    if (!model) return null;

    const scene = String(L.currentScenePrompt ?? '');
    const pending: PendingPrompt[] = Array.isArray(L.pendingPrompts) ? [...L.pendingPrompts] : [];
    const update: Record<string, unknown> = {};
    let request: string | null = null;
    let byUid: string = L.hostUid;
    let commentId: string | null = null;

    if (slot > 0 && pending.length) {
      const next = pending.shift()!;
      request = next.text;
      byUid = next.uid;
      commentId = next.commentId;
      update.pendingPrompts = pending;
    }
    const falPrompt = falPromptFor(scene, request, slot === 0);
    const shown = slot === 0 ? capScenePrompt(scene) : shownPromptFor(scene, request);
    if (request) {
      // Later slots build on this request even before this clip is ready.
      update.currentScenePrompt = shown;
      update.scenePromptSlot = slot;
    }
    if (slot > 0 && L.status === 'starting') update.status = 'live';

    tx.create(cRef, {
      slot,
      prompt: shown,
      request,
      byUid,
      commentId,
      status: 'generating',
      videoUrl: null,
      falRequestId: null,
      coinsCharged: L.coinsPerClip,
      createdAt: FieldValue.serverTimestamp(),
      readyAt: null,
    });
    if (Object.keys(update).length) tx.update(liveRef, update);
    return { model, falPrompt };
  });

  if (!plan) return 'skipped';
  try {
    const sub = await submitToFal(plan.model.endpoint, plan.model.input(plan.falPrompt), {
      kind: 'liveClip',
      id: liveId,
      slot,
    });
    await cRef.update({
      falRequestId: sub.requestId,
      falStatusUrl: sub.statusUrl,
      falResponseUrl: sub.responseUrl,
    });
    return 'submitted';
  } catch (err) {
    logger.error('live clip submit failed', { liveId, slot, error: errorMessage(err) });
    await completeLiveClip(liveId, slot, { ok: false, error: `Could not start: ${errorMessage(err)}` });
    return 'failed';
  }
}

/**
 * Webhook / safety-net completion of a live clip (keeps fal's video.url).
 * Ready: clip ready, shown prompt = expanded_prompt when present, and
 * `currentScenePrompt` follows unless a newer slot already moved the scene.
 * Error: clip error, the payer (byUid) gets the clip's coins back.
 */
export async function completeLiveClip(
  liveId: string,
  slot: number,
  outcome: FalOutcome,
  requestId?: string,
): Promise<{ status: number; message: string }> {
  const liveRef = livesCol().doc(liveId);
  const cRef = clipRef(liveId, slot);
  const message = await db().runTransaction(async (tx) => {
    const [clip, live] = await tx.getAll(cRef, liveRef);
    if (!clip.exists || clip.get('status') !== 'generating') return 'ignored';
    const saved = clip.get('falRequestId');
    if (requestId && saved && saved !== requestId) return 'ignored';

    if (outcome.ok) {
      const shown = outcome.expandedPrompt ? capScenePrompt(outcome.expandedPrompt) : String(clip.get('prompt') ?? '');
      tx.update(cRef, { status: 'ready', videoUrl: outcome.videoUrl, prompt: shown, readyAt: FieldValue.serverTimestamp() });
      if (live.exists) {
        const update: Record<string, unknown> = {};
        const sceneSlot = typeof live.get('scenePromptSlot') === 'number' ? live.get('scenePromptSlot') : -1;
        if (slot >= sceneSlot) {
          update.currentScenePrompt = shown;
          update.scenePromptSlot = slot;
        }
        if (live.get('status') === 'starting') update.status = 'live';
        if (Object.keys(update).length) tx.update(liveRef, update);
      }
      return 'ready';
    }
    tx.update(cRef, { status: 'error', errorMessage: outcome.error.slice(0, 500) });
    const coins = clip.get('coinsCharged');
    const payer = clip.get('byUid');
    if (typeof coins === 'number' && coins > 0 && typeof payer === 'string' && payer) {
      credit(tx, payer, coins, 'live_clip_refund', `${liveId}_${slotId(slot)}`);
    }
    return 'error recorded';
  });
  return { status: 200, message };
}

/**
 * Ends a live once and refunds slots that were paid for but never generated:
 * pending viewer prompts go back to their senders first, the rest to the host.
 * mode `natural` only acts once `endsAt` has passed.
 */
export async function finalizeLive(
  liveId: string,
  mode: 'host' | 'natural' | 'account',
): Promise<{ ended: boolean; refunded: number }> {
  const liveRef = livesCol().doc(liveId);
  return db().runTransaction(async (tx) => {
    const live = await tx.get(liveRef);
    if (!live.exists) return { ended: false, refunded: 0 };
    const L = live.data() as DocumentData;
    if (L.status === 'ended') return { ended: false, refunded: 0 };
    const endsAtMs = (L.endsAt as Timestamp | undefined)?.toMillis() ?? 0;
    if (mode === 'natural' && endsAtMs > Date.now() + 1000) return { ended: false, refunded: 0 };

    if (L.isDemo === true) {
      // Demo clips cost nothing to make: end it, no refunds.
      const endMs = mode === 'natural' ? endsAtMs : Date.now();
      const startedAtMs = (L.startedAt as Timestamp | undefined)?.toMillis() ?? endMs;
      tx.update(liveRef, {
        status: 'ended',
        endsAt: Timestamp.fromMillis(endMs),
        totalSlots: Math.max(0, Math.ceil((endMs - startedAtMs) / (CLIP_SECONDS * 1000))),
        pendingPrompts: [],
        endedAt: FieldValue.serverTimestamp(),
        refundedCoins: 0,
      });
      return { ended: true, refunded: 0 };
    }

    const clips = await tx.get(liveRef.collection('clips').select());
    const generated = clips.size;
    const total = typeof L.totalSlots === 'number' ? L.totalSlots : generated;
    const unplayed = Math.max(0, total - generated);
    const perClip = typeof L.coinsPerClip === 'number' ? L.coinsPerClip : 0;
    const pending: PendingPrompt[] = Array.isArray(L.pendingPrompts) ? L.pendingPrompts : [];

    const refunds = new Map<string, number>();
    const prompts = pending.slice(0, unplayed);
    for (const p of prompts) refunds.set(p.uid, (refunds.get(p.uid) ?? 0) + perClip);
    const hostSlots = unplayed - prompts.length;
    if (hostSlots > 0) refunds.set(L.hostUid, (refunds.get(L.hostUid) ?? 0) + hostSlots * perClip);

    let refunded = 0;
    for (const [uid, coins] of refunds) {
      credit(tx, uid, coins, 'live_refund', liveId);
      refunded += coins;
    }
    tx.update(liveRef, {
      status: 'ended',
      endsAt: mode === 'natural' ? L.endsAt : Timestamp.now(),
      totalSlots: generated,
      pendingPrompts: [],
      endedAt: FieldValue.serverTimestamp(),
      refundedCoins: refunded,
    });
    return { ended: true, refunded };
  });
}
