import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../core/services/consent_service.dart';
import '../../../core/utils/media_source.dart';
import '../../../core/widgets/kit.dart';

/// Live is not part of the brand kit; it borrows the kit's surfaces and
/// apricot, with `danger` red reserved for the Live badge.

String formatLiveDuration(Duration d) {
  final total = d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}

String formatViewerCount(int n) => UnreelFormat.compact(n);

/// "Live" badge: a danger pill with a dot and on-danger text.
class LiveBadge extends StatelessWidget {
  final double fontSize;
  const LiveBadge({super.key, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    final size = fontSize < 12 ? 12.0 : fontSize;
    return Container(
      height: size + 14,
      padding: EdgeInsets.symmetric(horizontal: size * 0.7),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.onDanger,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'Live',
            style: AppText.micro.copyWith(
              color: AppColors.onDanger,
              fontSize: size,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Counter pill on top of video (viewers, time left): scrim fill, on-video
/// text with tabular figures. [highlight] tints it apricot.
class LivePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const LivePill({
    super.key,
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? AppColors.onApricot : AppColors.onVideo;
    return Container(
      height: AppSize.tag,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: highlight ? AppColors.apricot : AppColors.scrim,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppText.micro.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Status of a scene in the prompt queue.
enum LiveTagKind { now, next, played }

/// Sentence-case scene tag: Now (apricot), Next (apricot tint), Played
/// (surface-3).
class LiveTag extends StatelessWidget {
  const LiveTag(this.kind, {super.key});

  final LiveTagKind kind;

  @override
  Widget build(BuildContext context) {
    final (String text, Color bg, Color fg) = switch (kind) {
      LiveTagKind.now => ('Now', AppColors.apricot, AppColors.onApricot),
      LiveTagKind.next => ('Next', AppColors.apricotTint, AppColors.apricot),
      LiveTagKind.played => ('Played', AppColors.surface3, AppColors.text2),
    };
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        style: AppText.micro.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Plays the current clip of a live stream and cross-fades when the clip
/// changes. Shows the thumbnail until the video is ready.
class LiveClipPlayer extends StatefulWidget {
  final String? videoUrl;
  final String? thumbnailUrl;
  final bool playing;
  final bool muted;

  const LiveClipPlayer({
    super.key,
    required this.videoUrl,
    this.thumbnailUrl,
    this.playing = true,
    this.muted = true,
  });

  @override
  State<LiveClipPlayer> createState() => _LiveClipPlayerState();
}

class _LiveClipPlayerState extends State<LiveClipPlayer> {
  VideoPlayerController? _controller;
  String? _loadedUrl;

  @override
  void initState() {
    super.initState();
    _load(widget.videoUrl);
  }

  @override
  void didUpdateWidget(LiveClipPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoUrl != _loadedUrl) {
      _load(widget.videoUrl);
    } else {
      _applyState();
    }
  }

  Future<void> _load(String? url) async {
    _loadedUrl = url;
    if (url == null || url.isEmpty) return;
    final next = videoControllerFor(url);
    try {
      await next.initialize();
      await next.setLooping(true);
    } catch (_) {
      next.dispose();
      return;
    }
    if (!mounted || _loadedUrl != url) {
      next.dispose();
      return;
    }
    final old = _controller;
    setState(() => _controller = next);
    _applyState();
    old?.dispose();
  }

  void _applyState() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    c.setVolume(widget.muted ? 0 : 1);
    if (widget.playing) {
      if (!c.value.isPlaying) c.play();
    } else {
      if (c.value.isPlaying) c.pause();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final thumb = widget.thumbnailUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (thumb != null)
          MediaImage(
            imageUrl: thumb,
            fit: BoxFit.cover,
            placeholder: (_, __) => const ColoredBox(color: AppColors.surface1),
            errorWidget:
                (_, __, ___) => const ColoredBox(color: AppColors.surface1),
          )
        else
          const SkeletonBox(radius: 0, color: AppColors.surface1),
        AnimatedSwitcher(
          duration: AppDuration.base,
          switchInCurve: AppCurves.float,
          switchOutCurve: AppCurves.exit,
          // Default layout is a loose Stack; expand so the video covers the
          // whole screen instead of a centred strip.
          layoutBuilder:
              (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, if (current != null) current],
              ),
          child:
              c != null && c.value.isInitialized
                  ? FittedBox(
                    key: ValueKey(_loadedUrl),
                    fit: BoxFit.cover,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: c.value.size.width,
                      height: c.value.size.height,
                      child: VideoPlayer(c),
                    ),
                  )
                  : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// One-time AI data disclosure (shared key with Unreel / Spells).
Future<bool> ensureLiveAiConsent(BuildContext context) async {
  if (await ConsentService.hasAiConsent()) return true;
  if (!context.mounted) return false;
  final agreed = await showUnreelDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder:
        (ctx) => UnreelDialog(
          icon: PhosphorIconsRegular.info,
          title: 'How live prompts are used',
          message:
              'Live prompts and comments go to fal.ai, a third-party AI service, '
              'to make the stream. Unreel never sends photos for live streams.',
          actions: [
            UnreelButton.secondary(
              label: 'Not now',
              size: UnreelButtonSize.dialog,
              inSheet: true,
              onPressed: () => Navigator.pop(ctx, false),
            ),
            UnreelButton.primary(
              label: 'Agree',
              size: UnreelButtonSize.dialog,
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
  );
  if (agreed == true) await ConsentService.setAiConsent();
  return agreed == true;
}
