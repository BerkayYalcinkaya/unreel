import type { Transaction } from 'firebase-admin/firestore';
import { db, FieldValue, Timestamp } from '../admin';

const MARKER_TTL_MS = 7 * 24 * 60 * 60 * 1000;

/**
 * Firestore triggers are at-least-once. Runs `fn` in a transaction together
 * with a `functionEvents/{eventId}` marker so a redelivered event is a no-op.
 * `fn` must do all its reads before its writes. Markers expire via the TTL
 * policy on `expireAt` (firestore.indexes.json).
 */
export async function runOnce(eventId: string, fn: (tx: Transaction) => Promise<void>): Promise<void> {
  const marker = db().collection('functionEvents').doc(eventId);
  await db().runTransaction(async (tx) => {
    const seen = await tx.get(marker);
    if (seen.exists) return;
    await fn(tx);
    tx.set(marker, {
      createdAt: FieldValue.serverTimestamp(),
      expireAt: Timestamp.fromMillis(Date.now() + MARKER_TTL_MS),
    });
  });
}
