import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend.dart';

class ReportRepository {
  Future<void> submitReport({
    required String reporterId,
    required String targetPostId,
    required String targetUserId,
    required String reason,
  }) async {
    try {
      await Backend.db.collection('reports').add({
        'reporterId': reporterId,
        'targetPostId': targetPostId,
        'targetUserId': targetUserId,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
    } catch (_) {
      throw 'Could not send the report. Try again.';
    }
  }
}
