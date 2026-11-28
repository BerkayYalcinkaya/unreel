import { HttpsError, onCall } from 'firebase-functions/https';
import { db, FieldValue, Timestamp } from '../admin';
import { ALLOW_MOCK_PURCHASES, MOCK_COIN_PACKS, REGION, UNREEL_PLUS_COINS, UNREEL_PLUS_DAYS } from '../config';
import { takeFromWindow } from '../recommend';
import { dataOf, requireUid } from '../util';
import { coinsOf, credit, walletRef } from '../wallet';

const opts = { region: REGION, memory: '256MiB' as const, timeoutSeconds: 30 };

/** Test purchases per user per hour (any signed-in account). */
export const MOCK_PURCHASES_PER_HOUR = 20;

/**
 * Mock purchases (until the store is wired) work for every signed-in
 * account so testers and judges can top up. A per-user cap of 20 per hour
 * (rateLimits/{uid}) keeps a script from minting coins without limit.
 */
async function requireMockPurchases(uid: string): Promise<void> {
  if (!ALLOW_MOCK_PURCHASES.value()) {
    throw new HttpsError('failed-precondition', 'Mock purchases are disabled.', { reason: 'mock-disabled' });
  }
  const ref = db().collection('rateLimits').doc(uid);
  const allowed = await db().runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const { allowed: ok, next } = takeFromWindow(
      { windowStart: snap.get('mockWindowStart'), count: snap.get('mockCount') },
      Date.now(),
      MOCK_PURCHASES_PER_HOUR,
    );
    if (ok) tx.set(ref, { mockWindowStart: next.windowStart, mockCount: next.count }, { merge: true });
    return ok;
  });
  if (!allowed) {
    throw new HttpsError('resource-exhausted', 'That is a lot of test coins. Try again in a bit.', { reason: 'mock-limit' });
  }
}

const newRefId = () => db().collection('_').doc().id;

/** mockPurchaseCoins { coins: 1000 | 2000 | 5000 | 10000 } → { coins } (new balance). */
export const mockPurchaseCoins = onCall(opts, async (request) => {
  const uid = requireUid(request);
  await requireMockPurchases(uid);
  const coins = Number(dataOf(request).coins);
  if (!(MOCK_COIN_PACKS as readonly number[]).includes(coins)) {
    throw new HttpsError('invalid-argument', `coins must be one of ${MOCK_COIN_PACKS.join(', ')}.`);
  }
  const balance = await db().runTransaction(async (tx) => {
    const wallet = await tx.get(walletRef(uid));
    credit(tx, uid, coins, 'mock_purchase', newRefId());
    return coinsOf(wallet) + coins;
  });
  return { coins: balance };
});

/**
 * mockPurchaseUnreelPlus {} → { unreelPlusUntil (ms since epoch), coins }.
 * +1,000 coins and unreelPlusUntil = now + 7 days.
 */
export const mockPurchaseUnreelPlus = onCall(opts, async (request) => {
  const uid = requireUid(request);
  await requireMockPurchases(uid);
  const untilMs = Date.now() + UNREEL_PLUS_DAYS * 24 * 60 * 60 * 1000;
  const balance = await db().runTransaction(async (tx) => {
    const wallet = await tx.get(walletRef(uid));
    credit(tx, uid, UNREEL_PLUS_COINS, 'unreel_plus', newRefId(), {
      unreelPlusUntil: Timestamp.fromMillis(untilMs),
    });
    return coinsOf(wallet) + UNREEL_PLUS_COINS;
  });
  return { unreelPlusUntil: untilMs, coins: balance };
});

/** mockCancelUnreelPlus {} → {}. Ends Unreel+ now; coins stay. */
export const mockCancelUnreelPlus = onCall(opts, async (request) => {
  const uid = requireUid(request);
  await requireMockPurchases(uid);
  await walletRef(uid).set({ unreelPlusUntil: null, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  return {};
});
