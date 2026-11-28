import { onDocumentCreated, onDocumentDeleted } from 'firebase-functions/firestore';
import { logger } from 'firebase-functions';
import { bucket, db, FieldValue } from '../admin';
import { REGION } from '../config';
import { errorMessage } from '../util';
import { runOnce } from './once';

// ── Live viewers → viewerCount ─────────────────────────────────────────────

export const onLiveViewerJoined = onDocumentCreated(
  { region: REGION, document: 'lives/{liveId}/viewers/{uid}' },
  async (event) => {
    await runOnce(event.id, async (tx) => {
      const live = await tx.get(db().collection('lives').doc(event.params.liveId));
      if (live.exists) tx.update(live.ref, { viewerCount: FieldValue.increment(1) });
    });
  },
);

export const onLiveViewerLeft = onDocumentDeleted(
  { region: REGION, document: 'lives/{liveId}/viewers/{uid}' },
  async (event) => {
    await runOnce(event.id, async (tx) => {
      const live = await tx.get(db().collection('lives').doc(event.params.liveId));
      if (!live.exists) return;
      const count = live.get('viewerCount');
      if (typeof count === 'number' && count > 0) tx.update(live.ref, { viewerCount: FieldValue.increment(-1) });
    });
  },
);

// ── Post deleted → its likes/comments and its own files ───────────────────

export const onPostDeleted = onDocumentDeleted(
  { region: REGION, document: 'posts/{postId}' },
  async (event) => {
    const { postId } = event.params;
    const post = event.data;
    await db().recursiveDelete(db().collection('posts').doc(postId));
    // Seed posts share seed/** media with spell cards: never delete those.
    if (!post || post.get('isSeed') === true) return;
    const uid = post.get('uid');
    if (typeof uid !== 'string' || !uid) return;
    const prefixes = [`videos/${uid}/${postId}.`, `thumbs/${uid}/${postId}.`, `uploads/${uid}/${postId}.`, `swapped/${uid}/${postId}.`];
    await Promise.all(
      prefixes.map((prefix) =>
        bucket()
          .deleteFiles({ prefix })
          .catch((err) => logger.warn('post file cleanup failed', { prefix, error: errorMessage(err) })),
      ),
    );
  },
);
