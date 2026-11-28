/**
 * Demo content for Unreel (docs/backend-contract.md "Seed").
 *
 *   npm run seed                         # real project orvion-unreel (needs ADC)
 *   npm run seed:wipe                    # delete everything with isSeed == true
 *   npm run seed -- --project <id> --bucket <name>
 *
 * Emulators: when FIRESTORE_EMULATOR_HOST / FIREBASE_STORAGE_EMULATOR_HOST are
 * set it writes there instead (both must be set; project defaults to
 * demo-unreel). With FIREBASE_AUTH_EMULATOR_HOST it also creates an emulator
 * test login (TEST_USER below) with coins. The only live it creates is the
 * demo live (`isDemo: true`, never calls fal), replaced on every run.
 */
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { createHash, randomUUID } from 'crypto';
import { promises as fs } from 'fs';
import * as path from 'path';
import {
  AVATARS,
  CARDS,
  CATEGORIES,
  COMMENT_TEXTS,
  DEMO_COMMENTS,
  DEMO_LIVE_HOST,
  DEMO_LIVE_HOURS,
  spellPrompts,
  DEMO_LIVE_ID,
  DEMO_LOOP,
  DEMO_VIEWER_COUNT,
  POSTS,
  SCENE_TAGS,
  SCENES,
  USERS,
} from './seed-data';

const ASSETS = path.resolve(__dirname, '../../assets/mock');

/** Emulator-only login created by the seed (never on a real project). */
const TEST_USER = {
  uid: 'emulator_tester',
  email: 'tester@unreel.test',
  password: 'unreel-emulator-only',
  username: 'tester',
  coins: 5000,
};

function arg(name: string): string | undefined {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 ? process.argv[i + 1] : undefined;
}
const flag = (name: string) => process.argv.includes(`--${name}`);

const emu = {
  firestore: process.env.FIRESTORE_EMULATOR_HOST,
  storage: process.env.FIREBASE_STORAGE_EMULATOR_HOST,
  auth: process.env.FIREBASE_AUTH_EMULATOR_HOST,
};
const useEmulator = !!(emu.firestore || emu.storage || emu.auth);
if (useEmulator && !(emu.firestore && emu.storage)) {
  console.error(
    'Refusing to mix emulator and real project: set BOTH FIRESTORE_EMULATOR_HOST and FIREBASE_STORAGE_EMULATOR_HOST (or neither).',
  );
  process.exit(1);
}
const projectId = arg('project') ?? (useEmulator ? 'demo-unreel' : 'orvion-unreel');
if (!useEmulator && projectId.startsWith('demo-')) {
  console.error(`"${projectId}" is an emulator-only project id. Start the emulators and set the *_EMULATOR_HOST variables.`);
  process.exit(1);
}
const bucketName = arg('bucket') ?? `${projectId}.firebasestorage.app`;

initializeApp(
  useEmulator ? { projectId, storageBucket: bucketName } : { credential: applicationDefault(), projectId, storageBucket: bucketName },
);
const db: Firestore = getFirestore();
const bucket = getStorage().bucket(bucketName);

function downloadUrl(file: string, token: string): string {
  const base = emu.storage ? `http://${emu.storage.replace(/^https?:\/\//, '')}` : 'https://firebasestorage.googleapis.com';
  return `${base}/v0/b/${bucketName}/o/${encodeURIComponent(file)}?alt=media&token=${token}`;
}

/** Uploads a bundled file to seed/…, reusing the existing token when unchanged. */
async function upload(local: string, dest: string, contentType: string): Promise<string> {
  const data = await fs.readFile(local);
  const md5 = createHash('md5').update(data).digest('base64');
  const file = bucket.file(dest);
  const [exists] = await file.exists();
  if (exists) {
    const [meta] = await file.getMetadata();
    const token = String(meta.metadata?.firebaseStorageDownloadTokens ?? '').split(',')[0];
    if (meta.md5Hash === md5 && token) return downloadUrl(dest, token);
  }
  const token = randomUUID();
  await file.save(data, {
    resumable: false,
    metadata: {
      contentType,
      cacheControl: 'public,max-age=31536000',
      metadata: { firebaseStorageDownloadTokens: token, isSeed: 'true' },
    },
  });
  return downloadUrl(dest, token);
}

async function uploadMedia() {
  const videos = Object.keys(SCENES);
  const media: Record<string, { video: string; thumb: string }> = {};
  const avatars: Record<string, string> = {};
  let done = 0;
  for (const name of videos) {
    const [video, thumb] = await Promise.all([
      upload(path.join(ASSETS, 'videos', `${name}.mp4`), `seed/videos/${name}.mp4`, 'video/mp4'),
      upload(path.join(ASSETS, 'thumbs', `${name}.jpg`), `seed/thumbs/${name}.jpg`, 'image/jpeg'),
    ]);
    media[name] = { video, thumb };
    process.stdout.write(`\r  media ${++done}/${videos.length}`);
  }
  for (const a of AVATARS) {
    avatars[a] = await upload(path.join(ASSETS, 'avatars', `${a}.jpg`), `seed/avatars/${a}.jpg`, 'image/jpeg');
  }
  process.stdout.write('\n');
  return { media, avatars };
}

const hashtagsOf = (s: string) => [...new Set([...s.toLowerCase().matchAll(/#(\w+)/g)].map((m) => m[1]))];

async function seed() {
  const { media, avatars } = await uploadMedia();
  const writer = db.bulkWriter();
  const now = Date.now();
  const ts = (ms: number) => Timestamp.fromMillis(ms);
  const HOUR = 3600_000;
  const DAY = 24 * HOUR;

  // Spell catalog.
  CATEGORIES.forEach(([id, title], order) => {
    const cat = db.collection('spellCategories').doc(id);
    writer.set(cat, { title, order, isActive: true, isSeed: true });
    (CARDS[id] ?? []).forEach(([video, cardTitle], i) => {
      writer.set(cat.collection('cards').doc(`${id}_${i}`), {
        title: cardTitle,
        prompt: SCENES[video],
        ...spellPrompts(video, SCENES[video]),
        thumbnailUrl: media[video].thumb,
        videoUrl: media[video].video,
        order: i,
        isActive: true,
        isSeed: true,
      });
    });
  });

  // Users follow each other in a ring (same as the app mock).
  const ids = USERS.map((u) => u[0]);
  const following = new Map<string, string[]>();
  ids.forEach((id, i) => {
    following.set(id, [1, 2, 3, 4].map((k) => ids[(i + k * 2) % ids.length]).filter((t) => t !== id));
  });
  const followers = new Map<string, string[]>(ids.map((id) => [id, []]));
  for (const [id, targets] of following) for (const t of targets) followers.get(t)!.push(id);

  USERS.forEach(([uid, username, displayName, avatar, bio], i) => {
    const created = ts(now - (60 + i) * DAY);
    writer.set(db.collection('users').doc(uid), {
      username,
      usernameLower: username.toLowerCase(),
      displayName,
      photoURL: avatars[avatar],
      bio,
      createdAt: created,
      lastLoginAt: ts(now - i * HOUR),
      profileSetupComplete: true,
      followersCount: followers.get(uid)!.length,
      followingCount: following.get(uid)!.length,
      blockedUsers: [],
      signUpProvider: 'seed',
      isSeed: true,
    });
    writer.set(db.collection('usernames').doc(username.toLowerCase()), { uid, isSeed: true });
    for (const target of following.get(uid)!) {
      // isSeed tells the follow trigger to leave the precomputed counters alone.
      writer.set(db.collection('users').doc(uid).collection('following').doc(target), { createdAt: created, isSeed: true });
      writer.set(db.collection('users').doc(target).collection('followers').doc(uid), { createdAt: created, isSeed: true });
    }
  });

  // Posts with deterministic likes and comments.
  POSTS.forEach(([video, uid, description], i) => {
    const id = `seed_post_${i + 1}`;
    const createdMs = now - (3 + i * 7) * HOUR;
    const likers = Array.from({ length: 2 + ((i * 3) % ids.length) }, (_, k) => ids[(i + k) % ids.length]);
    const comments = Array.from({ length: (i * 5) % 4 }, (_, k) => ({
      id: `${id}_c${k}`,
      uid: ids[(i + k + 3) % ids.length],
      text: COMMENT_TEXTS[(i + k) % COMMENT_TEXTS.length],
      createdAt: ts(createdMs + (20 + k * 35) * 60_000),
    }));
    const ref = db.collection('posts').doc(id);
    writer.set(ref, {
      uid,
      kind: 'reel',
      prompt: SCENES[video],
      expandedPrompt: null,
      description,
      hashtags: hashtagsOf(description),
      modelId: 'minimax/h3-max/text-to-video',
      spellId: null,
      categoryId: null,
      status: 'ready',
      isPublished: true,
      visibility: 'public',
      videoUrl: media[video].video,
      thumbnailUrl: media[video].thumb,
      storagePath: `seed/videos/${video}.mp4`,
      createdAt: ts(createdMs),
      publishedAt: ts(createdMs),
      generationStartedAt: ts(createdMs),
      likesCount: likers.length,
      commentsCount: comments.length,
      viewCount: 120 + ((i * 137) % 900),
      errorMessage: null,
      falRequestId: null,
      coinsCharged: 0,
      isSeed: true,
    });
    for (const liker of likers) writer.set(ref.collection('likes').doc(liker), { createdAt: ts(createdMs + HOUR), isSeed: true });
    for (const c of comments) writer.set(ref.collection('comments').doc(c.id), { uid: c.uid, text: c.text, createdAt: c.createdAt, isSeed: true });
  });

  await writer.close();
  console.log(`  ${CATEGORIES.length} spell categories, ${Object.values(CARDS).flat().length} cards, ${USERS.length} users, ${POSTS.length} posts`);

  await seedDemoLive(media);

  if (useEmulator && emu.auth) await seedEmulatorTester();
}

/**
 * Demo live (contract "Demo live"): H3 Max, startedAt = now, endsAt = now + 1 year,
 * 24 looping ready clips, the whole scene library in demoScenes, some chat.
 * Replaced on every run. sendLivePrompt answers it without fal.
 */
async function seedDemoLive(media: Record<string, { video: string; thumb: string }>) {
  const old = await db.collection('lives').where('isSeed', '==', true).get();
  for (const l of old.docs) await db.recursiveDelete(l.ref);
  const liveRef = db.collection('lives').doc(DEMO_LIVE_ID);
  await db.recursiveDelete(liveRef);

  const CLIP_MS = 5000;
  const COINS_PER_CLIP = 60; // H3 Max live clip (functions/src/pricing.ts)
  const now = Date.now();
  const totalSlots = (DEMO_LIVE_HOURS * 3600_000) / CLIP_MS;
  const writer = db.bulkWriter();

  const demoScenes = Object.keys(SCENES).map((name) => ({
    videoUrl: media[name].video,
    thumbnailUrl: media[name].thumb,
    prompt: SCENES[name],
    tags: SCENE_TAGS[name] ?? [],
  }));

  writer.set(liveRef, {
    hostUid: DEMO_LIVE_HOST,
    modelId: 'h3-max',
    status: 'live',
    createdAt: Timestamp.fromMillis(now),
    startedAt: Timestamp.fromMillis(now),
    endsAt: Timestamp.fromMillis(now + totalSlots * CLIP_MS),
    totalSlots,
    coinsPerClip: COINS_PER_CLIP,
    totalCoins: totalSlots * COINS_PER_CLIP,
    viewerCount: DEMO_VIEWER_COUNT,
    currentScenePrompt: SCENES[DEMO_LOOP[0]],
    scenePromptSlot: -1,
    pendingPrompts: [],
    isDemo: true,
    demoClipCount: DEMO_LOOP.length,
    demoScenes,
    demoLastAnsweredSlot: -1,
    isSeed: true,
  });

  const promptBySlot = new Map<number, { uid: string; text: string; commentId: string }>();
  DEMO_COMMENTS.forEach(([uid, text, promptSlot], i) => {
    const commentId = `demo_c${String(i).padStart(2, '0')}`;
    const isPrompt = promptSlot !== null;
    if (isPrompt) promptBySlot.set(promptSlot, { uid, text, commentId });
    writer.set(liveRef.collection('comments').doc(commentId), {
      uid,
      text,
      kind: isPrompt ? 'prompt' : 'chat',
      coins: isPrompt ? COINS_PER_CLIP : 0,
      createdAt: Timestamp.fromMillis(now - (DEMO_COMMENTS.length - i) * 25_000),
      isSeed: true,
    });
  });

  DEMO_LOOP.forEach((name, slot) => {
    const asked = promptBySlot.get(slot);
    writer.set(liveRef.collection('clips').doc(String(slot).padStart(5, '0')), {
      slot,
      prompt: SCENES[name],
      request: asked?.text ?? null,
      byUid: asked?.uid ?? DEMO_LIVE_HOST,
      commentId: asked?.commentId ?? null,
      status: 'ready',
      videoUrl: media[name].video,
      thumbnailUrl: media[name].thumb,
      falRequestId: null,
      coinsCharged: 0,
      createdAt: Timestamp.fromMillis(now),
      readyAt: Timestamp.fromMillis(now),
      isDemo: true,
      isSeed: true,
    });
  });
  await writer.close();
  console.log(`  demo live ${DEMO_LIVE_ID} by ${DEMO_LIVE_HOST}: ${DEMO_LOOP.length} loop clips, ${demoScenes.length} scenes, ${DEMO_COMMENTS.length} comments, ends in ${DEMO_LIVE_HOURS} h`);
}

/** Emulator only: a ready-to-use login with coins. */
async function seedEmulatorTester() {
  const auth = getAuth();
  try {
    await auth.getUser(TEST_USER.uid);
  } catch {
    await auth.createUser({
      uid: TEST_USER.uid,
      email: TEST_USER.email,
      password: TEST_USER.password,
      emailVerified: true,
      displayName: 'Emulator Tester',
    });
  }
  const batch = db.batch();
  batch.set(db.collection('users').doc(TEST_USER.uid), {
    username: TEST_USER.username,
    usernameLower: TEST_USER.username,
    displayName: 'Emulator Tester',
    photoURL: null,
    bio: 'Local emulator account',
    createdAt: FieldValue.serverTimestamp(),
    lastLoginAt: FieldValue.serverTimestamp(),
    profileSetupComplete: true,
    followersCount: 0,
    followingCount: 0,
    blockedUsers: [],
    signUpProvider: 'password',
    isSeed: true,
  }, { merge: true });
  batch.set(db.collection('usernames').doc(TEST_USER.username), { uid: TEST_USER.uid, isSeed: true });
  batch.set(db.collection('wallets').doc(TEST_USER.uid), {
    coins: TEST_USER.coins,
    unreelPlusUntil: null,
    updatedAt: FieldValue.serverTimestamp(),
    isSeed: true,
  });
  batch.set(db.collection('wallets').doc(TEST_USER.uid).collection('ledger').doc('mock_purchase_seed'), {
    delta: TEST_USER.coins,
    reason: 'mock_purchase',
    refId: 'seed',
    createdAt: FieldValue.serverTimestamp(),
  });
  await batch.commit();
  console.log(`  emulator login ${TEST_USER.email} (password in functions/scripts/seed.ts), ${TEST_USER.coins} coins`);
}

async function wipe() {
  const seedUsers = await db.collection('users').where('isSeed', '==', true).get();
  const seedIds = new Set(seedUsers.docs.map((d) => d.id));

  const posts = await db.collection('posts').where('isSeed', '==', true).get();
  for (const p of posts.docs) await db.recursiveDelete(p.ref);

  // Real users who followed a seed user: remove those follows first (the
  // follow trigger then fixes their counters), then the seed users.
  for (const u of seedUsers.docs) {
    const mirror = await u.ref.collection('followers').get();
    const writer = db.bulkWriter();
    for (const f of mirror.docs) {
      if (!seedIds.has(f.id)) writer.delete(db.collection('users').doc(f.id).collection('following').doc(u.id));
    }
    await writer.close();
  }
  for (const u of seedUsers.docs) await db.recursiveDelete(u.ref);

  const names = await db.collection('usernames').where('isSeed', '==', true).get();
  await Promise.all(names.docs.map((d) => d.ref.delete()));
  const cats = await db.collection('spellCategories').where('isSeed', '==', true).get();
  for (const c of cats.docs) await db.recursiveDelete(c.ref);
  const wallets = await db.collection('wallets').where('isSeed', '==', true).get();
  for (const w of wallets.docs) await db.recursiveDelete(w.ref);
  const lives = await db.collection('lives').where('isSeed', '==', true).get();
  for (const l of lives.docs) await db.recursiveDelete(l.ref);

  await bucket.deleteFiles({ prefix: 'seed/' });
  if (useEmulator && emu.auth) await getAuth().deleteUser(TEST_USER.uid).catch(() => undefined);
  console.log(`  removed ${posts.size} posts, ${seedUsers.size} users, ${names.size} usernames, ${cats.size} categories, ${lives.size} demo live(s), seed/ files`);
}

async function main() {
  const where = useEmulator ? `EMULATOR (firestore ${emu.firestore}, storage ${emu.storage})` : 'REAL PROJECT';
  console.log(`Unreel seed → ${projectId} / ${bucketName} [${where}]`);
  if (flag('wipe')) await wipe();
  else await seed();
  console.log('Done.');
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
