/**
 * Firestore rules tests. Run against the emulator (never a real project):
 *   npm test   (= firebase emulators:exec --only firestore --project demo-unreel "npm run test:run")
 */
import { after, before, beforeEach, describe, it } from 'node:test';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
  type Firestore,
} from 'firebase/firestore';

const PROJECT_ID = 'demo-unreel';
let env: RulesTestEnvironment;

const as = (uid: string): Firestore => env.authenticatedContext(uid).firestore() as unknown as Firestore;
const anon = (): Firestore => env.unauthenticatedContext().firestore() as unknown as Firestore;

/** Writes fixture data with rules off. */
async function seed(data: Record<string, Record<string, unknown>>): Promise<void> {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore() as unknown as Firestore;
    for (const [path, value] of Object.entries(data)) await setDoc(doc(db, path), value);
  });
}

const t = Timestamp.fromMillis(Date.UTC(2026, 10, 1));

function post(uid: string, extra: Record<string, unknown> = {}) {
  return {
    uid,
    kind: 'reel',
    prompt: 'A cat on a skateboard',
    description: '',
    hashtags: [],
    status: 'ready',
    isPublished: false,
    visibility: 'public',
    videoUrl: 'https://example.com/v.mp4',
    createdAt: t,
    likesCount: 0,
    commentsCount: 0,
    viewCount: 0,
    ...extra,
  };
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: readFileSync(resolve(__dirname, '../../firestore.rules'), 'utf8') },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await seed({
    'users/alice': { username: 'alice', usernameLower: 'alice', displayName: 'Alice', followersCount: 0, followingCount: 0 },
    'usernames/alice': { uid: 'alice' },
    'users/bob': { username: 'bob', usernameLower: 'bob', displayName: 'Bob', followersCount: 3, followingCount: 1 },
    'usernames/bob': { uid: 'bob' },
    'wallets/alice': { coins: 500, unreelPlusUntil: null },
    'wallets/alice/ledger/e1': { delta: 500, reason: 'mock_purchase', refId: 'x', createdAt: t },
    'posts/pubAlice': post('alice', { isPublished: true }),
    'posts/draftAlice': post('alice'),
    'posts/genAlice': post('alice', { status: 'generating', videoUrl: null }),
    'posts/pubAlice/comments/c1': { uid: 'bob', text: 'nice', createdAt: t },
    'users/alice/notifications/n1': { type: 'like', actorUid: 'bob', createdAt: t, readAt: null },
    'lives/live1': { hostUid: 'alice', status: 'live', modelId: 'h3-max', totalSlots: 3 },
    'lives/ended1': { hostUid: 'alice', status: 'ended', modelId: 'h3-max', totalSlots: 3 },
    'spellCategories/trending': { title: 'Trending', order: 0, isActive: true },
    'spellCategories/trending/cards/trending_0': { title: 'Doorbell Cam', prompt: 'x', order: 0, isActive: true },
  });
});

describe('wallets', () => {
  it('owner reads own wallet and ledger', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'wallets/alice')));
    await assertSucceeds(getDocs(collection(as('alice'), 'wallets/alice/ledger')));
  });
  it('others cannot read a wallet', async () => {
    await assertFails(getDoc(doc(as('bob'), 'wallets/alice')));
    await assertFails(getDoc(doc(anon(), 'wallets/alice')));
  });
  it('wallet is not client-writable', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'wallets/alice'), { coins: 999999 }));
    await assertFails(setDoc(doc(as('bob'), 'wallets/bob'), { coins: 100 }));
    await assertFails(setDoc(doc(as('alice'), 'wallets/alice/ledger/e2'), { delta: 5, reason: 'x', refId: 'y', createdAt: t }));
  });
});

describe('notification preference', () => {
  it('owner sets notificationsFrom to a known value only', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/prefUser'), { displayName: 'P' });
    });
    await assertSucceeds(updateDoc(doc(as('prefUser'), 'users/prefUser'), { notificationsFrom: 'following' }));
    await assertFails(updateDoc(doc(as('prefUser'), 'users/prefUser'), { notificationsFrom: 'spam' }));
    await assertFails(updateDoc(doc(as('bob'), 'users/prefUser'), { notificationsFrom: 'never' }));
  });
});

describe('rateLimits', () => {
  it('clients cannot read or reset their own counters', async () => {
    await assertFails(getDoc(doc(as('alice'), 'rateLimits/alice')));
    await assertFails(setDoc(doc(as('alice'), 'rateLimits/alice'), { recommendCount: 0 }));
  });
});

describe('testers', () => {
  it('nobody can read or write the mock purchase allowlist', async () => {
    await assertFails(getDoc(doc(as('alice'), 'testers/alice')));
    await assertFails(setDoc(doc(as('alice'), 'testers/alice'), { note: 'me' }));
    await assertFails(getDoc(doc(anon(), 'testers/alice')));
  });
});

describe('posts', () => {
  it('clients cannot create posts', async () => {
    await assertFails(setDoc(doc(as('alice'), 'posts/new1'), post('alice')));
    await assertFails(addDoc(collection(as('alice'), 'posts'), post('alice', { status: 'generating' })));
  });
  it('owner edits description, hashtags, isPublished, visibility, publishedAt', async () => {
    await assertSucceeds(
      updateDoc(doc(as('alice'), 'posts/draftAlice'), {
        description: 'Hello #cats',
        hashtags: ['cats'],
        isPublished: true,
        visibility: 'public',
        publishedAt: serverTimestamp(),
      }),
    );
  });
  it('owner cannot write server fields', async () => {
    const db = as('alice');
    await assertFails(updateDoc(doc(db, 'posts/draftAlice'), { status: 'ready', videoUrl: 'https://evil' }));
    await assertFails(updateDoc(doc(db, 'posts/pubAlice'), { likesCount: 1000 }));
    await assertFails(updateDoc(doc(db, 'posts/genAlice'), { status: 'ready' }));
    await assertFails(updateDoc(doc(db, 'posts/draftAlice'), { visibility: 'private' }));
  });
  it('a generating post cannot be published', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'posts/genAlice'), { isPublished: true }));
  });
  it('others cannot edit or delete a post', async () => {
    await assertFails(updateDoc(doc(as('bob'), 'posts/pubAlice'), { description: 'hacked' }));
    await assertFails(deleteDoc(doc(as('bob'), 'posts/pubAlice')));
  });
  it('owner deletes own post', async () => {
    await assertSucceeds(deleteDoc(doc(as('alice'), 'posts/draftAlice')));
  });
  it('read: published for signed-in users, drafts for the owner only', async () => {
    await assertSucceeds(getDoc(doc(as('bob'), 'posts/pubAlice')));
    await assertFails(getDoc(doc(as('bob'), 'posts/draftAlice')));
    await assertSucceeds(getDoc(doc(as('alice'), 'posts/draftAlice')));
    await assertFails(getDoc(doc(anon(), 'posts/pubAlice')));
  });
  it('feed and profile queries', async () => {
    const bob = as('bob');
    await assertSucceeds(
      getDocs(query(collection(bob, 'posts'), where('isPublished', '==', true), where('status', '==', 'ready'), orderBy('createdAt', 'desc'))),
    );
    await assertSucceeds(
      getDocs(query(collection(bob, 'posts'), where('uid', '==', 'alice'), where('isPublished', '==', true), orderBy('createdAt', 'desc'))),
    );
    await assertFails(getDocs(query(collection(bob, 'posts'), where('uid', '==', 'alice'), orderBy('createdAt', 'desc'))));
    await assertSucceeds(getDocs(query(collection(as('alice'), 'posts'), where('uid', '==', 'alice'), orderBy('createdAt', 'desc'))));
  });
});

describe('likes and post comments', () => {
  it('user likes a published post and unlikes it', async () => {
    const bob = as('bob');
    await assertSucceeds(setDoc(doc(bob, 'posts/pubAlice/likes/bob'), { createdAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(doc(bob, 'posts/pubAlice/likes/bob')));
  });
  it('cannot like as someone else, with extra fields, or on a hidden draft', async () => {
    const bob = as('bob');
    await assertFails(setDoc(doc(bob, 'posts/pubAlice/likes/alice'), { createdAt: serverTimestamp() }));
    await assertFails(setDoc(doc(bob, 'posts/pubAlice/likes/bob'), { createdAt: serverTimestamp(), weight: 100 }));
    await assertFails(setDoc(doc(bob, 'posts/draftAlice/likes/bob'), { createdAt: serverTimestamp() }));
  });
  it('comment: own uid, 1–500 chars', async () => {
    const bob = as('bob');
    await assertSucceeds(addDoc(collection(bob, 'posts/pubAlice/comments'), { uid: 'bob', text: 'Love it', createdAt: serverTimestamp() }));
    await assertFails(addDoc(collection(bob, 'posts/pubAlice/comments'), { uid: 'alice', text: 'Spoof', createdAt: serverTimestamp() }));
    await assertFails(addDoc(collection(bob, 'posts/pubAlice/comments'), { uid: 'bob', text: '   ', createdAt: serverTimestamp() }));
    await assertFails(addDoc(collection(bob, 'posts/pubAlice/comments'), { uid: 'bob', text: 'x'.repeat(501), createdAt: serverTimestamp() }));
  });
  it('comment: delete own only', async () => {
    await assertFails(deleteDoc(doc(as('alice'), 'posts/pubAlice/comments/c1')));
    await assertSucceeds(deleteDoc(doc(as('bob'), 'posts/pubAlice/comments/c1')));
  });
});

describe('live comments, viewers, clips', () => {
  it('chat comment allowed', async () => {
    await assertSucceeds(
      addDoc(collection(as('bob'), 'lives/live1/comments'), { uid: 'bob', text: 'hi!', kind: 'chat', coins: 0, createdAt: serverTimestamp() }),
    );
  });
  it('prompt comments and paid chat are denied for clients', async () => {
    const bob = as('bob');
    await assertFails(
      addDoc(collection(bob, 'lives/live1/comments'), { uid: 'bob', text: 'make it snow', kind: 'prompt', coins: 60, createdAt: serverTimestamp() }),
    );
    await assertFails(
      addDoc(collection(bob, 'lives/live1/comments'), { uid: 'bob', text: 'make it snow', kind: 'prompt', coins: 0, createdAt: serverTimestamp() }),
    );
    await assertFails(
      addDoc(collection(bob, 'lives/live1/comments'), { uid: 'bob', text: 'hi', kind: 'chat', coins: 5, createdAt: serverTimestamp() }),
    );
    await assertFails(
      addDoc(collection(bob, 'lives/live1/comments'), { uid: 'alice', text: 'hi', kind: 'chat', coins: 0, createdAt: serverTimestamp() }),
    );
  });
  it('no chat on an ended live', async () => {
    await assertFails(
      addDoc(collection(as('bob'), 'lives/ended1/comments'), { uid: 'bob', text: 'hi', kind: 'chat', coins: 0, createdAt: serverTimestamp() }),
    );
  });
  it('viewers: own doc only', async () => {
    const bob = as('bob');
    await assertSucceeds(setDoc(doc(bob, 'lives/live1/viewers/bob'), { joinedAt: serverTimestamp() }));
    await assertFails(setDoc(doc(bob, 'lives/live1/viewers/alice'), { joinedAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(doc(bob, 'lives/live1/viewers/bob')));
  });
  it('lives and clips are functions-only', async () => {
    const alice = as('alice');
    await assertSucceeds(getDoc(doc(alice, 'lives/live1')));
    await assertFails(updateDoc(doc(alice, 'lives/live1'), { totalSlots: 999 }));
    await assertFails(setDoc(doc(alice, 'lives/live2'), { hostUid: 'alice', status: 'live' }));
    await assertFails(setDoc(doc(alice, 'lives/live1/clips/00001'), { slot: 1, status: 'ready', videoUrl: 'x' }));
  });
});

describe('notifications', () => {
  it('owner may only set readAt', async () => {
    const alice = as('alice');
    await assertSucceeds(updateDoc(doc(alice, 'users/alice/notifications/n1'), { readAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(alice, 'users/alice/notifications/n1'), { type: 'follow' }));
    await assertFails(updateDoc(doc(alice, 'users/alice/notifications/n1'), { readAt: serverTimestamp(), actorUid: 'x' }));
    await assertFails(setDoc(doc(alice, 'users/alice/notifications/n2'), { type: 'like', readAt: null }));
    await assertFails(deleteDoc(doc(alice, 'users/alice/notifications/n1')));
  });
  it('others cannot read or touch them', async () => {
    await assertFails(getDoc(doc(as('bob'), 'users/alice/notifications/n1')));
    await assertFails(setDoc(doc(as('bob'), 'users/alice/notifications/n3'), { type: 'follow', readAt: null }));
  });
});

describe('users, counters, follows', () => {
  it('owner cannot write follower counters, isSeed or coins', async () => {
    const alice = as('alice');
    await assertFails(updateDoc(doc(alice, 'users/alice'), { followersCount: 1000 }));
    await assertFails(updateDoc(doc(alice, 'users/alice'), { followingCount: 5 }));
    await assertFails(updateDoc(doc(alice, 'users/alice'), { isSeed: true }));
    await assertFails(updateDoc(doc(alice, 'users/alice'), { coins: 5000 }));
    await assertSucceeds(updateDoc(doc(alice, 'users/alice'), { bio: 'Hi there', displayName: 'Alice R.' }));
  });
  it('nobody writes someone else profile', async () => {
    await assertFails(updateDoc(doc(as('bob'), 'users/alice'), { bio: 'hacked' }));
  });
  it('follow: own following doc only, target must exist, not self', async () => {
    const alice = as('alice');
    await assertSucceeds(setDoc(doc(alice, 'users/alice/following/bob'), { createdAt: serverTimestamp() }));
    await assertFails(setDoc(doc(alice, 'users/alice/following/alice'), { createdAt: serverTimestamp() }));
    await assertFails(setDoc(doc(alice, 'users/alice/following/ghost'), { createdAt: serverTimestamp() }));
    await assertFails(setDoc(doc(as('bob'), 'users/alice/following/bob'), { createdAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(doc(alice, 'users/alice/following/bob')));
  });
  it('followers mirror is functions-only', async () => {
    await assertFails(setDoc(doc(as('alice'), 'users/bob/followers/alice'), { createdAt: serverTimestamp() }));
    await assertSucceeds(getDocs(collection(as('alice'), 'users/bob/followers')));
  });
});

describe('usernames', () => {
  it('new user claims a free username in one batch', async () => {
    const db = as('carol');
    const b = writeBatch(db);
    b.set(doc(db, 'usernames/carol.k'), { uid: 'carol' });
    b.set(doc(db, 'users/carol'), {
      username: 'carol.k',
      usernameLower: 'carol.k',
      displayName: 'Carol',
      profileSetupComplete: true,
      createdAt: serverTimestamp(),
    });
    await assertSucceeds(b.commit());
  });
  it('a taken username cannot be claimed', async () => {
    const db = as('carol');
    const b = writeBatch(db);
    b.set(doc(db, 'usernames/alice'), { uid: 'carol' });
    b.set(doc(db, 'users/carol'), { username: 'alice', usernameLower: 'alice', displayName: 'Carol' });
    await assertFails(b.commit());
    // Profile alone, pointing at someone else's name:
    await assertFails(setDoc(doc(db, 'users/carol'), { username: 'alice', usernameLower: 'alice' }));
  });
  it('username format and profile link are enforced', async () => {
    const db = as('carol');
    await assertFails(setDoc(doc(db, 'usernames/carol'), { uid: 'carol' })); // profile does not claim it
    const bad = writeBatch(db);
    bad.set(doc(db, 'usernames/Carol!'), { uid: 'carol' });
    bad.set(doc(db, 'users/carol'), { username: 'Carol!', usernameLower: 'carol!' });
    await assertFails(bad.commit());
  });
  it('rename: release old, claim new, update profile in one batch', async () => {
    const db = as('alice');
    const b = writeBatch(db);
    b.delete(doc(db, 'usernames/alice'));
    b.set(doc(db, 'usernames/alice.new'), { uid: 'alice' });
    b.update(doc(db, 'users/alice'), { username: 'alice.new', usernameLower: 'alice.new' });
    await assertSucceeds(b.commit());
  });
  it('cannot release a name the profile still uses, or someone else name', async () => {
    await assertFails(deleteDoc(doc(as('alice'), 'usernames/alice')));
    await assertFails(deleteDoc(doc(as('bob'), 'usernames/alice')));
  });
  it('new profile cannot start with counters or seed flag', async () => {
    const db = as('dave');
    await assertFails(setDoc(doc(db, 'users/dave'), { displayName: 'Dave', followersCount: 50 }));
    await assertFails(setDoc(doc(db, 'users/dave'), { displayName: 'Dave', isSeed: true }));
    await assertSucceeds(setDoc(doc(db, 'users/dave'), { displayName: 'Dave', followersCount: 0, followingCount: 0 }));
  });
});

describe('reports and spells', () => {
  it('reports: create only, as yourself', async () => {
    const bob = as('bob');
    const report = { reporterId: 'bob', targetPostId: 'pubAlice', targetUserId: 'alice', reason: 'spam', createdAt: serverTimestamp(), status: 'pending' };
    await assertSucceeds(addDoc(collection(bob, 'reports'), report));
    await assertFails(addDoc(collection(bob, 'reports'), { ...report, reporterId: 'alice' }));
    await assertFails(addDoc(collection(bob, 'reports'), { ...report, status: 'resolved' }));
    await assertFails(getDocs(collection(bob, 'reports')));
  });
  it('spell catalog: signed-in read, no writes', async () => {
    await assertSucceeds(getDocs(collection(as('bob'), 'spellCategories/trending/cards')));
    await assertFails(getDoc(doc(anon(), 'spellCategories/trending')));
    await assertFails(setDoc(doc(as('bob'), 'spellCategories/trending'), { title: 'x', order: 0, isActive: true }));
  });
  it('internal collections are closed', async () => {
    await assertFails(getDoc(doc(as('alice'), 'functionEvents/e1')));
  });
});
