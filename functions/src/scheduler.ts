import { onSchedule } from 'firebase-functions/scheduler';
import { logger } from 'firebase-functions';
import type { Timestamp } from 'firebase-admin/firestore';
import { db, Timestamp as Ts } from './admin';
import { FAL_API_KEY, REGION, STUCK } from './config';
import { pollFal } from './fal';
import { completeLiveClip, finalizeLive, livesCol } from './live/pipeline';
import { completePost, failPost } from './posts';
import { errorMessage } from './util';

const ms = (t: unknown): number => (t as Timestamp | undefined)?.toMillis?.() ?? 0;

/**
 * Safety net every 10 minutes (webhook lost, crash mid-submit, task dropped):
 * - posts `generating` > 10 min: poll fal; after 30 min → error + refund
 *   (a post that never got a fal request id fails right away).
 * - live clips `generating` > 15 min: poll fal once, else error + refund.
 * - lives past `endsAt` but not ended: end them (refunding unplayed slots).
 */
export const checkStuckGenerations = onSchedule(
  {
    region: REGION,
    schedule: 'every 10 minutes',
    secrets: [FAL_API_KEY],
    memory: '1GiB',
    timeoutSeconds: 300,
  },
  async () => {
    const now = Date.now();

    const posts = await db()
      .collection('posts')
      .where('status', '==', 'generating')
      .where('generationStartedAt', '<=', Ts.fromMillis(now - STUCK.pollAfterMs))
      .orderBy('generationStartedAt', 'asc')
      .limit(50)
      .get();
    for (const doc of posts.docs) {
      const d = doc.data();
      const age = now - ms(d.generationStartedAt);
      try {
        if (!d.falRequestId || !d.falStatusUrl || !d.falResponseUrl) {
          await failPost(doc.id, 'Generation did not start.');
          continue;
        }
        const poll = await pollFal(d.falStatusUrl, d.falResponseUrl);
        if (poll.state === 'done') {
          await completePost(doc.id, poll.outcome, d.falRequestId);
        } else if (age > STUCK.failAfterMs) {
          await failPost(doc.id, 'Generation timed out.');
        }
      } catch (err) {
        logger.error('stuck post check failed', { postId: doc.id, error: errorMessage(err) });
        // e.g. the result video cannot be downloaded: give up after 30 min.
        if (age > STUCK.failAfterMs) {
          await failPost(doc.id, `Generation failed: ${errorMessage(err)}`).catch(() => undefined);
        }
      }
    }

    const clips = await db()
      .collectionGroup('clips')
      .where('status', '==', 'generating')
      .where('createdAt', '<=', Ts.fromMillis(now - STUCK.clipFailAfterMs))
      .limit(50)
      .get();
    for (const doc of clips.docs) {
      if (doc.get('isDemo') === true) continue; // demo clips are written ready; never touch them
      const liveId = doc.ref.parent.parent?.id;
      const slot = doc.get('slot');
      if (!liveId || typeof slot !== 'number') continue;
      try {
        const statusUrl = doc.get('falStatusUrl');
        const responseUrl = doc.get('falResponseUrl');
        const poll = statusUrl && responseUrl ? await pollFal(statusUrl, responseUrl) : null;
        const outcome = poll?.state === 'done' ? poll.outcome : { ok: false as const, error: 'Clip timed out.' };
        await completeLiveClip(liveId, slot, outcome);
      } catch (err) {
        logger.error('stuck clip check failed', { liveId, slot, error: errorMessage(err) });
      }
    }

    const lives = await livesCol()
      .where('status', 'in', ['starting', 'live'])
      .where('endsAt', '<=', Ts.fromMillis(now - 60_000))
      .limit(100)
      .get();
    for (const doc of lives.docs) {
      try {
        await finalizeLive(doc.id, 'natural');
      } catch (err) {
        logger.error('overdue live end failed', { liveId: doc.id, error: errorMessage(err) });
      }
    }

    logger.info('checkStuckGenerations', { posts: posts.size, clips: clips.size, lives: lives.size });
  },
);
