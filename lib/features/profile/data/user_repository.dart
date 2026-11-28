import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend.dart';
import '../../../core/models/user_model.dart';

/// `users/{uid}` profiles + `usernames/{lower}` uniqueness index.
/// See docs/backend-contract.md.
class UserRepository {
  FirebaseFirestore get _db => Backend.db;
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');

  static UserModel? _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return UserModel.fromMap(doc.id, Backend.plain(data));
  }

  Future<void> createUserDocument({
    required String uid,
    required String email,
    String? username,
    String? displayName,
    String? photoURL,
    String? bio,
    bool profileSetupComplete = false,
    String? signUpProvider,
    String? lastSignInProvider,
    List<String>? linkedProviders,
    Map<String, dynamic>? lastDeviceInfo,
  }) async {
    final batch = _db.batch();
    final name = username?.trim();
    batch.set(_users.doc(uid), {
      if (name != null) 'username': name,
      if (name != null) 'usernameLower': name.toLowerCase(),
      'displayName': displayName,
      'photoURL': photoURL,
      'bio': bio,
      'createdAt': FieldValue.serverTimestamp(),
      'lastLoginAt': FieldValue.serverTimestamp(),
      'profileSetupComplete': profileSetupComplete,
      'blockedUsers': <String>[],
      if (signUpProvider != null) 'signUpProvider': signUpProvider,
    });
    if (name != null && name.isNotEmpty) {
      batch.set(_usernames.doc(name.toLowerCase()), {'uid': uid});
    }
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw 'That username is taken.';
      throw 'Could not save your profile. Try again.';
    }
  }

  Future<void> touchLastLoginIfDocExists(String uid) => _touch(uid);

  Future<void> recordSignIn({
    required String uid,
    required String provider,
    required List<String> linkedProviders,
    required Map<String, dynamic> deviceInfo,
    bool isFirstSignIn = false,
  }) =>
      _touch(uid);

  Future<void> markProfileSetupStartedIfAbsent(String uid) async {}

  Future<void> ensureUserSocialFields(String uid) async {}

  Future<void> _touch(String uid) async {
    try {
      await _users.doc(uid).update({'lastLoginAt': FieldValue.serverTimestamp()});
    } catch (_) {
      // Missing doc (profile setup not done yet) is fine.
    }
  }

  Future<UserModel?> getUserDocument(String uid) async {
    try {
      return _fromDoc(await _users.doc(uid).get());
    } catch (_) {
      return null;
    }
  }

  Future<UserModel?> getUserByUsername(String username) async {
    final lower = username.trim().toLowerCase();
    if (lower.isEmpty) return null;
    try {
      final index = await _usernames.doc(lower).get();
      final uid = index.data()?['uid'] as String?;
      if (uid == null) return null;
      return getUserDocument(uid);
    } catch (_) {
      return null;
    }
  }

  /// Username login is not supported (emails are private). Kept for API
  /// parity; always null.
  Future<String?> getEmailByUsername(String username) async => null;

  /// Settings > Notifications: 'always' (default), 'following' or 'never'.
  /// Cloud Functions read it before writing like/comment/follow/live
  /// notifications.
  Future<String> getNotificationsFrom(String uid) async {
    final snap = await _users.doc(uid).get();
    final v = snap.data()?['notificationsFrom'];
    return v is String ? v : 'always';
  }

  Future<void> setNotificationsFrom(String uid, String value) =>
      _users.doc(uid).update({'notificationsFrom': value});

  Future<void> updateUserDocument({
    required String uid,
    String? username,
    String? displayName,
    String? photoURL,
    String? bio,
    bool? profileSetupComplete,
  }) async {
    final batch = _db.batch();
    final update = <String, dynamic>{
      'lastLoginAt': FieldValue.serverTimestamp(),
      if (displayName != null) 'displayName': displayName,
      if (photoURL != null) 'photoURL': photoURL,
      if (bio != null) 'bio': bio,
      if (profileSetupComplete != null)
        'profileSetupComplete': profileSetupComplete,
    };
    final newName = username?.trim();
    if (newName != null && newName.isNotEmpty) {
      final current = (await _users.doc(uid).get()).data();
      final oldLower = (current?['usernameLower'] as String?) ??
          (current?['username'] as String?)?.toLowerCase();
      final newLower = newName.toLowerCase();
      if (oldLower != newLower) {
        batch.set(_usernames.doc(newLower), {'uid': uid});
        if (oldLower != null && oldLower.isNotEmpty) {
          batch.delete(_usernames.doc(oldLower));
        }
      }
      update['username'] = newName;
      update['usernameLower'] = newLower;
    }
    batch.update(_users.doc(uid), update);
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' && newName != null) {
        throw 'That username is taken.';
      }
      throw 'Could not update your profile. Try again.';
    }
  }

  Future<void> updateLastLogin(String uid) => _touch(uid);

  Future<bool> isUsernameAvailable(String username) async {
    final lower = username.trim().toLowerCase();
    if (lower.isEmpty) return false;
    try {
      final index = await _usernames.doc(lower).get();
      if (!index.exists) return true;
      return index.data()?['uid'] == Backend.uid;
    } catch (_) {
      return true; // the write is checked again by the rules
    }
  }

  Future<bool> userDocumentExists(String uid) async {
    try {
      return (await _users.doc(uid).get()).exists;
    } catch (_) {
      return false;
    }
  }

  Stream<UserModel?> streamUser(String uid) =>
      _users.doc(uid).snapshots().map(_fromDoc);

  /// Account data is deleted by the `deleteMyAccount` callable
  /// (see AppUser.delete). Kept for API parity.
  Future<void> deleteUserDocument(String uid) async {}

  Future<void> blockUser(String uid, String targetUid) =>
      _users.doc(uid).update({
        'blockedUsers': FieldValue.arrayUnion([targetUid]),
      });

  Future<void> unblockUser(String uid, String targetUid) =>
      _users.doc(uid).update({
        'blockedUsers': FieldValue.arrayRemove([targetUid]),
      });

  Future<List<UserModel>> searchUsers(String query, {int limit = 20}) =>
      searchUsersByNameOrUsername(query, limit: limit);

  /// Username prefix search.
  Future<List<UserModel>> searchUsersByNameOrUsername(
    String query, {
    int limit = 20,
  }) async {
    final q = query.trim().toLowerCase().replaceAll('@', '');
    if (q.isEmpty) return [];
    try {
      final snap = await _users
          .where('usernameLower', isGreaterThanOrEqualTo: q)
          .where('usernameLower', isLessThan: '$q')
          .limit(limit)
          .get();
      return snap.docs.map(_fromDoc).whereType<UserModel>().toList();
    } catch (_) {
      return [];
    }
  }

  /// Users to suggest on the search page.
  Future<List<UserModel>> discoverUsers({
    int limit = 5,
    String? excludeUid,
  }) async {
    try {
      final snap = await _users
          .where('profileSetupComplete', isEqualTo: true)
          .limit(limit + 1)
          .get();
      return snap.docs
          .map(_fromDoc)
          .whereType<UserModel>()
          .where((u) => u.uid != excludeUid)
          .take(limit)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
