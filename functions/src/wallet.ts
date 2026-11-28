import { HttpsError } from 'firebase-functions/https';
import type { DocumentReference, DocumentSnapshot, Transaction } from 'firebase-admin/firestore';
import { db, FieldValue } from './admin';

/**
 * wallets/{uid} { coins, unreelPlusUntil, updatedAt }
 * wallets/{uid}/ledger/{id} { delta, reason, refId, createdAt }
 * A missing wallet means 0 coins. Only functions write here.
 */

export type LedgerReason =
  | 'reel'
  | 'spell'
  | 'live_start'
  | 'live_prompt'
  | 'refund'
  | 'live_refund'
  | 'live_clip_refund'
  | 'mock_purchase'
  | 'unreel_plus';

export const walletRef = (uid: string): DocumentReference => db().collection('wallets').doc(uid);

export function coinsOf(snap: DocumentSnapshot): number {
  const c = snap.exists ? snap.get('coins') : 0;
  return typeof c === 'number' && Number.isFinite(c) ? Math.max(0, Math.floor(c)) : 0;
}

export function shortOnCoins(price: number, balance: number): HttpsError {
  return new HttpsError('failed-precondition', `Short on coins: ${price - balance} to go.`, {
    reason: 'short-on-coins',
    missing: price - balance,
    price,
    balance,
  });
}

/** Ledger ids are `${reason}_${refId}` so a retried write lands on the same doc. */
function ledgerRef(uid: string, reason: LedgerReason, refId: string): DocumentReference {
  return walletRef(uid).collection('ledger').doc(`${reason}_${refId}`.slice(0, 1400));
}

function writeLedger(tx: Transaction, uid: string, delta: number, reason: LedgerReason, refId: string) {
  tx.set(ledgerRef(uid, reason, refId), {
    delta,
    reason,
    refId,
    createdAt: FieldValue.serverTimestamp(),
  });
}

/**
 * Debit inside a transaction. `wallet` must have been read in the same
 * transaction (all reads happen before writes). Throws "Short on coins".
 * Returns the balance after the debit.
 */
export function debit(
  tx: Transaction,
  uid: string,
  wallet: DocumentSnapshot,
  amount: number,
  reason: LedgerReason,
  refId: string,
): number {
  if (!Number.isInteger(amount) || amount <= 0) throw new HttpsError('internal', 'Bad price.');
  const balance = coinsOf(wallet);
  if (balance < amount) throw shortOnCoins(amount, balance);
  tx.set(
    walletRef(uid),
    { coins: balance - amount, updatedAt: FieldValue.serverTimestamp() },
    { merge: true },
  );
  writeLedger(tx, uid, -amount, reason, refId);
  return balance - amount;
}

/**
 * Credit inside a transaction (refunds, purchases). Needs no read, so it can
 * follow any reads. Callers guard idempotency with a state check in the same
 * transaction (e.g. post still `generating`).
 */
export function credit(
  tx: Transaction,
  uid: string,
  amount: number,
  reason: LedgerReason,
  refId: string,
  extraWalletFields: Record<string, unknown> = {},
): void {
  if (!Number.isInteger(amount) || amount <= 0) return;
  // One write per wallet doc per transaction: extra fields ride along.
  tx.set(
    walletRef(uid),
    { ...extraWalletFields, coins: FieldValue.increment(amount), updatedAt: FieldValue.serverTimestamp() },
    { merge: true },
  );
  writeLedger(tx, uid, amount, reason, refId);
}
