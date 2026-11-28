import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/post_model.dart';
import '../../../core/utils/media_source.dart';
import '../../../core/widgets/kit.dart';

/// Where a reel, live or profile can be shared.
enum ShareTarget { instagram, tiktok, whatsapp, copyLink, more }

/// What gets shared: a message (line + link) and, for reels, the video.
class ShareContent {
  const ShareContent({required this.message, this.videoSource});

  /// A reel: the video plus "Made on Unreel" and the link. [caption] (the
  /// Release sheet's text) goes first when given.
  factory ShareContent.reel(PostModel post, {String? caption}) {
    final url = post.videoUrl ?? '';
    final source =
        url.isNotEmpty
            ? url
            : (post.storagePath.isNotEmpty ? post.storagePath : null);
    return ShareContent(
      message: _compose([caption, AppConstants.reelShareLine]),
      videoSource: source,
    );
  }

  /// A live: text only, there is no single video file.
  factory ShareContent.live(String handle) => ShareContent(
    message: _compose([
      handle.isEmpty ? 'Live now on Unreel' : '@$handle is live on Unreel',
    ]),
  );

  /// A profile: text only.
  factory ShareContent.profile(String handle) =>
      ShareContent(message: _compose(['@$handle on Unreel']));

  final String message;

  /// Media source (asset, file or URL, see media_source.dart) or null.
  final String? videoSource;

  bool get hasVideo => videoSource != null && videoSource!.isNotEmpty;

  /// Instagram and TikTok only take a video, so text-only shares hide them.
  List<ShareTarget> get targets =>
      hasVideo
          ? ShareTarget.values
          : const [
            ShareTarget.whatsapp,
            ShareTarget.copyLink,
            ShareTarget.more,
          ];

  static String _compose(List<String?> lines) => [
    ...lines
        .whereType<String>()
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty),
    AppConstants.shareLink,
  ].join('\n');
}

/// Opens the share sheet for a reel (feed rail, More menu, post view).
Future<void> showReelShareSheet(BuildContext context, PostModel post) =>
    showShareSheet(
      context,
      title: 'Share this reel',
      content: ShareContent.reel(post),
    );

/// Opens the share sheet for a live (text targets only).
Future<void> showLiveShareSheet(BuildContext context, String handle) =>
    showShareSheet(
      context,
      title: 'Share this live',
      content: ShareContent.live(handle),
    );

/// Opens the share sheet for a profile (text targets only).
Future<void> showProfileShareSheet(BuildContext context, String handle) =>
    showShareSheet(
      context,
      title: 'Share profile',
      content: ShareContent.profile(handle),
    );

/// Kit BottomSheet with a [ShareTargetRow]. The sheet closes as soon as a
/// target hands off (system share sheet, another app, clipboard); toasts
/// then show on [context].
Future<void> showShareSheet(
  BuildContext context, {
  required String title,
  required ShareContent content,
}) {
  return showUnreelSheet<void>(
    context: context,
    builder:
        (sheetContext) => UnreelSheet(
          title: title,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s2),
            child: ShareTargetRow(
              content: () => content,
              hostContext: context,
              onHandOff: () => Navigator.of(sheetContext).pop(),
            ),
          ),
        ),
  );
}

/// Round logo buttons side by side: Instagram, TikTok, WhatsApp, Copy link,
/// More. Used inside the share sheet and inline (Release sheet).
///
/// - Instagram / TikTok: saves the video to Photos and opens the app, where
///   the user picks it from their library. Not installed: system share sheet.
/// - WhatsApp: a video goes through the system share sheet (WhatsApp shows
///   there when installed); text opens WhatsApp directly when possible.
/// - Copy link: copies the message and link.
/// - More: system share sheet.
class ShareTargetRow extends StatefulWidget {
  const ShareTargetRow({
    super.key,
    required this.content,
    this.hostContext,
    this.onHandOff,
  });

  /// Read when the row builds and when a target is tapped, so callers can
  /// share text that is still being edited.
  final ShareContent Function() content;

  /// Context for toasts when the row itself may be gone (closed sheet).
  /// Defaults to the row's own context.
  final BuildContext? hostContext;

  /// Called right before the share leaves this screen, e.g. to close the
  /// sheet that holds the row.
  final VoidCallback? onHandOff;

  @override
  State<ShareTargetRow> createState() => _ShareTargetRowState();
}

class _ShareTargetRowState extends State<ShareTargetRow> {
  /// Temp files already made this session, by media source.
  static final Map<String, String> _prepared = {};

  ShareTarget? _busy;

  Future<String> _prepareVideo(String source) async {
    final cached = _prepared[source];
    if (cached != null && await File(cached).exists()) return cached;
    final path = await materializeToTempFile(source);
    _prepared[source] = path;
    return path;
  }

  Future<void> _onTap(ShareTarget target, Rect origin) async {
    if (_busy != null) return;
    final host = widget.hostContext ?? context;
    final content = widget.content();
    try {
      if (target == ShareTarget.copyLink) {
        await Clipboard.setData(ClipboardData(text: content.message));
        if (!mounted) return;
        widget.onHandOff?.call();
        if (host.mounted) {
          showToast(host, 'Link copied.', tone: ToastTone.success);
        }
        return;
      }

      String? file;
      if (content.hasVideo) {
        setState(() => _busy = target);
        file = await _prepareVideo(content.videoSource!);
        // Sheet closed while the video was loading: drop the share.
        if (!mounted) return;
        setState(() => _busy = null);
      }
      if (!mounted) return;
      widget.onHandOff?.call();
      if (!host.mounted) return;

      switch (target) {
        case ShareTarget.instagram:
          await _shareToApp(
            host,
            AppConstants.instagramSchemes,
            'Instagram',
            content,
            file,
            origin,
          );
        case ShareTarget.tiktok:
          await _shareToApp(
            host,
            AppConstants.tiktokSchemes,
            'TikTok',
            content,
            file,
            origin,
          );
        case ShareTarget.whatsapp:
          if (file == null) {
            await _whatsAppText(content, origin);
          } else {
            await _systemShare(content, file, origin);
          }
        case ShareTarget.more:
          await _systemShare(content, file, origin);
        case ShareTarget.copyLink:
          break;
      }
    } catch (_) {
      if (mounted) setState(() => _busy = null);
      if (host.mounted) {
        showToast(
          host,
          "Couldn't share this.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    }
  }

  /// Saves the video to Photos and opens the app. Falls back to the system
  /// share sheet when the app isn't installed or Photos access is off.
  Future<void> _shareToApp(
    BuildContext host,
    List<String> schemes,
    String appName,
    ShareContent content,
    String? file,
    Rect origin,
  ) async {
    if (file == null) {
      await _systemShare(content, null, origin);
      return;
    }
    Uri? app;
    for (final scheme in schemes) {
      final uri = Uri.parse(scheme);
      if (await canLaunchUrl(uri)) {
        app = uri;
        break;
      }
    }
    if (app == null) {
      await _systemShare(content, file, origin);
      return;
    }
    if (!await _saveToPhotos(file)) {
      if (host.mounted) {
        showToast(
          host,
          'Photos access is off.',
          detail: 'Turn it on in Settings to post to $appName.',
          tone: ToastTone.warning,
        );
      }
      await _systemShare(content, file, origin);
      return;
    }
    if (host.mounted) {
      showToast(
        host,
        'Saved to Photos.',
        detail: 'Pick it from your library in $appName.',
        tone: ToastTone.success,
      );
    }
    await launchUrl(app, mode: LaunchMode.externalApplication);
  }

  Future<bool> _saveToPhotos(String file) async {
    if (!await Gal.hasAccess(toAlbum: false) &&
        !await Gal.requestAccess(toAlbum: false)) {
      return false;
    }
    await Gal.putVideo(file);
    return true;
  }

  Future<void> _whatsAppText(ShareContent content, Rect origin) async {
    final uri = Uri.parse(
      '${AppConstants.whatsappSendUrl}${Uri.encodeComponent(content.message)}',
    );
    if (await canLaunchUrl(uri) &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    await _systemShare(content, null, origin);
  }

  Future<void> _systemShare(
    ShareContent content,
    String? file,
    Rect origin,
  ) async {
    await SharePlus.instance.share(
      ShareParams(
        text: content.message,
        files: file == null ? null : [XFile(file, mimeType: 'video/mp4')],
        // iPad anchors the share popover here; iPhone ignores it.
        sharePositionOrigin: origin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targets = widget.content().targets;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final target in targets)
          Expanded(
            child: _ShareTargetButton(
              target: target,
              busy: _busy == target,
              enabled: _busy == null,
              onTap: (origin) => _onTap(target, origin),
            ),
          ),
      ],
    );
  }
}

class _ShareTargetButton extends StatelessWidget {
  const _ShareTargetButton({
    required this.target,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  static const double _size = 56;

  final ShareTarget target;
  final bool busy;
  final bool enabled;
  final ValueChanged<Rect> onTap;

  String get _label => switch (target) {
    ShareTarget.instagram => 'Instagram',
    ShareTarget.tiktok => 'TikTok',
    ShareTarget.whatsapp => 'WhatsApp',
    ShareTarget.copyLink => 'Copy link',
    ShareTarget.more => 'More',
  };

  IconData get _icon => switch (target) {
    ShareTarget.instagram => PhosphorIconsRegular.instagramLogo,
    ShareTarget.tiktok => PhosphorIconsFill.tiktokLogo,
    ShareTarget.whatsapp => PhosphorIconsRegular.whatsappLogo,
    ShareTarget.copyLink => PhosphorIconsRegular.link,
    ShareTarget.more => PhosphorIconsFill.dotsThree,
  };

  /// App targets sit on their brand color; ours on surface-3.
  BoxDecoration get _decoration => switch (target) {
    ShareTarget.instagram => const BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: AppColors.instagramGradient,
      ),
    ),
    ShareTarget.tiktok => BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.tiktokBlack,
      border: Border.all(color: AppColors.lineStrong),
    ),
    ShareTarget.whatsapp => const BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.whatsappGreen,
    ),
    ShareTarget.copyLink || ShareTarget.more => const BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.surface3,
    ),
  };

  Color get _iconColor => switch (target) {
    ShareTarget.copyLink || ShareTarget.more => AppColors.moon,
    _ => AppColors.onVideo,
  };

  Rect _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return const Rect.fromLTWH(0, 0, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: AppDuration.micro,
      opacity: enabled || busy ? 1 : 0.4,
      child: Pressable(
        onTap: enabled ? () => onTap(_originOf(context)) : null,
        semanticLabel: busy ? 'Preparing video' : _label,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: _size,
              height: _size,
              alignment: Alignment.center,
              decoration: _decoration,
              child:
                  busy
                      ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _iconColor,
                        ),
                      )
                      : Icon(_icon, size: 28, color: _iconColor),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              _label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.text2),
            ),
          ],
        ),
      ),
    );
  }
}
