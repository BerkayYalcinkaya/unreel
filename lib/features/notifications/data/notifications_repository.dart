import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend.dart';
import '../../../core/models/notification_model.dart';

/// `users/{uid}/notifications` — written by Cloud Functions, the owner only
/// marks them read.
class NotificationsRepository {
  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = Backend.uid;
    if (uid == null) return null;
    return Backend.db.collection('users').doc(uid).collection('notifications');
  }

  static NotificationModel _fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> d,
  ) {
    final data = Backend.plain(d.data());
    // The model keeps a live's id in `postId` for liveStarted rows.
    if (data['type'] == 'liveStarted' && data['liveId'] != null) {
      data['postId'] = data['liveId'];
    }
    return NotificationModel.fromMap(d.id, data);
  }

  Stream<List<NotificationModel>> streamNotifications() {
    final col = _col;
    if (col == null) return Stream.value(const []);
    return col
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map(_fromDoc).toList());
  }

  Stream<int> streamUnreadCount() {
    final col = _col;
    if (col == null) return Stream.value(0);
    return col
        .where('readAt', isNull: true)
        .limit(99)
        .snapshots()
        .map((s) => s.size)
        .distinct();
  }

  Future<void> markAsRead(NotificationModel notification) async {
    final col = _col;
    if (col == null || !notification.isUnread) return;
    await col.doc(notification.id).update({
      'readAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markAllAsRead(List<NotificationModel> notifications) async {
    final col = _col;
    if (col == null) return;
    final unread = notifications.where((n) => n.isUnread).toList();
    for (var i = 0; i < unread.length; i += 400) {
      final batch = Backend.db.batch();
      for (final n in unread.skip(i).take(400)) {
        batch.update(col.doc(n.id), {'readAt': FieldValue.serverTimestamp()});
      }
      await batch.commit();
    }
  }
}
