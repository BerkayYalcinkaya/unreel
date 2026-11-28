import { HttpsError } from 'firebase-functions/https';
import { logger } from 'firebase-functions';
import type { DocumentData, DocumentReference } from 'firebase-admin/firestore';
import { db, FieldValue, saveWithToken } from './admin';
import { STUCK } from './config';
import { submitToFal, type FalOutcome } from './fal';
import { writeNotification } from './notifications';
import type { FalInput } from './pricing';
import { firstFrameJpeg } from './thumbnail';
import { errorMessage } from './util';
import { credit, debit, walletRef, type LedgerReason } from './wallet';

export const postsCol = () => db().collection('posts');

export const BUSY_MESSAGE = 'One reel at a time.';

export interface NewPost {
  kind: 'reel' | 'spell';
  prompt: string;
  modelId: string;
  hashtags: string[];
  spellId?: string | null;
  categoryId?: string | null;
  style?: string | null;
}

/**
 * One transaction: no other generating post for this user, debit + ledger,
 * create the post as `generating`. The wallet read serializes a user's
 * concurrent calls, so the busy check cannot race.
 */
export async function createGeneratingPost(
  uid: string,
  postRef: DocumentReference,
  post: NewPost,
  price: number,
  reason: LedgerReason,
): Promise<void> {
  await db().runTransaction(async (tx) => {
    const wallet = await tx.get(walletRef(uid));
    const busy = await tx.get(
      postsCol().where('uid', '==', uid).where('status', '==', 'generating').limit(1),
    );
    if (!busy.empty) throw new HttpsError('failed-precondition', BUSY_MESSAGE, { reason: 'busy' });
    debit(tx, uid, wallet, price, reason, postRef.id);
    tx.create(postRef, {
      uid,
      kind: post.kind,
      prompt: post.prompt,
      expandedPrompt: null,
      description: '',
      hashtags: post.hashtags,
      modelId: post.modelId,
      spellId: post.spellId ?? null,
      categoryId: post.categoryId ?? null,
      style: post.style ?? null,
      status: 'generating',
      isPublished: false,
      visibility: 'public',
      videoUrl: null,
      thumbnailUrl: null,
      sourceImageUrl: null,
      storagePath: null,
      createdAt: FieldValue.serverTimestamp(),
      publishedAt: null,
      generationStartedAt: FieldValue.serverTimestamp(),
      likesCount: 0,
      commentsCount: 0,
      viewCount: 0,
      errorMessage: null,
      falRequestId: null,
      coinsCharged: price,
      isSeed: false,
    });
  });
}

/** Submits the post's job to fal. On failure: post → error, coins refunded. */
export async function submitPostJob(
  postRef: DocumentReference,
  endpoint: string,
  input: FalInput,
  fakeVideoUrl: string | null = null,
): Promise<void> {
  try {
    const sub = await submitToFal(endpoint, input, { kind: 'post', id: postRef.id }, { videoUrl: fakeVideoUrl });
    await postRef.update({
      falRequestId: sub.requestId,
      falStatusUrl: sub.statusUrl,
      falResponseUrl: sub.responseUrl,
    });
  } catch (err) {
    logger.error('post submit failed', { postId: postRef.id, error: errorMessage(err) });
    await failPost(postRef.id, `Could not start: ${errorMessage(err)}`);
    throw new HttpsError('internal', 'Could not start the video. Your coins were refunded.');
  }
}

/**
 * Marks a generating post as error and refunds its coins (second ledger
 * entry). No-op if the post is not `generating` any more. Returns true if it
 * changed the post.
 */
export async function failPost(postId: string, message: string, requestId?: string): Promise<boolean> {
  const ref = postsCol().doc(postId);
  return db().runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get('status') !== 'generating') return false;
    const saved = snap.get('falRequestId');
    if (requestId && saved && saved !== requestId) return false;
    tx.update(ref, {
      status: 'error',
      errorMessage: message.slice(0, 500),
      processingAt: FieldValue.delete(),
    });
    const coins = snap.get('coinsCharged');
    if (typeof coins === 'number' && coins > 0) credit(tx, snap.get('uid'), coins, 'refund', postId);
    return true;
  });
}

type Claim = { kind: 'ignored' } | { kind: 'busy' } | { kind: 'claimed'; data: DocumentData };

/**
 * Webhook / safety-net completion of a post. Idempotent: ignores posts that
 * are no longer `generating`, and a claim (`processingAt`) keeps duplicate
 * deliveries from uploading twice.
 */
export async function completePost(
  postId: string,
  outcome: FalOutcome,
  requestId?: string,
): Promise<{ status: number; message: string }> {
  if (!outcome.ok) {
    const changed = await failPost(postId, outcome.error, requestId);
    return { status: 200, message: changed ? 'error recorded' : 'ignored' };
  }
  const ref = postsCol().doc(postId);
  const claim: Claim = await db().runTransaction(async (tx): Promise<Claim> => {
    const snap = await tx.get(ref);
    if (!snap.exists || snap.get('status') !== 'generating') return { kind: 'ignored' };
    const saved = snap.get('falRequestId');
    if (requestId && saved && saved !== requestId) return { kind: 'ignored' };
    const claimedAt = snap.get('processingAt')?.toMillis?.() as number | undefined;
    if (claimedAt && Date.now() - claimedAt < STUCK.claimTtlMs) return { kind: 'busy' };
    tx.update(ref, { processingAt: FieldValue.serverTimestamp() });
    return { kind: 'claimed', data: snap.data()! };
  });
  if (claim.kind === 'ignored') return { status: 200, message: 'ignored' };
  if (claim.kind === 'busy') return { status: 200, message: 'in progress' };

  const post = claim.data;
  const uid = post.uid as string;
  try {
    const res = await fetch(outcome.videoUrl, { signal: AbortSignal.timeout(120_000) });
    if (!res.ok) throw new Error(`video download failed (${res.status})`);
    const video = Buffer.from(await res.arrayBuffer());
    const storagePath = `videos/${uid}/${postId}.mp4`;
    const videoUrl = await saveWithToken(storagePath, video, 'video/mp4', { postId, uid });

    let thumbnailUrl: string | null = null;
    const jpg = await firstFrameJpeg(video);
    if (jpg) thumbnailUrl = await saveWithToken(`thumbs/${uid}/${postId}.jpg`, jpg, 'image/jpeg', { postId, uid });
    // Spells fall back to the input photo.
    if (!thumbnailUrl) thumbnailUrl = (post.sourceImageUrl as string | null) ?? (post.thumbnailUrl as string | null) ?? null;

    const done = await db().runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists || snap.get('status') !== 'generating') return false;
      tx.update(ref, {
        status: 'ready',
        videoUrl,
        thumbnailUrl,
        storagePath,
        expandedPrompt: outcome.expandedPrompt,
        falVideoUrl: outcome.videoUrl,
        readyAt: FieldValue.serverTimestamp(),
        errorMessage: null,
        processingAt: FieldValue.delete(),
      });
      writeNotification(tx, uid, `gen_${postId}`, 'generationComplete', {
        postId,
        postThumbnailUrl: thumbnailUrl,
      });
      return true;
    });
    return { status: 200, message: done ? 'ready' : 'ignored' };
  } catch (err) {
    // Release the claim so fal's retry (or the safety net) can try again.
    await ref.update({ processingAt: FieldValue.delete() }).catch(() => undefined);
    throw err;
  }
}
