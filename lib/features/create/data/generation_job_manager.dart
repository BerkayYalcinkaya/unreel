import 'dart:async';
import 'package:flutter/foundation.dart';

import '../../../core/backend/app_auth.dart';
import '../../../core/models/post_model.dart';
import '../../feed/data/post_repository.dart';

enum GenerationJobStatus {
  idle,
  submitting,
  inProgress,
}

class GenerationJobState {
  final GenerationJobStatus status;
  final String? postId;

  const GenerationJobState({
    required this.status,
    this.postId,
  });

  const GenerationJobState.idle()
      : status = GenerationJobStatus.idle,
        postId = null;

  bool get isGenerating => status == GenerationJobStatus.inProgress;
  bool get isSubmitting => status == GenerationJobStatus.submitting;
  bool get isBusy =>
      status == GenerationJobStatus.submitting ||
      status == GenerationJobStatus.inProgress;
}

class GenerationResultEvent {
  final String postId;
  final bool isSuccess;
  final String? errorMessage;

  const GenerationResultEvent({
    required this.postId,
    required this.isSuccess,
    this.errorMessage,
  });
}

enum SubmitAndTrackResult {
  /// Another job is already active; state unchanged.
  rejectedBusy,
  /// Cloud call or tracking failed; a failure event was emitted on [events].
  failed,
  /// Job is now tracked ([GenerationJobStatus.inProgress]).
  submitted,
}

class GenerationJobManager {
  GenerationJobManager._internal();
  static final GenerationJobManager _instance = GenerationJobManager._internal();
  factory GenerationJobManager() => _instance;

  final AppAuth _auth = AppAuth.instance;
  final PostRepository _posts = PostRepository();

  final ValueNotifier<GenerationJobState> state =
      ValueNotifier<GenerationJobState>(const GenerationJobState.idle());
  final StreamController<GenerationResultEvent> _eventsController =
      StreamController<GenerationResultEvent>.broadcast();

  Stream<GenerationResultEvent> get events => _eventsController.stream;

  StreamSubscription<PostModel>? _jobSubscription;

  bool get isGenerating => state.value.isGenerating;
  bool get isSubmitting => state.value.isSubmitting;
  bool get isBusy => state.value.isBusy;
  String? get activePostId => state.value.postId;

  /// Submits a generation job and tracks it.
  /// [cloudFunctionCall] should call the Cloud Function and return the postId.
  /// The modal/page can close immediately after calling this.
  Future<SubmitAndTrackResult> submitAndTrack(
    Future<String> Function() cloudFunctionCall,
  ) async {
    if (isBusy) return SubmitAndTrackResult.rejectedBusy;

    state.value = const GenerationJobState(
      status: GenerationJobStatus.submitting,
    );

    try {
      final postId = await cloudFunctionCall();
      await _startInternal(postId);
      return SubmitAndTrackResult.submitted;
    } catch (e) {
      _eventsController.add(
        GenerationResultEvent(
          postId: '',
          isSuccess: false,
          errorMessage: e.toString(),
        ),
      );
      state.value = const GenerationJobState.idle();
      return SubmitAndTrackResult.failed;
    }
  }

  Future<bool> startTracking(String postId) async {
    if (isBusy) return false;
    await _startInternal(postId);
    return true;
  }

  /// On app restart, re-attach Firestore listeners for any in-progress jobs.
  /// Server handles polling/completion — we just need to listen for status changes.
  Future<void> restoreActiveJobIfAny() async {
    if (isBusy) return;
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final drafts = await _posts.streamUserDraftPosts(user.uid).first;
      final generating =
          drafts.where((p) => p.status == PostStatus.generating).toList();
      if (generating.isEmpty) return;
      await _startInternal(generating.first.postId);
    } catch (_) {}
  }

  Future<void> cancelActiveJob() async {
    final postId = activePostId;
    if (postId == null) return;

    // Post status belongs to the server (the safety net times out stuck
    // jobs and refunds); locally we only stop tracking.
    await _clearActiveJob();
  }

  Future<void> _startInternal(String postId) async {
    await _jobSubscription?.cancel();
    state.value = GenerationJobState(
      status: GenerationJobStatus.inProgress,
      postId: postId,
    );

    _jobSubscription = _posts.streamPost(postId).listen((post) {
      if (post.isReadyForPlayback) {
        // The server writes the generationComplete notification.
        _eventsController.add(
          GenerationResultEvent(postId: postId, isSuccess: true),
        );
        _clearActiveJob();
      } else if (post.status == PostStatus.error) {
        _eventsController.add(
          GenerationResultEvent(
            postId: postId,
            isSuccess: false,
            errorMessage: post.errorMessage,
          ),
        );
        _clearActiveJob();
      }
    });
  }

  Future<void> _clearActiveJob() async {
    await _jobSubscription?.cancel();
    _jobSubscription = null;
    state.value = const GenerationJobState.idle();
  }

  Future<void> dispose() async {
    await _jobSubscription?.cancel();
    await _eventsController.close();
    state.dispose();
  }
}
