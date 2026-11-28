import { HttpsError, onCall } from 'firebase-functions/https';
import { db, FieldValue, Timestamp } from '../admin';
import { ALLOW_MOCK_PURCHASES, isEmulator, MOCK_COIN_PACKS, REGION, UNREEL_PLUS_COINS, UNREEL_PLUS_DAYS } from '../config';
import { dataOf, requireUid } from '../util';
import { coinsOf, credit, walletRef } from '../wallet';

const opts = { region: REGION, memory: '256MiB' as const, timeoutSeconds: 30 };

/**
 * Mock purchases mint free coins that buy real fal generations, so outside
 * the emulator they only work for accounts listed in `testers/{uid}`. That
 * collection is written only from the Admin SDK or the console (rules deny
 * every client read and write).
 */
async function requireMockPurchases(uid: string): Promise<void> {
  if (!ALLOW_MOCK_PURCHASES.value()) {
    throw new HttpsError('failed-precondition', 'Mock purchases are disabled.', { reason: 'mock-disabled' });
  }
  if (isEmulator()) return;
  const tester = await db().collection('testers').doc(uid).get();
  if (!tester.exists) {
    throw new HttpsError('permission-denied', 'Test purchases are only for test accounts.', { reason: 'not-a-tester' });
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
