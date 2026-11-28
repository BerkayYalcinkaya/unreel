import { HttpsError, type CallableRequest } from 'firebase-functions/https';

export function requireUid(request: CallableRequest<unknown>): string {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in first.');
  return uid;
}

export function dataOf(request: CallableRequest<unknown>): Record<string, unknown> {
  const d = request.data;
  return d && typeof d === 'object' && !Array.isArray(d) ? (d as Record<string, unknown>) : {};
}

/** Trimmed string within [min, max] chars, else invalid-argument. */
export function text(value: unknown, field: string, min: number, max: number): string {
  if (typeof value !== 'string') throw new HttpsError('invalid-argument', `${field} is required.`);
  const t = value.trim();
  if (t.length < min) throw new HttpsError('invalid-argument', `${field} is required.`);
  if (t.length > max) throw new HttpsError('invalid-argument', `${field} is too long (max ${max}).`);
  return t;
}

/** A Firestore document id coming from the client. */
export function docId(value: unknown, field: string): string {
  if (typeof value !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(value)) {
    throw new HttpsError('invalid-argument', `${field} is invalid.`);
  }
  return value;
}

export function hashtagsOf(s: string): string[] {
  const out: string[] = [];
  for (const m of s.toLowerCase().matchAll(/#(\w+)/g)) if (!out.includes(m[1])) out.push(m[1]);
  return out.slice(0, 30);
}

export function errorMessage(err: unknown): string {
  const m = err instanceof Error ? err.message : String(err);
  return m.slice(0, 500);
}

/** Runs async work over items with bounded concurrency. */
export async function forEachLimit<T>(items: T[], limit: number, fn: (item: T) => Promise<void>): Promise<void> {
  let i = 0;
  const workers = Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (i < items.length) {
      const item = items[i++];
      await fn(item);
    }
  });
  await Promise.all(workers);
}
