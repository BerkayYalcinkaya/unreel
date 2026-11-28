import type { DocumentReference, DocumentSnapshot, Transaction, WriteBatch } from 'firebase-admin/firestore';
import { db, FieldValue } from './admin';

export type NotificationType = 'like' | 'comment' | 'follow' | 'generationComplete' | 'liveStarted';

export interface NotificationFields {
  actorUid?: string | null;
  actorUsername?: string | null;
  actorPhotoURL?: string | null;
  postId?: string | null;
  postThumbnailUrl?: string | null;
  commentText?: string | null;
  liveId?: string | null;
}

export const notificationRef = (uid: string, id: string): DocumentReference =>
  db().collection('users').doc(uid).collection('notifications').doc(id);

/** Every notification has the same shape; unused fields are null. */
export function notificationData(type: NotificationType, f: NotificationFields): Record<string, unknown> {
  return {
    type,
    actorUid: f.actorUid ?? null,
    actorUsername: f.actorUsername ?? null,
    actorPhotoURL: f.actorPhotoURL ?? null,
    postId: f.postId ?? null,
    postThumbnailUrl: f.postThumbnailUrl ?? null,
    commentText: f.commentText ?? null,
    liveId: f.liveId ?? null,
    createdAt: FieldValue.serverTimestamp(),
    readAt: null,
  };
}

/** Actor fields from a users/{uid} snapshot. */
export function actorFields(uid: string, user: DocumentSnapshot | undefined): NotificationFields {
  return {
    actorUid: uid,
    actorUsername: (user?.get('username') as string | undefined) ?? null,
    actorPhotoURL: (user?.get('photoURL') as string | undefined) ?? null,
  };
}

/** Writes (or refreshes, for a deterministic id) a notification. */
export function writeNotification(
  w: Transaction | WriteBatch,
  toUid: string,
  id: string,
  type: NotificationType,
  f: NotificationFields,
): void {
  (w as WriteBatch).set(notificationRef(toUid, id), notificationData(type, f));
}
