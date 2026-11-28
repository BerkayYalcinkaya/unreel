import { getApps, initializeApp } from 'firebase-admin/app';
import { FieldValue, Firestore, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { randomUUID } from 'crypto';

if (!getApps().length) initializeApp();

export { FieldValue, Timestamp };

export const db = (): Firestore => getFirestore();
export const bucket = () => getStorage().bucket();

/** Public download URL for a Storage object that has a download token. */
export function downloadUrl(bucketName: string, path: string, token: string): string {
  const emulator = process.env.FIREBASE_STORAGE_EMULATOR_HOST;
  const base = emulator
    ? `http://${emulator.replace(/^https?:\/\//, '')}`
    : 'https://firebasestorage.googleapis.com';
  return `${base}/v0/b/${bucketName}/o/${encodeURIComponent(path)}?alt=media&token=${token}`;
}

/**
 * Saves a file with a `firebaseStorageDownloadTokens` token (contract: Storage)
 * and returns its token download URL.
 */
export async function saveWithToken(
  path: string,
  data: Buffer,
  contentType: string,
  meta: Record<string, string> = {},
): Promise<string> {
  const b = bucket();
  const token = randomUUID();
  await b.file(path).save(data, {
    resumable: false,
    metadata: {
      contentType,
      cacheControl: 'public,max-age=31536000',
      metadata: { ...meta, firebaseStorageDownloadTokens: token },
    },
  });
  return downloadUrl(b.name, path, token);
}

export const now = (): Timestamp => Timestamp.now();
export const tsFromMs = (ms: number): Timestamp => Timestamp.fromMillis(ms);
