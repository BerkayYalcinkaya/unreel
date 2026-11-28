import { onCall } from 'firebase-functions/https';
import { logger } from 'firebase-functions';
import { getAuth } from 'firebase-admin/auth';
import { bucket, db } from '../admin';
import { REGION } from '../config';
import { finalizeLive, livesCol } from '../live/pipeline';
import { errorMessage, forEachLimit, requireUid } from '../util';
import { walletRef } from '../wallet';

/**
 * deleteMyAccount {} → {}
 * Ends the user's running lives (refunding viewers' unplayed prompts), then
 * deletes their posts, follows, wallet, username, profile and files, then the
 * auth user. Counter fixes on other users run in the follow triggers.
 */
export const deleteMyAccount = onCall(
  { region: REGION, memory: '512MiB', timeoutSeconds: 300 },
  async (request) => {
    const uid = requireUid(request);
    const users = db().collection('users');

    const lives = await livesCol().where('hostUid', '==', uid).where('status', 'in', ['starting', 'live']).get();
    for (const live of lives.docs) await finalizeLive(live.id, 'account');

    const posts = await db().collection('posts').where('uid', '==', uid).get();
    await forEachLimit(posts.docs, 10, async (p) => {
      await db().recursiveDelete(p.ref);
    });

    // People following me: their users/{f}/following/{me} docs.
    const followers = await users.doc(uid).collection('followers').get();
    if (!followers.empty) {
      const writer = db().bulkWriter();
      for (const f of followers.docs) writer.delete(users.doc(f.id).collection('following').doc(uid));
      await writer.close();
    }

    await db().recursiveDelete(walletRef(uid));

    const names = await db().collection('usernames').where('uid', '==', uid).get();
    await Promise.all(names.docs.map((d) => d.ref.delete()));

    // Profile + following/followers/notifications subcollections. Deleting my
    // following docs fires onFollowDeleted, which fixes the targets' counters.
    await db().recursiveDelete(users.doc(uid));

    await Promise.all(
      ['videos', 'thumbs', 'uploads', 'avatars'].map((p) =>
        bucket()
          .deleteFiles({ prefix: `${p}/${uid}/` })
          .catch((err) => logger.warn('storage cleanup failed', { prefix: p, error: errorMessage(err) })),
      ),
    );

    try {
      await getAuth().deleteUser(uid);
    } catch (err) {
      if ((err as { code?: string }).code !== 'auth/user-not-found') throw err;
    }
    return {};
  },
);
