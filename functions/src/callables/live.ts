import { HttpsError, onCall } from 'firebase-functions/https';
import { logger } from 'firebase-functions';
import type { DocumentData, DocumentReference } from 'firebase-admin/firestore';
import { db, FieldValue, Timestamp } from '../admin';
import { CLIP_SECONDS, FAL_API_KEY, FAL_WEBHOOK_SECRET, LIMITS, REGION } from '../config';
import {
  clipRef,
  enqueueEndCheck,
  enqueueSlots,
  finalizeLive,
  generateSlot,
  livesCol,
  type PendingPrompt,
} from '../live/pipeline';
import { actorFields, notificationData, notificationRef } from '../notifications';
import { demoTargetSlot, matchDemoScene, slotAt, type DemoScene } from '../live/demo';
import { liveModel } from '../pricing';
import { dataOf, docId, errorMessage, requireUid, text } from '../util';
import { debit, walletRef } from '../wallet';

const opts = {
  region: REGION,
  secrets: [FAL_API_KEY, FAL_WEBHOOK_SECRET],
  memory: '512MiB' as const,
  timeoutSeconds: 120,
};

const RUNNING = ['starting', 'live'];

/**
 * startLive { modelId, coins, prompt } → { liveId }
 * totalSlots = floor(coins / coinsPerClip) ≥ 1, charges totalSlots × coinsPerClip.
 */
export const startLive = onCall(opts, async (request) => {
  const uid = requireUid(request);
  const data = dataOf(request);
  const model = liveModel(data.modelId);
  if (!model) throw new HttpsError('invalid-argument', 'Unknown live model.');
  const prompt = text(data.prompt, 'prompt', 1, LIMITS.livePromptMax);
  const coins = Number(data.coins);
  if (!Number.isInteger(coins) || coins <= 0) throw new HttpsError('invalid-argument', 'coins must be a positive whole number.');
  const totalSlots = Math.floor(coins / model.coins);
  if (totalSlots < 1) throw new HttpsError('invalid-argument', `A live needs at least ${model.coins} coins.`);
  if (totalSlots > LIMITS.liveMaxStartSlots) {
    throw new HttpsError('invalid-argument', `A live can start with at most ${LIMITS.liveMaxStartSlots * model.coins} coins.`);
  }
  const charge = totalSlots * model.coins;

  const liveRef = livesCol().doc();
  const nowMs = Date.now();
  const startedAtMs = nowMs + (model.leadSeconds + 2) * 1000;
  const endsAtMs = startedAtMs + totalSlots * CLIP_SECONDS * 1000;

  await db().runTransaction(async (tx) => {
    const wallet = await tx.get(walletRef(uid));
    const running = await tx.get(livesCol().where('hostUid', '==', uid).where('status', 'in', RUNNING));
    const stillOn = running.docs.some((d) => ((d.get('endsAt') as Timestamp | undefined)?.toMillis() ?? 0) > Date.now());
    if (stillOn) throw new HttpsError('failed-precondition', 'You already have a live running.', { reason: 'live-running' });
    debit(tx, uid, wallet, charge, 'live_start', liveRef.id);
    tx.create(liveRef, {
      hostUid: uid,
      modelId: model.id,
      status: 'starting',
      createdAt: FieldValue.serverTimestamp(),
      startedAt: Timestamp.fromMillis(startedAtMs),
      endsAt: Timestamp.fromMillis(endsAtMs),
      totalSlots,
      coinsPerClip: model.coins,
      totalCoins: charge,
      viewerCount: 0,
      currentScenePrompt: prompt,
      scenePromptSlot: -1,
      pendingPrompts: [],
    });
  });

  // Slot 0 right away, a task for every other slot, and an end check.
  await generateSlot(liveRef.id, 0);
  const slots = Array.from({ length: totalSlots - 1 }, (_, i) => i + 1);
  await enqueueSlots(liveRef.id, startedAtMs, model, slots);
  await enqueueEndCheck(liveRef.id, endsAtMs);

  await notifyFollowers(uid, liveRef.id).catch((err) =>
    logger.error('liveStarted notifications failed', { liveId: liveRef.id, error: errorMessage(err) }),
  );
  return { liveId: liveRef.id };
});

async function notifyFollowers(hostUid: string, liveId: string): Promise<void> {
  const users = db().collection('users');
  const [host, followers] = await Promise.all([
    users.doc(hostUid).get(),
    users.doc(hostUid).collection('followers').get(),
  ]);
  if (followers.empty) return;
  // Followers already follow the host, so only 'never' opts out here.
  const prefs = await db().getAll(...followers.docs.map((f) => users.doc(f.id)));
  const muted = new Set(prefs.filter((u) => u.get('notificationsFrom') === 'never').map((u) => u.id));
  const writer = db().bulkWriter();
  const actor = actorFields(hostUid, host);
  for (const f of followers.docs) {
    if (muted.has(f.id)) continue;
    writer.set(notificationRef(f.id, `live_${liveId}`), notificationData('liveStarted', { ...actor, liveId }));
  }
  await writer.close();
}

/**
 * sendLivePrompt { liveId, text } → {}
 * Debits one clip, adds a `prompt` comment, queues it, adds one slot (+5 s).
 */
export const sendLivePrompt = onCall({ ...opts, memory: '256MiB' as const, timeoutSeconds: 60 }, async (request) => {
  const uid = requireUid(request);
  const data = dataOf(request);
  const liveId = docId(data.liveId, 'liveId');
  const promptText = text(data.text, 'text', 1, LIMITS.liveCommentMax);

  const liveRef = livesCol().doc(liveId);
  const commentRef = liveRef.collection('comments').doc();

  const scheduled = await db().runTransaction(async (tx) => {
    const [live, wallet] = await tx.getAll(liveRef, walletRef(uid));
    if (!live.exists) throw new HttpsError('not-found', 'Live not found.');
    const L = live.data() as DocumentData;
    const endsAtMs = (L.endsAt as Timestamp).toMillis();
    if (L.status === 'ended' || endsAtMs <= Date.now()) {
      throw new HttpsError('failed-precondition', 'This live has ended.', { reason: 'live-ended' });
    }
    const model = liveModel(L.modelId);
    if (!model) throw new HttpsError('internal', 'Unknown live model.');
    const price = typeof L.coinsPerClip === 'number' ? L.coinsPerClip : model.coins;

    const startedAtMs = (L.startedAt as Timestamp).toMillis();
    const newSlot = L.totalSlots as number;
    const newEndsAtMs = endsAtMs + CLIP_SECONDS * 1000;
    const comment = { uid, text: promptText, kind: 'prompt', coins: price, createdAt: FieldValue.serverTimestamp() };

    if (L.isDemo === true) {
      // Demo live: no fal, no task. Answer right away with a matching scene.
      const loop = typeof L.demoClipCount === 'number' ? L.demoClipCount : 0;
      const current = slotAt(startedAtMs, Date.now());
      const lastAnswered = typeof L.demoLastAnsweredSlot === 'number' ? L.demoLastAnsweredSlot : -1;
      const target = demoTargetSlot(current, lastAnswered, loop);
      const refs = new Map<string, DocumentReference>();
      for (const slot of [current, target, ...(loop ? [current % loop, target % loop] : [])]) {
        const r = clipRef(liveId, slot);
        refs.set(r.path, r);
      }
      const snaps = new Map((await tx.getAll(...refs.values())).map((d) => [d.ref.path, d]));
      // The clip for slot s: the doc at exactly s, else loop clip s mod N.
      const playingAt = (slot: number): string | null => {
        const exact = snaps.get(clipRef(liveId, slot).path);
        if (exact?.exists) return (exact.get('videoUrl') as string) ?? null;
        if (!loop) return null;
        return (snaps.get(clipRef(liveId, slot % loop).path)?.get('videoUrl') as string | undefined) ?? null;
      };
      const exclude = new Set([playingAt(current), playingAt(target)].filter((u): u is string => !!u));
      const scene = matchDemoScene(promptText, (L.demoScenes ?? []) as DemoScene[], exclude);
      if (!scene) throw new HttpsError('internal', 'Demo live has no scenes.');

      debit(tx, uid, wallet, price, 'live_prompt', commentRef.id);
      tx.create(commentRef, comment);
      tx.set(clipRef(liveId, target), {
        slot: target,
        prompt: scene.prompt,
        request: promptText,
        byUid: uid,
        commentId: commentRef.id,
        status: 'ready',
        videoUrl: scene.videoUrl,
        thumbnailUrl: scene.thumbnailUrl ?? null,
        falRequestId: null,
        coinsCharged: price,
        createdAt: FieldValue.serverTimestamp(),
        readyAt: FieldValue.serverTimestamp(),
        isDemo: true,
      });
      tx.update(liveRef, {
        totalSlots: newSlot + 1,
        endsAt: Timestamp.fromMillis(newEndsAtMs),
        totalCoins: FieldValue.increment(price),
        demoLastAnsweredSlot: target,
        currentScenePrompt: scene.prompt,
        scenePromptSlot: target,
      });
      return null;
    }

    debit(tx, uid, wallet, price, 'live_prompt', commentRef.id);
    tx.create(commentRef, comment);
    const pending: PendingPrompt[] = Array.isArray(L.pendingPrompts) ? L.pendingPrompts : [];
    tx.update(liveRef, {
      pendingPrompts: [...pending, { commentId: commentRef.id, uid, text: promptText }],
      totalSlots: newSlot + 1,
      endsAt: Timestamp.fromMillis(newEndsAtMs),
      totalCoins: FieldValue.increment(price),
    });
    return { model, newSlot, newEndsAtMs, startedAtMs };
  });

  if (scheduled) {
    await enqueueSlots(liveId, scheduled.startedAtMs, scheduled.model, [scheduled.newSlot]);
    await enqueueEndCheck(liveId, scheduled.newEndsAtMs);
  }
  return {};
});

/** endLive { liveId } → {}. Host only. Refunds slots not yet generated. */
export const endLive = onCall({ ...opts, secrets: [], memory: '256MiB' as const, timeoutSeconds: 60 }, async (request) => {
  const uid = requireUid(request);
  const liveId = docId(dataOf(request).liveId, 'liveId');
  const live = await livesCol().doc(liveId).get();
  if (!live.exists) throw new HttpsError('not-found', 'Live not found.');
  if (live.get('hostUid') !== uid) throw new HttpsError('permission-denied', 'Only the host can end this live.');
  await finalizeLive(liveId, 'host');
  return {};
});
