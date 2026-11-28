/**
 * End-to-end smoke test against the local emulators with FAKE_FAL=1 (no fal
 * calls, no money). Needs `npm run emulators` (or EMULATOR_PROJECT=demo-unreel …)
 * and `npm run seed:emulator` first. Run:  npm run smoke
 */
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

// Only ever talks to the local emulators (auth, functions, Firestore below).
const PROJECT = process.env.SMOKE_PROJECT ?? 'orvion-unreel';
const AUTH = '127.0.0.1:9099';
const FUNCTIONS = 'http://127.0.0.1:5001';
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';

initializeApp({ projectId: PROJECT });
const db = getFirestore();
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function signUp(email: string, password: string): Promise<{ uid: string; idToken: string }> {
  const base = `http://${AUTH}/identitytoolkit.googleapis.com/v1/accounts`;
  let res = await fetch(`${base}:signInWithPassword?key=fake`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  if (!res.ok) {
    res = await fetch(`${base}:signUp?key=fake`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    });
  }
  const j = (await res.json()) as { localId: string; idToken: string };
  assert.ok(j.idToken, `auth failed for ${email}`);
  return { uid: j.localId, idToken: j.idToken };
}

async function call<T = Record<string, unknown>>(name: string, idToken: string, data: unknown): Promise<T> {
  const res = await fetch(`${FUNCTIONS}/${PROJECT}/us-central1/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${idToken}` },
    body: JSON.stringify({ data }),
  });
  const j = (await res.json()) as { result?: T; error?: { status: string; message: string } };
  if (j.error) throw Object.assign(new Error(`${name}: ${j.error.status} ${j.error.message}`), { status: j.error.status });
  return j.result as T;
}

async function waitFor<T>(label: string, fn: () => Promise<T | null | undefined | false>, timeoutMs = 30_000): Promise<T> {
  const until = Date.now() + timeoutMs;
  while (Date.now() < until) {
    const v = await fn();
    if (v) return v;
    await sleep(500);
  }
  throw new Error(`timeout: ${label}`);
}

const coins = async (uid: string) => ((await db.doc(`wallets/${uid}`).get()).get('coins') as number) ?? 0;

async function main() {
  const seeded = await db.collection('posts').where('isSeed', '==', true).limit(1).get();
  assert.ok(!seeded.empty, 'Run `npm run seed` against the emulators first.');

  const stamp = Date.now();
  const me = await signUp(`smoke${stamp}@unreel.test`, 'smoke-password-1');
  await db.doc(`users/${me.uid}`).set({ username: `smoke${stamp}`.slice(0, 20), usernameLower: `smoke${stamp}`.slice(0, 20), displayName: 'Smoke' });
  const log = (m: string) => console.log(`✔ ${m}`);

  // Mock purchases
  assert.equal((await call<{ coins: number }>('mockPurchaseCoins', me.idToken, { coins: 1000 })).coins, 1000);
  const plus = await call<{ unreelPlusUntil: number; coins: number }>('mockPurchaseUnreelPlus', me.idToken, {});
  assert.equal(plus.coins, 2000);
  assert.ok(plus.unreelPlusUntil > Date.now());
  await call('mockCancelUnreelPlus', me.idToken, {});
  assert.equal((await db.doc(`wallets/${me.uid}`).get()).get('unreelPlusUntil'), null);
  await assert.rejects(call('mockPurchaseCoins', me.idToken, { coins: 7 }), /invalid-argument|INVALID_ARGUMENT/);
  log('mock purchases: 2000 coins, Unreel+ on/off');

  // Reel → ready via fake fal (same completion path as the webhook)
  const { postId } = await call<{ postId: string }>('generateReel', me.idToken, { prompt: 'A cat surfing a wave #cats', style: 'Cinematic' });
  assert.equal(await coins(me.uid), 2000 - 96);
  await assert.rejects(call('generateReel', me.idToken, { prompt: 'second' }), /One reel at a time/);
  const post = await waitFor('reel ready', async () => {
    const s = await db.doc(`posts/${postId}`).get();
    if (s.get('status') === 'error') throw new Error(`reel errored: ${s.get('errorMessage')}`);
    return s.get('status') === 'ready' ? s : null;
  });
  assert.match(post.get('videoUrl'), new RegExp(`videos%2F${me.uid}%2F${postId}\\.mp4`));
  assert.ok(post.get('expandedPrompt')?.includes('A cat surfing'));
  assert.deepEqual(post.get('hashtags'), ['cats']);
  const thumb = post.get('thumbnailUrl') as string | null;
  assert.ok((await db.doc(`users/${me.uid}/notifications/gen_${postId}`).get()).exists);
  const video = await fetch(post.get('videoUrl'));
  assert.ok(video.ok, 'stored video downloads');
  log(`reel ready (96 coins, video copied to Storage, thumbnail ${thumb ? 'extracted' : 'missing'}, notification)`);

  // fal error → post error + refund (second ledger entry)
  const bad = await call<{ postId: string }>('generateReel', me.idToken, { prompt: 'This one fails FAKE_FAL_ERROR' });
  const badPost = await waitFor('reel error', async () => {
    const s = await db.doc(`posts/${bad.postId}`).get();
    return s.get('status') === 'error' ? s : null;
  });
  assert.match(badPost.get('errorMessage'), /forced error/);
  assert.equal(await coins(me.uid), 2000 - 96);
  assert.equal((await db.doc(`wallets/${me.uid}/ledger/refund_${bad.postId}`).get()).get('delta'), 96);
  log('fal error → post error, 96 coins refunded');

  // Spell with a real JPEG
  const jpeg = readFileSync(resolve(__dirname, '../../assets/mock/avatars/a1.jpg')).toString('base64');
  const spell = await call<{ postId: string }>('castSpell', me.idToken, {
    categoryId: 'trending',
    cardId: 'trending_0',
    imageBase64: `data:image/jpeg;base64,${jpeg}`,
  });
  const sp = await waitFor('spell ready', async () => {
    const s = await db.doc(`posts/${spell.postId}`).get();
    if (s.get('status') === 'error') throw new Error(`spell errored: ${s.get('errorMessage')}`);
    return s.get('status') === 'ready' ? s : null;
  });
  assert.equal(sp.get('kind'), 'spell');
  assert.ok(String(sp.get('sourceImageUrl')).includes('uploads%2F'));
  // trending_0 has a nanobananaPrompt: edit step (fake) + Grok video, 120 coins.
  assert.equal(sp.get('modelId'), 'xai/grok-imagine-video/image-to-video');
  assert.equal(await coins(me.uid), 2000 - 96 - 120);
  log('spell ready (two-step Genso flow, photo under uploads/, 120 coins)');

  // FLUX reel: 203 coins, no expanded_prompt (user prompt stays the shown prompt).
  await assert.rejects(call('generateReel', me.idToken, { prompt: 'x', model: 'sora' }), /invalid-argument|INVALID_ARGUMENT/);
  const beforeFlux = await coins(me.uid);
  const fluxReel = await call<{ postId: string }>('generateReel', me.idToken, { prompt: 'A jazz band plays on a rooftop', model: 'flux-3-max' });
  assert.equal(await coins(me.uid), beforeFlux - 203);
  const fr = await waitFor('flux reel ready', async () => {
    const s = await db.doc(`posts/${fluxReel.postId}`).get();
    if (s.get('status') === 'error') throw new Error(`flux reel errored: ${s.get('errorMessage')}`);
    return s.get('status') === 'ready' ? s : null;
  });
  assert.equal(fr.get('modelId'), 'blackforestlabs/flux-3-max/text-to-video');
  assert.equal(fr.get('expandedPrompt'), null);
  assert.equal(fr.get('prompt'), 'A jazz band plays on a rooftop');
  log('FLUX reel ready (203 coins, modelId = FLUX endpoint, no expanded prompt)');

  // Live: 3 H3 slots (180 coins), one viewer prompt, then the host ends it.
  const viewer = await signUp(`viewer${stamp}@unreel.test`, 'smoke-password-1');
  await call('mockPurchaseCoins', viewer.idToken, { coins: 1000 });
  const before = await coins(me.uid);
  const { liveId } = await call<{ liveId: string }>('startLive', me.idToken, { modelId: 'h3-max', coins: 200, prompt: 'A lighthouse on a cliff at dusk, waves crashing' });
  assert.equal(await coins(me.uid), before - 180);
  await assert.rejects(call('startLive', me.idToken, { modelId: 'h3-max', coins: 60, prompt: 'again' }), /already have a live/);
  await waitFor('clip 0 ready', async () => (await db.doc(`lives/${liveId}/clips/00000`).get()).get('status') === 'ready');
  await call('sendLivePrompt', viewer.idToken, { liveId, text: 'make it snow' });
  assert.equal(await coins(viewer.uid), 1000 - 60);
  let live = await db.doc(`lives/${liveId}`).get();
  assert.equal(live.get('totalSlots'), 4);
  assert.equal(live.get('status'), 'live');
  const promptClip = await waitFor('viewer prompt clip', async () => {
    const clips = await db.collection(`lives/${liveId}/clips`).where('commentId', '!=', null).get();
    const c = clips.docs.find((d) => d.get('status') === 'ready');
    return c ?? null;
  }, 40_000);
  assert.equal(promptClip.get('request'), 'make it snow');
  assert.equal(promptClip.get('byUid'), viewer.uid);
  live = await db.doc(`lives/${liveId}`).get();
  assert.ok(String(live.get('currentScenePrompt')).includes('make it snow'));
  log(`live: clip 0 + Cloud Tasks slots, viewer prompt became slot ${promptClip.get('slot')}`);

  await call('endLive', me.idToken, { liveId });
  live = await db.doc(`lives/${liveId}`).get();
  assert.equal(live.get('status'), 'ended');
  const generated = (await db.collection(`lives/${liveId}/clips`).get()).size;
  assert.equal(live.get('totalSlots'), generated);
  assert.equal(await coins(me.uid), before - 180 + live.get('refundedCoins'));
  log(`live ended by host: ${generated} clips generated, ${live.get('refundedCoins')} coins refunded`);

  // FLUX live, 2 slots (406 coins), ended right after slot 0 → slot 1 refunded.
  const before2 = await coins(me.uid);
  const flux = await call<{ liveId: string }>('startLive', me.idToken, { modelId: 'flux-3-max', coins: 450, prompt: 'A neon city street in the rain' });
  assert.equal(await coins(me.uid), before2 - 406);
  await waitFor('flux clip 0 ready', async () => (await db.doc(`lives/${flux.liveId}/clips/00000`).get()).get('status') === 'ready');
  const fluxClip = await db.doc(`lives/${flux.liveId}/clips/00000`).get();
  assert.equal(fluxClip.get('prompt'), 'A neon city street in the rain'); // FLUX: no expanded_prompt
  await call('endLive', me.idToken, { liveId: flux.liveId });
  const fluxLive = await db.doc(`lives/${flux.liveId}`).get();
  assert.equal(fluxLive.get('refundedCoins'), 203);
  assert.equal(await coins(me.uid), before2 - 203);
  await assert.rejects(call('sendLivePrompt', viewer.idToken, { liveId: flux.liveId, text: 'too late' }), /ended/);
  log('FLUX live ended early: unplayed slot refunded (203), prompts rejected after end');

  // Demo live (seeded): prompt answered instantly, no fal, no task.
  const demoRef = db.doc('lives/seed_demo_live');
  const demo0 = await demoRef.get();
  assert.equal(demo0.get('isDemo'), true, 'seed:emulator must have created the demo live');
  const viewerBefore = await coins(viewer.uid);
  await call('sendLivePrompt', viewer.idToken, { liveId: 'seed_demo_live', text: 'add a dancing dog 🐶' });
  const demo1 = await demoRef.get();
  const target = demo1.get('demoLastAnsweredSlot') as number;
  const answer = await db.doc(`lives/seed_demo_live/clips/${String(target).padStart(5, '0')}`).get();
  assert.equal(answer.get('status'), 'ready');
  assert.equal(answer.get('request'), 'add a dancing dog 🐶');
  assert.equal(answer.get('byUid'), viewer.uid);
  assert.match(answer.get('prompt'), /dog|puppy/i);
  assert.ok((await db.doc(`lives/seed_demo_live/comments/${answer.get('commentId')}`).get()).get('kind') === 'prompt');
  assert.equal(await coins(viewer.uid), viewerBefore - 60);
  assert.equal(demo1.get('endsAt').toMillis(), demo0.get('endsAt').toMillis() + 5000);
  assert.equal(demo1.get('totalSlots'), demo0.get('totalSlots') + 1);
  assert.ok(target >= (demo0.get('demoClipCount') as number));
  await call('sendLivePrompt', viewer.idToken, { liveId: 'seed_demo_live', text: 'qwzx something random' });
  assert.equal((await demoRef.get()).get('demoLastAnsweredSlot'), target + 1);
  const generating = await db.collection('lives/seed_demo_live/clips').where('status', '!=', 'ready').get();
  assert.equal(generating.size, 0);
  log(`demo live: prompt answered instantly at slot ${target} (60 coins, endsAt +5 s, no fal/task)`);

  // 1-slot live ends by itself (end-check task at endsAt + 2 s).
  const short = await call<{ liveId: string }>('startLive', me.idToken, { modelId: 'h3-max', coins: 60, prompt: 'Fireflies over a pond' });
  await waitFor('live ends naturally', async () => (await db.doc(`lives/${short.liveId}`).get()).get('status') === 'ended', 45_000);
  assert.equal((await db.doc(`lives/${short.liveId}`).get()).get('refundedCoins'), 0);
  log('1-slot live ended on its own at endsAt');

  // falWebhook HTTP handler: secret check and idempotent no-op.
  const secret = /FAL_WEBHOOK_SECRET=(.*)/.exec(readFileSync(resolve(__dirname, '../.secret.local'), 'utf8'))?.[1]?.trim() ?? '';
  const hook = (q: string) =>
    fetch(`${FUNCTIONS}/${PROJECT}/us-central1/falWebhook?${q}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ request_id: 'x', status: 'OK', payload: { video: { url: 'https://example.com/v.mp4' } } }),
    });
  assert.equal((await hook('secret=wrong&kind=post&id=abc')).status, 403);
  const replay = await hook(`secret=${encodeURIComponent(secret)}&kind=post&id=${postId}`);
  assert.equal(replay.status, 200);
  assert.equal(await replay.text(), 'ignored');
  log('falWebhook: bad secret 403, replay on a finished post ignored');

  // Social triggers
  await db.doc(`users/${me.uid}/following/seed_u1`).set({ createdAt: FieldValue.serverTimestamp() });
  await waitFor('follow mirror', async () => (await db.doc(`users/seed_u1/followers/${me.uid}`).get()).exists);
  assert.equal((await db.doc(`users/${me.uid}`).get()).get('followingCount'), 1);
  const likesBefore = (await db.doc('posts/seed_post_1').get()).get('likesCount') as number;
  await db.doc(`posts/seed_post_1/likes/${me.uid}`).set({ createdAt: FieldValue.serverTimestamp() });
  await waitFor('like counted', async () => (await db.doc('posts/seed_post_1').get()).get('likesCount') === likesBefore + 1);
  await waitFor('like notification', async () => (await db.doc(`users/seed_u3/notifications/like_seed_post_1_${me.uid}`).get()).exists);
  log('follow mirror + counters, like counter + notification');

  // Delete account (viewer)
  await call('deleteMyAccount', viewer.idToken, {});
  assert.equal((await db.doc(`wallets/${viewer.uid}`).get()).exists, false);
  log('deleteMyAccount');

  console.log('\nSmoke test passed.');
}

main().catch((err) => {
  console.error('\n✘', err);
  process.exit(1);
});
