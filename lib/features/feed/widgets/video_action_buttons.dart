import 'package:unreel/core/backend/app_auth.dart';
import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/models/post_model.dart';
import '../../../core/widgets/kit.dart';
import '../data/post_repository.dart';
import 'feed_overlay.dart';

/// Compact counts on video (1,240 / 12K / 1.2M).
String formatVideoCount(int count) => UnreelFormat.compact(count);

/// Comment count on the rail, kept live from the post stream.
class RailCommentButton extends StatefulWidget {
  const RailCommentButton({
    super.key,
    required this.post,
    required this.postRepository,
    required this.onOpen,
  });

  final PostModel post;
  final PostRepository postRepository;
  final void Function(PostModel current) onOpen;

  @override
  State<RailCommentButton> createState() => _RailCommentButtonState();
}

class _RailCommentButtonState extends State<RailCommentButton> {
  late Stream<PostModel> _stream;

  @override
  void initState() {
    super.initState();
    _stream = widget.postRepository.streamPost(widget.post.postId);
  }

  @override
  void didUpdateWidget(covariant RailCommentButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.postId != widget.post.postId) {
      _stream = widget.postRepository.streamPost(widget.post.postId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PostModel>(
      stream: _stream,
      initialData: widget.post,
      builder: (context, snapshot) {
        final current = snapshot.data ?? widget.post;
        return RailAction(
          icon: PhosphorIconsFill.chatCircle,
          label: formatVideoCount(current.commentsCount),
          semanticLabel: 'Comments',
          onTap: () => widget.onOpen(current),
        );
      },
    );
  }
}

/// Like on the rail: Fill heart (apricot when liked) over a bold count.
/// Optimistic, with queued toggles so fast taps stay consistent.
class VideoLikeButton extends StatefulWidget {
  final PostModel post;
  final PostRepository postRepository;

  const VideoLikeButton({
    super.key,
    required this.post,
    required this.postRepository,
  });

  @override
  State<VideoLikeButton> createState() => _VideoLikeButtonState();
}

class _VideoLikeButtonState extends State<VideoLikeButton> {
  bool? _optIsLiked;
  int? _optLikesCount;
  int _pendingToggles = 0;
  Future<void> _requestTail = Future<void>.value();

  Stream<int>? _likesStream;
  Stream<bool>? _likedStream;
  String? _streamUid;

  @override
  void initState() {
    super.initState();
    _bindStreams();
  }

  void _bindStreams() {
    final uid = AppAuth.instance.currentUser?.uid;
    _streamUid = uid;
    if (uid == null) {
      _likesStream = null;
      _likedStream = null;
      return;
    }
    _likesStream = widget.postRepository.streamPostLikes(widget.post.postId);
    _likedStream = widget.postRepository.streamUserLikedPost(
      widget.post.postId,
      uid,
    );
  }

  @override
  void didUpdateWidget(VideoLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.postId != widget.post.postId) {
      _optIsLiked = null;
      _optLikesCount = null;
      _pendingToggles = 0;
      _requestTail = Future<void>.value();
      _bindStreams();
    } else if (_streamUid != AppAuth.instance.currentUser?.uid) {
      _bindStreams();
    }
  }

  void _handleTap(
    BuildContext context,
    String uid,
    bool streamLiked,
    int streamCount,
  ) {
    final liked = _optIsLiked ?? streamLiked;
    final count = _optLikesCount ?? streamCount;
    final newLiked = !liked;
    final newCount = newLiked ? count + 1 : (count > 0 ? count - 1 : 0);

    setState(() {
      _optIsLiked = newLiked;
      _optLikesCount = newCount;
      _pendingToggles++;
    });

    _requestTail = _requestTail.then((_) async {
      try {
        await widget.postRepository.toggleLikePostQueued(
          widget.post.postId,
          uid,
        );
      } catch (e) {
        if (!mounted) return;
        _requestTail = Future<void>.value();
        setState(() {
          _optIsLiked = null;
          _optLikesCount = null;
          _pendingToggles = 0;
        });
        if (context.mounted) {
          showToast(
            context,
            "Couldn't save that like.",
            detail: 'Try again in a moment.',
            tone: ToastTone.error,
          );
        }
        return;
      }
      if (!mounted) return;
      setState(() {
        if (_pendingToggles > 0) _pendingToggles--;
        if (_pendingToggles <= 0) {
          _pendingToggles = 0;
          _optIsLiked = null;
          _optLikesCount = null;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = _streamUid;
    final likes = _likesStream;
    final liked = _likedStream;
    if (uid == null || likes == null || liked == null) {
      return _LikeContent(
        isLiked: false,
        likesCount: widget.post.likesCount,
        onTap: null,
      );
    }
    return StreamBuilder<int>(
      stream: likes,
      initialData: widget.post.likesCount,
      builder: (context, likesSnapshot) {
        return StreamBuilder<bool>(
          stream: liked,
          initialData: false,
          builder: (context, likedSnapshot) {
            final streamLiked = likedSnapshot.data ?? false;
            final streamCount = likesSnapshot.data ?? widget.post.likesCount;
            return _LikeContent(
              isLiked: _optIsLiked ?? streamLiked,
              likesCount: _optLikesCount ?? streamCount,
              onTap: () => _handleTap(context, uid, streamLiked, streamCount),
            );
          },
        );
      },
    );
  }
}

class _LikeContent extends StatelessWidget {
  final bool isLiked;
  final int likesCount;
  final VoidCallback? onTap;

  const _LikeContent({
    required this.isLiked,
    required this.likesCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return RailAction(
      icon: PhosphorIconsFill.heart,
      color: isLiked ? AppColors.apricot : AppColors.onVideo,
      label: formatVideoCount(likesCount),
      semanticLabel: isLiked ? 'Unlike' : 'Like',
      onTap: onTap,
    );
  }
}
