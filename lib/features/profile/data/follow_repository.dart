import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend.dart';
import '../../../core/models/user_model.dart';

/// `users/{uid}/following/{target}` is written by the client; the server
/// mirrors `followers`, updates counters and sends the follow notification.
class FollowRepository {
  FirebaseFirestore get _db => Backend.db;

  DocumentReference<Map<String, dynamic>> _followingDoc(
    String uid,
    String target,
  ) =>
      _db.collection('users').doc(uid).collection('following').doc(target);

  Stream<bool> streamIsFollowing(String targetUid) {
    final me = Backend.uid;
    if (me == null || me == targetUid) return Stream.value(false);
    return _followingDoc(me, targetUid).snapshots().map((d) => d.exists);
  }

  Future<bool> isFollowing(String targetUid) async {
    final me = Backend.uid;
    if (me == null) return false;
    return (await _followingDoc(me, targetUid).get()).exists;
  }

  Future<void> follow(String targetUid) async {
    final me = Backend.uid;
    if (me == null || me == targetUid) return;
    await _followingDoc(me, targetUid).set({
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unfollow(String targetUid) async {
    final me = Backend.uid;
    if (me == null) return;
    await _followingDoc(me, targetUid).delete();
  }

  Future<List<UserModel>> fetchFollowers(String uid) =>
      _usersFrom(_db.collection('users').doc(uid).collection('followers'));

  Future<List<UserModel>> fetchFollowing(String uid) =>
      _usersFrom(_db.collection('users').doc(uid).collection('following'));

  Future<List<UserModel>> _usersFrom(
    CollectionReference<Map<String, dynamic>> ref,
  ) async {
    final snap = await ref.orderBy('createdAt', descending: true).limit(100).get();
    final ids = snap.docs.map((d) => d.id).toList();
    final users = <UserModel>[];
    // Firestore `whereIn` takes at most 30 ids per query.
    for (var i = 0; i < ids.length; i += 30) {
      final chunk = ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30);
      final res = await _db
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final d in res.docs) {
        users.add(UserModel.fromMap(d.id, Backend.plain(d.data())));
      }
    }
    return users;
  }
}
