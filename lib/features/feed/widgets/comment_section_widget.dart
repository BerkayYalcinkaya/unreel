import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:unreel/core/backend/app_auth.dart';

import '../../../core/models/comment_model.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../data/post_repository.dart';

/// Opens the comments BottomSheet for [post].
Future<void> showCommentsSheet(BuildContext context, PostModel post) {
  return showUnreelSheet<void>(
    context: context,
    builder: (_) => CommentSectionWidget(post: post),
  );
}

/// Comments as a kit BottomSheet: handle, "Comments" title with the count,
/// rows with avatars, and a surface-3 pill input with an apricot send.
class CommentSectionWidget extends StatefulWidget {
  final PostModel post;

  const CommentSectionWidget({super.key, required this.post});

  @override
  State<CommentSectionWidget> createState() => _CommentSectionWidgetState();
}

class _CommentSectionWidgetState extends State<CommentSectionWidget> {
  final TextEditingController _commentController = TextEditingController();
  final PostRepository _postRepository = PostRepository();
  final AppAuth _auth = AppAuth.instance;
  final Map<String, Future<UserModel?>> _userFutures = {};
  late final Stream<List<CommentModel>> _comments = _postRepository
      .streamComments(widget.post.postId);
  bool _isPosting = false;
  final Set<String> _deletingCommentIds = {};

  @override
  void initState() {
    super.initState();
    _commentController.addListener(_onTextChanged);
  }

  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
    _commentController
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  Future<UserModel?> _user(String uid) =>
      _userFutures.putIfAbsent(uid, () => _postRepository.getUserDocument(uid));

  Future<void> _postComment() async {
    dismissKeyboard(context);
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isPosting = true);
    try {
      await _postRepository.addComment(widget.post.postId, uid, text);
      _commentController.clear();
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "Your comment didn't send.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  Future<void> _deleteComment(CommentModel comment) async {
    setState(() => _deletingCommentIds.add(comment.commentId));
    try {
      await _postRepository.deleteComment(
        widget.post.postId,
        comment.commentId,
        comment.uid,
      );
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "That comment didn't delete.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _deletingCommentIds.remove(comment.commentId));
      }
    }
  }

  String _formatTimestamp(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inDays > 7) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${months[dateTime.month - 1]} ${dateTime.day}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    }
    return 'now';
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final safeBottom = media.viewPadding.bottom;
    final maxHeight = media.size.height - media.viewPadding.top - 24;
    final height = (media.size.height * 0.78).clamp(320.0, maxHeight);

    return DismissKeyboard(
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: SizedBox(
          height: (height - keyboard).clamp(240.0, maxHeight),
          child: StreamBuilder<List<CommentModel>>(
            stream: _comments,
            builder: (context, snapshot) {
              final comments = snapshot.data ?? const <CommentModel>[];
              final count =
                  snapshot.hasData
                      ? comments.length
                      : widget.post.commentsCount;
              return Column(
                children: [
                  const SizedBox(height: 10),
                  const SheetHandle(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.s5, 14, 8, 8),
                    child: Row(
                      children: [
                        const Text('Comments', style: AppText.title),
                        const SizedBox(width: AppSpace.s2),
                        if (count > 0)
                          Text(
                            UnreelFormat.number(count),
                            style: AppText.title.copyWith(
                              color: AppColors.text3,
                            ),
                          ),
                        const Spacer(),
                        UnreelIconButton(
                          icon: PhosphorIconsRegular.x,
                          size: 22,
                          color: AppColors.text3,
                          semanticLabel: 'Close',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: _buildList(snapshot, comments)),
                  _buildInput(safeBottom: keyboard > 0 ? 0 : safeBottom),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    AsyncSnapshot<List<CommentModel>> snapshot,
    List<CommentModel> comments,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(AppSpace.s5, 8, AppSpace.s5, 8),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpace.s5),
        itemBuilder:
            (_, __) => const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 40, height: 40, shape: BoxShape.circle),
                SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 120, height: 14, radius: 7),
                      SizedBox(height: 8),
                      SkeletonBox(height: 14, radius: 7),
                    ],
                  ),
                ),
              ],
            ),
      );
    }
    if (snapshot.hasError) {
      return _centerMessage(
        "Comments didn't load.",
        'Close this and try again.',
      );
    }
    if (comments.isEmpty) {
      return _centerMessage('No comments yet.', 'Say something nice first.');
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpace.s5, 8, AppSpace.s5, 8),
      itemCount: comments.length,
      itemBuilder: (context, index) {
        final comment = comments[index];
        return FutureBuilder<UserModel?>(
          key: ValueKey(comment.commentId),
          future: _user(comment.uid),
          builder: (context, userSnapshot) {
            final user = userSnapshot.data;
            final username = user?.username ?? 'user';
            final isOwnComment = comment.uid == _auth.currentUser?.uid;
            final deleting = _deletingCommentIds.contains(comment.commentId);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UnreelAvatar(url: user?.photoURL, name: username, size: 40),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          username,
                          style: AppText.label.copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(comment.text, style: AppText.row),
                        const SizedBox(height: 4),
                        Text(
                          _formatTimestamp(comment.createdAt),
                          style: AppText.caption.copyWith(
                            color: AppColors.text3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isOwnComment)
                    AnimatedOpacity(
                      duration: AppDuration.micro,
                      opacity: deleting ? 0.4 : 1,
                      child: UnreelIconButton(
                        icon: PhosphorIconsRegular.trash,
                        size: 20,
                        color: AppColors.text3,
                        semanticLabel: 'Delete comment',
                        onPressed:
                            deleting ? null : () => _deleteComment(comment),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _centerMessage(String title, String detail) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: AppText.label, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.s1),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.text2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput({required double safeBottom}) {
    final canSend = _commentController.text.trim().isNotEmpty && !_isPosting;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s2,
        AppSpace.s3,
        AppSpace.s2 + (safeBottom > 0 ? safeBottom : AppSpace.s2),
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.only(left: AppSpace.s4, right: 4),
        decoration: BoxDecoration(
          color: AppColors.surface3,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _commentController,
                onTapOutside: (_) => dismissKeyboard(context),
                style: AppText.body,
                cursorColor: AppColors.apricot,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _postComment(),
                decoration: InputDecoration(
                  hintText: 'Add a comment…',
                  hintStyle: AppText.body.copyWith(color: AppColors.text2),
                  filled: false,
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            _isPosting
                ? const SizedBox(
                  width: AppSize.touch,
                  height: AppSize.touch,
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.apricot,
                      ),
                    ),
                  ),
                )
                : UnreelIconButton(
                  icon: PhosphorIconsFill.paperPlaneRight,
                  size: 22,
                  color: canSend ? AppColors.apricot : AppColors.text2,
                  semanticLabel: 'Send comment',
                  onPressed: canSend ? _postComment : null,
                ),
          ],
        ),
      ),
    );
  }
}
