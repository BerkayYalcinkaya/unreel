import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/post_model.dart';
import '../data/post_repository.dart';
import '../data/feed_video_orchestrator.dart';
import '../../auth/providers/auth_providers.dart';

final postRepositoryProvider = Provider<PostRepository>(
  (ref) => PostRepository(),
);

final feedPostsProvider = StreamProvider<List<PostModel>>((ref) {
  final blockedUsers =
      ref.watch(currentUserProvider).value?.blockedUsers ?? const [];
  return ref
      .watch(postRepositoryProvider)
      .streamReadyPosts()
      .map(
        (posts) => posts.where((p) => !blockedUsers.contains(p.uid)).toList(),
      );
});

final feedOrchestratorProvider = Provider.autoDispose<FeedVideoOrchestrator>((
  ref,
) {
  final orchestrator = FeedVideoOrchestrator();
  ref.onDispose(() => orchestrator.dispose());
  return orchestrator;
});

final singlePostProvider = FutureProvider.family<PostModel?, String>((
  ref,
  postId,
) {
  return ref.watch(postRepositoryProvider).getPost(postId);
});
