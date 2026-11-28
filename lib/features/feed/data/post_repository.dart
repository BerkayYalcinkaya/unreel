import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend.dart';
import '../../../core/models/comment_model.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/user_model.dart';

/// `posts/{postId}` (+ `likes`, `comments`). Posts are created by the
/// generation callables; the owner may only edit caption/visibility/publish
/// state. Counters and notifications are kept by Cloud Functions triggers.
class PostRepository {
  FirebaseFirestore get _db => Backend.db;
  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  /// Serializes like toggles per post so rapid taps stay consistent.
  final Map<String, Future<void>> _likeToggleTailByPostId = {};

  Future<void> toggleLikePostQueued(String postId, String uid) {
    final prior = _likeToggleTailByPostId[postId] ?? Future<void>.value();
    final next = prior
        .catchError((_) {})
        .then((_) => toggleLikePost(postId, uid));
    _likeToggleTailByPostId[postId] = next;
    return next;
  }

  static PostModel? _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    try {
      return PostModel.fromMap(doc.id, Backend.plain(data));
    } catch (_) {
      return null;
    }
  }

  static List<PostModel> _list(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map(_fromDoc).whereType<PostModel>().toList();

  Query<Map<String, dynamic>> get _feedQuery => _posts
      .where('isPublished', isEqualTo: true)
      .where('status', isEqualTo: PostStatus.ready.storageValue)
      .orderBy('createdAt', descending: true);

  // ── Queries ─────────────────────────────────────────────────────────────
  Stream<List<PostModel>> streamReadyPosts() =>
      _feedQuery.limit(100).snapshots().map(_list);

  Stream<List<PostModel>> streamAllPosts() => streamReadyPosts();

  /// Own profile: every post. Someone else's: published ones only (rules).
  Stream<List<PostModel>> streamUserPosts(String uid) {
    if (uid == Backend.uid) {
      return _posts
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(_list);
    }
    return streamUserPublicReadyPosts(uid);
  }

  Stream<List<PostModel>> streamUserPublicReadyPosts(String uid) => _posts
      .where('uid', isEqualTo: uid)
      .where('isPublished', isEqualTo: true)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => _list(s).where((p) => p.status == PostStatus.ready).toList());

  Stream<List<PostModel>> streamUserDraftPosts(String uid) => _posts
      .where('uid', isEqualTo: uid)
      .where('isPublished', isEqualTo: false)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(_list);

  Future<List<PostModel>> getInitialFeed({int limit = 6}) async {
    try {
      return _list(await _feedQuery.limit(limit).get());
    } catch (_) {
      return [];
    }
  }

  Future<List<PostModel>> getUserPostsOnce(String uid, {int limit = 6}) async {
    try {
      final snap =
          await _posts
              .where('uid', isEqualTo: uid)
              .where('isPublished', isEqualTo: true)
              .orderBy('createdAt', descending: true)
              .limit(limit)
              .get();
      return _list(snap).where((p) => p.status == PostStatus.ready).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<PostModel>> getReadyPublishedPosts({int limit = 20}) async {
    try {
      return _list(await _feedQuery.limit(limit).get());
    } catch (_) {
      return [];
    }
  }

  Future<PostModel?> getPost(String postId) async {
    try {
      return _fromDoc(await _posts.doc(postId).get());
    } catch (_) {
      return null;
    }
  }

  Future<PostModel?> getFirstReadyVideo() async {
    final list = await getInitialFeed(limit: 1);
    return list.isEmpty ? null : list.first;
  }

  Stream<PostModel> streamPost(String postId) => _posts
      .doc(postId)
      .snapshots()
      .map(_fromDoc)
      .where((p) => p != null)
      .map((p) => p!);

  // ── Owner edits ─────────────────────────────────────────────────────────
  Future<void> updatePostDescription(String postId, String description) {
    final text = description.trim();
    return _posts.doc(postId).update({
      'description': text,
      'hashtags': PostModel.extractHashtags(text),
    });
  }

  /// Release a reel (publish), optionally with caption and visibility.
  Future<void> publishPostWith(
    String postId, {
    String? description,
    String? visibility,
  }) async {
    try {
      await _posts.doc(postId).update({
        'isPublished': true,
        'publishedAt': FieldValue.serverTimestamp(),
        if (description != null) 'description': description.trim(),
        if (description != null)
          'hashtags': PostModel.extractHashtags(description),
        if (visibility != null) 'visibility': visibility,
      });
    } on FirebaseException {
      throw 'Could not release this reel. Try again.';
    }
  }

  Future<void> unpublishPost(String postId) =>
      _posts.doc(postId).update({'isPublished': false});

  Future<void> publishPost(String postId) => publishPostWith(postId);

  Future<void> deletePost(String postId) => _posts.doc(postId).delete();

  /// Handled server-side by `deleteMyAccount`. Kept for API parity.
  Future<void> deleteAllPostsByUser(String uid) async {}

  // ── Likes ───────────────────────────────────────────────────────────────
  DocumentReference<Map<String, dynamic>> _likeDoc(String postId, String uid) =>
      _posts.doc(postId).collection('likes').doc(uid);

  Stream<bool> streamUserLikedPost(String postId, String uid) =>
      _likeDoc(postId, uid).snapshots().map((d) => d.exists);

  Future<void> toggleLikePost(String postId, String uid) async {
    final ref = _likeDoc(postId, uid);
    final snap = await ref.get();
    if (snap.exists) {
      await ref.delete();
    } else {
      await ref.set({'createdAt': FieldValue.serverTimestamp()});
    }
  }

  Stream<int> streamPostLikes(String postId) => _posts
      .doc(postId)
      .snapshots()
      .map((d) => (d.data()?['likesCount'] as num?)?.toInt() ?? 0);

  // ── Comments ────────────────────────────────────────────────────────────
  Future<void> addComment(String postId, String uid, String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    await _posts.doc(postId).collection('comments').add({
      'uid': uid,
      'postId': postId,
      'text': body.length > 500 ? body.substring(0, 500) : body,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<CommentModel>> streamComments(String postId) => _posts
      .doc(postId)
      .collection('comments')
      .orderBy('createdAt')
      .snapshots()
      .map(
        (snap) =>
            snap.docs
                .map(
                  (d) => CommentModel.fromMap(d.id, {
                    ...Backend.plain(d.data()),
                    'postId': postId,
                  }),
                )
                .toList(),
      );

  Future<void> deleteComment(String postId, String commentId, String uid) =>
      _posts.doc(postId).collection('comments').doc(commentId).delete();

  Future<UserModel?> getUserDocument(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return null;
      return UserModel.fromMap(doc.id, Backend.plain(data));
    } catch (_) {
      return null;
    }
  }

  /// Caption search over the latest released reels.
  Future<List<PostModel>> searchPosts(String query, {int limit = 100}) async {
    final q = query.toLowerCase();
    final posts = await getReadyPublishedPosts(limit: limit);
    return posts
        .where((p) => p.description?.toLowerCase().contains(q) ?? false)
        .toList();
  }
}
