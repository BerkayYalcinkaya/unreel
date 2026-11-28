import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend.dart';
import '../../../core/models/live_stream_model.dart';

/// Endless lives. `lives/{id}` + `clips` + `comments` are written by Cloud
/// Functions (the server generates a 5 s clip per slot with fal, just in
/// time); the app only writes free chat comments and its own viewer doc.
/// See docs/backend-contract.md.
class LiveRepository {
  CollectionReference<Map<String, dynamic>> get _lives =>
      Backend.db.collection('lives');

  /// Last known state per live, so pages can render synchronously.
  static final Map<String, LiveStreamModel> _cache = {};

  // ── Reads ───────────────────────────────────────────────────────────────
  /// Running lives, newest first. Re-emits every second so lives that run
  /// out drop off.
  Stream<List<LiveStreamModel>> streamActiveLives() {
    return Stream<List<LiveStreamModel>>.multi((controller) {
      var latest = <LiveStreamModel>[];
      List<LiveStreamModel> active() {
        final now = DateTime.now();
        return latest.where((l) => l.isLiveAt(now)).toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      }

      final sub = _lives
          .where('endsAt', isGreaterThan: Timestamp.now())
          .orderBy('endsAt')
          .limit(30)
          .snapshots()
          .listen((snap) {
            latest =
                snap.docs.map((d) {
                  final cached = _cache[d.id];
                  final base = LiveStreamModel.fromMap(
                    d.id,
                    Backend.plain(d.data()),
                  );
                  // Keep clips/comments a page may already have loaded.
                  final model =
                      cached == null
                          ? base
                          : base.copyWith(
                            clips: cached.clips,
                            comments: cached.comments,
                          );
                  _cache.putIfAbsent(d.id, () => model);
                  return model;
                }).toList();
            controller.add(active());
          }, onError: (_) => controller.add(const []));
      final ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => controller.add(active()),
      );
      controller.onCancel = () {
        ticker.cancel();
        sub.cancel();
      };
    });
  }

  /// Live doc + clips + the latest comments, merged into one model.
  Stream<LiveStreamModel?> streamLive(String liveId) {
    return Stream<LiveStreamModel?>.multi((controller) {
      LiveStreamModel? base = _cache[liveId];
      var clips = base?.clips ?? const <LiveClip>[];
      var comments = base?.comments ?? const <LiveComment>[];
      var gotDoc = false;

      void emit() {
        final b = base;
        if (b == null) {
          if (gotDoc) controller.add(null);
          return;
        }
        final model = b.copyWith(clips: clips, comments: comments);
        _cache[liveId] = model;
        controller.add(model);
      }

      final ref = _lives.doc(liveId);
      final subs = <StreamSubscription<dynamic>>[
        ref.snapshots().listen((d) {
          gotDoc = true;
          final data = d.data();
          base =
              data == null
                  ? null
                  : LiveStreamModel.fromMap(d.id, Backend.plain(data));
          emit();
        }, onError: (_) {}),
        ref.collection('clips').orderBy('slot').snapshots().listen((s) {
          clips =
              s.docs
                  .map((d) => LiveClip.fromMap(Backend.plain(d.data())))
                  .toList();
          emit();
        }, onError: (_) {}),
        ref
            .collection('comments')
            .orderBy('createdAt', descending: true)
            .limit(40)
            .snapshots()
            .listen((s) {
              comments =
                  s.docs.reversed
                      .map(
                        (d) => LiveComment.fromMap({
                          ...Backend.plain(d.data()),
                          'id': d.id,
                        }),
                      )
                      .toList();
              emit();
            }, onError: (_) {}),
      ];
      controller.onCancel = () {
        for (final s in subs) {
          s.cancel();
        }
      };
    });
  }

  /// Last known state (from the feed or an open live page), or null.
  LiveStreamModel? getLive(String liveId) => _cache[liveId];

  Future<LiveStreamModel?> fetchLive(String liveId) async {
    final d = await _lives.doc(liveId).get();
    final data = d.data();
    if (data == null) return null;
    final model = LiveStreamModel.fromMap(d.id, Backend.plain(data));
    _cache[liveId] = _cache[liveId]?.copyWith() ?? model;
    return model;
  }

  /// The signed-in user's running live, if known.
  LiveStreamModel? myActiveLive() {
    final uid = Backend.uid;
    if (uid == null) return null;
    final now = DateTime.now();
    for (final l in _cache.values) {
      if (l.hostUid == uid && l.isLiveAt(now)) return l;
    }
    return null;
  }

  // ── Writes ──────────────────────────────────────────────────────────────
  /// Starts a live; the server charges whole clips only.
  Future<String> startLive({
    required String modelId,
    required int coins,
    required String prompt,
  }) async {
    final data = await Backend.call('startLive', {
      'modelId': modelId,
      'coins': coins,
      'prompt': prompt.trim(),
    });
    final liveId = data['liveId'] as String?;
    if (liveId == null) {
      throw const BackendException('internal', 'Could not go live. Try again.');
    }
    await fetchLive(liveId);
    return liveId;
  }

  /// Paid prompt: becomes the next scene and adds one clip of time.
  Future<void> addPrompt(String liveId, String text) async {
    await Backend.call('sendLivePrompt', {
      'liveId': liveId,
      'text': text.trim(),
    });
  }

  /// Free chat message.
  Future<void> addChat(String liveId, String text) async {
    final uid = Backend.uid;
    final body = text.trim();
    if (uid == null || body.isEmpty) return;
    await _lives.doc(liveId).collection('comments').add({
      'uid': uid,
      'text': body.length > 200 ? body.substring(0, 200) : body,
      'kind': 'chat',
      'coins': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Host ends the live early; unplayed, ungenerated slots are refunded.
  Future<void> endLive(String liveId) async {
    await Backend.call('endLive', {'liveId': liveId});
  }

  /// Viewer presence (drives `viewerCount` via a trigger).
  Future<void> joinLive(String liveId) async {
    final uid = Backend.uid;
    if (uid == null) return;
    try {
      await _lives.doc(liveId).collection('viewers').doc(uid).set({
        'joinedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> leaveLive(String liveId) async {
    final uid = Backend.uid;
    if (uid == null) return;
    try {
      await _lives.doc(liveId).collection('viewers').doc(uid).delete();
    } catch (_) {}
  }
}
