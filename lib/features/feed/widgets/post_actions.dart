import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/backend/app_auth.dart';
import '../../../core/models/post_model.dart';
import '../../../core/widgets/kit.dart';
import '../data/report_repository.dart';

/// One entry in [showPostOptionsSheet].
class PostOption {
  const PostOption({
    required this.label,
    required this.icon,
    required this.onSelected,
    this.subtitle,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final String? subtitle;
  final bool destructive;
  final VoidCallback onSelected;
}

/// The "more" BottomSheet on a reel.
Future<void> showPostOptionsSheet(
  BuildContext context, {
  required List<PostOption> options,
}) {
  return showUnreelSheet<void>(
    context: context,
    builder:
        (sheetContext) => UnreelSheet(
          showClose: false,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final o in options)
                SheetOption(
                  label: o.label,
                  icon: o.icon,
                  subtitle: o.subtitle,
                  destructive: o.destructive,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    o.onSelected();
                  },
                ),
            ],
          ),
        ),
  );
}

/// Report reasons. The values are what we store; labels are sentence case.
const List<String> _reportReasons = [
  'Spam',
  'Inappropriate Content',
  'Violence',
  'Harassment',
  'Other',
];

/// Report BottomSheet: pick a reason, then a plain confirmation toast.
Future<void> showReportReelSheet(BuildContext context, PostModel post) {
  return showUnreelSheet<void>(
    context: context,
    builder:
        (sheetContext) => UnreelSheet(
          title: 'Report this reel',
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: Text(
                  'What is wrong with it?',
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
              ),
              for (final reason in _reportReasons)
                SheetOption(
                  label: UnreelFormat.sentence(reason),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final reporterId = AppAuth.instance.currentUser?.uid;
                    if (reporterId == null) return;
                    try {
                      await ReportRepository().submitReport(
                        reporterId: reporterId,
                        targetPostId: post.postId,
                        targetUserId: post.uid,
                        reason: reason,
                      );
                    } catch (_) {
                      // Reports are fire-and-forget for the viewer.
                    }
                    if (context.mounted) {
                      showToast(
                        context,
                        'Thanks for the report.',
                        detail: "We'll take a look.",
                        tone: ToastTone.success,
                      );
                    }
                  },
                ),
            ],
          ),
        ),
  );
}

/// ConfirmDialog for deleting a reel (kit copy).
Future<bool> confirmDeleteReel(BuildContext context) {
  return showConfirmDialog(
    context,
    title: 'Delete this reel?',
    message: "It disappears from your profile and the feed. There's no undo.",
    confirmLabel: 'Delete',
  );
}

/// ConfirmDialog for blocking someone.
Future<bool> confirmBlockUser(BuildContext context, String handle) {
  return showConfirmDialog(
    context,
    title: 'Block @$handle?',
    message: "You won't see their reels in your feed anymore.",
    confirmLabel: 'Block',
    icon: PhosphorIconsRegular.prohibit,
  );
}

/// BottomSheet asking to release an Unreleased reel. Resolves to true when
/// the user taps Release.
Future<bool> confirmReleaseReel(BuildContext context) async {
  final result = await showUnreelSheet<bool>(
    context: context,
    builder:
        (sheetContext) => UnreelSheet(
          title: 'Release this reel?',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'It goes to your profile and the feed, where everyone can see it.',
                style: AppText.body.copyWith(color: AppColors.text2),
              ),
              const SizedBox(height: AppSpace.s6),
              UnreelButton.primary(
                label: 'Release',
                onPressed: () => Navigator.of(sheetContext).pop(true),
              ),
              const SizedBox(height: AppSpace.s3),
              UnreelButton.secondary(
                label: 'Not yet',
                inSheet: true,
                onPressed: () => Navigator.of(sheetContext).pop(false),
              ),
            ],
          ),
        ),
  );
  return result ?? false;
}
