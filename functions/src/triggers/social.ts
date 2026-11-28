import { onDocumentCreated, onDocumentDeleted } from 'firebase-functions/firestore';
import type { DocumentSnapshot } from 'firebase-admin/firestore';
import { db, FieldValue } from '../admin';
import { REGION } from '../config';
import { actorFields, allowsNotificationFrom, writeNotification } from '../notifications';
import { runOnce } from './once';

const users = () => db().collection('users');
const posts = () => db().collection('posts');

/** Seed docs carry precomputed counters; triggers leave them alone. */
const isSeedDoc = (snap: DocumentSnapshot | undefined) => snap?.get('isSeed') === true;

const blocks = (user: DocumentSnapshot, uid: string) => {
  const list = user.get('blockedUsers');
  return Array.isArray(list) && list.includes(uid);
};

// ── Follows ────────────────────────────────────────────────────────────────
// State-based (the followers mirror is the guard), so redelivery and
// out-of-order create/delete events converge.

export const onFollowCreated = onDocumentCreated(
  { region: REGION, document: 'users/{uid}/following/{targetUid}' },
  async (event) => {
    const { uid, targetUid } = event.params;
    if (!event.data || isSeedDoc(event.data) || uid === targetUid) return;
    const followingRef = event.data.ref;
    const mirrorRef = users().doc(targetUid).collection('followers').doc(uid);
    await db().runTransaction(async (tx) => {
      const [following, mirror, me, target] = await tx.getAll(
        followingRef,
        mirrorRef,
        users().doc(uid),
        users().doc(targetUid),
      );
      if (!following.exists || mirror.exists) return;
      // Reads first: the preference check may read the target's following list.
      const notify = target.exists && !blocks(target, uid) && (await allowsNotificationFrom(tx, target, uid));
      tx.set(mirrorRef, { createdAt: following.get('createdAt') ?? FieldValue.serverTimestamp() });
      if (me.exists) tx.update(me.ref, { followingCount: FieldValue.increment(1) });
      if (target.exists) {
        tx.update(target.ref, { followersCount: FieldValue.increment(1) });
        if (notify) writeNotification(tx, targetUid, `follow_${uid}`, 'follow', actorFields(uid, me));
      }
    });
  },
);

export const onFollowDeleted = onDocumentDeleted(
  { region: REGION, document: 'users/{uid}/following/{targetUid}' },
  async (event) => {
    const { uid, targetUid } = event.params;
    if (isSeedDoc(event.data) || uid === targetUid) return;
    const followingRef = users().doc(uid).collection('following').doc(targetUid);
    const mirrorRef = users().doc(targetUid).collection('followers').doc(uid);
    await db().runTransaction(async (tx) => {
      const [following, mirror, me, target] = await tx.getAll(
        followingRef,
        mirrorRef,
        users().doc(uid),
        users().doc(targetUid),
      );
      if (following.exists || !mirror.exists) return;
      tx.delete(mirrorRef);
      if (me.exists) tx.update(me.ref, { followingCount: FieldValue.increment(-1) });
      if (target.exists) tx.update(target.ref, { followersCount: FieldValue.increment(-1) });
    });
  },
);

// ── Likes ──────────────────────────────────────────────────────────────────

export const onLikeCreated = onDocumentCreated(
  { region: REGION, document: 'posts/{postId}/likes/{uid}' },
  async (event) => {
    const { postId, uid } = event.params;
    if (!event.data || isSeedDoc(event.data)) return;
    await runOnce(event.id, async (tx) => {
      const [post, liker] = await tx.getAll(posts().doc(postId), users().doc(uid));
      if (!post.exists) return;
      const owner = post.get('uid') as string;
      const ownerDoc = owner && owner !== uid ? await tx.get(users().doc(owner)) : null;
      const notify = !!ownerDoc?.exists && !blocks(ownerDoc, uid) && (await allowsNotificationFrom(tx, ownerDoc, uid));
      tx.update(post.ref, { likesCount: FieldValue.increment(1) });
      if (notify) {
        writeNotification(tx, owner, `like_${postId}_${uid}`, 'like', {
          ...actorFields(uid, liker),
          postId,
          postThumbnailUrl: (post.get('thumbnailUrl') as string | null) ?? null,
        });
      }
    });
  },
);

export const onLikeDeleted = onDocumentDeleted(
  { region: REGION, document: 'posts/{postId}/likes/{uid}' },
  async (event) => {
    const { postId } = event.params;
    if (isSeedDoc(event.data)) return;
    await runOnce(event.id, async (tx) => {
      const post = await tx.get(posts().doc(postId));
      if (!post.exists) return;
      tx.update(post.ref, { likesCount: FieldValue.increment(-1) });
    });
  },
);

// ── Post comments ──────────────────────────────────────────────────────────

export const onCommentCreated = onDocumentCreated(
  { region: REGION, document: 'posts/{postId}/comments/{commentId}' },
  async (event) => {
    const { postId, commentId } = event.params;
    if (!event.data || isSeedDoc(event.data)) return;
    const uid = event.data.get('uid') as string;
    const commentText = String(event.data.get('text') ?? '').slice(0, 140);
    await runOnce(event.id, async (tx) => {
      const [post, author] = await tx.getAll(posts().doc(postId), users().doc(uid));
      if (!post.exists) return;
      const owner = post.get('uid') as string;
      const ownerDoc = owner && owner !== uid ? await tx.get(users().doc(owner)) : null;
      const notify = !!ownerDoc?.exists && !blocks(ownerDoc, uid) && (await allowsNotificationFrom(tx, ownerDoc, uid));
      tx.update(post.ref, { commentsCount: FieldValue.increment(1) });
      if (notify) {
        writeNotification(tx, owner, `comment_${commentId}`, 'comment', {
          ...actorFields(uid, author),
          postId,
          postThumbnailUrl: (post.get('thumbnailUrl') as string | null) ?? null,
          commentText,
        });
      }
    });
  },
);

export const onCommentDeleted = onDocumentDeleted(
  { region: REGION, document: 'posts/{postId}/comments/{commentId}' },
  async (event) => {
    const { postId } = event.params;
    if (isSeedDoc(event.data)) return;
    await runOnce(event.id, async (tx) => {
      const post = await tx.get(posts().doc(postId));
      if (!post.exists) return;
      tx.update(post.ref, { commentsCount: FieldValue.increment(-1) });
    });
  },
);
