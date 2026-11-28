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

  /// The clip that plays next. It is loaded in the background so the cut at
  /// the slot boundary is instant instead of waiting on the network.
  final String? nextVideoUrl;
  final bool playing;
  final bool muted;

  const LiveClipPlayer({
    super.key,
    required this.videoUrl,
    this.thumbnailUrl,
    this.nextVideoUrl,
    this.playing = true,
    this.muted = true,
  });

  @override
  State<LiveClipPlayer> createState() => _LiveClipPlayerState();
}

/// Keeps at most the current and the next clip initialized. A clip is shown
/// only once it is ready (the previous one keeps playing until then), and a
/// controller is disposed only after the frame that stopped drawing it.
class _LiveClipPlayerState extends State<LiveClipPlayer> {
  final Map<String, VideoPlayerController> _pool = {};
  final Set<String> _loading = {};
  String? _currentUrl;

  VideoPlayerController? get _controller =>
      _currentUrl == null ? null : _pool[_currentUrl];

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(LiveClipPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    _ensure(widget.videoUrl);
    _ensure(widget.nextVideoUrl);
    final want = widget.videoUrl;
    if (want != null &&
        want != _currentUrl &&
        _pool[want]?.value.isInitialized == true) {
      _show(want);
    }
    _applyState();
  }

  Future<void> _ensure(String? url) async {
    if (url == null || url.isEmpty) return;
    if (_pool.containsKey(url) || _loading.contains(url)) return;
    _loading.add(url);
    final c = videoControllerFor(url);
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
    } catch (_) {
      _loading.remove(url);
      await c.dispose();
      return;
    }
    _loading.remove(url);
    if (!mounted) {
      await c.dispose();
      return;
    }
    _pool[url] = c;
    // The live may have moved on while this was loading.
    if (url == widget.videoUrl && url != _currentUrl) {
      _show(url);
      _applyState();
    } else {
      _prune();
    }
  }

  void _show(String url) {
    final previous = _controller;
    final next = _pool[url]!;
    next.seekTo(Duration.zero);
    setState(() => _currentUrl = url);
    previous?.pause();
    _prune();
  }

  /// Disposes clips that are neither current nor next, after this frame.
  void _prune() {
    final keep = {_currentUrl, widget.videoUrl, widget.nextVideoUrl};
    final stale = _pool.keys.where((u) => !keep.contains(u)).toList();
    if (stale.isEmpty) return;
    final controllers = [for (final u in stale) _pool.remove(u)!];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in controllers) {
        c.dispose();
      }
    });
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
    for (final c in _pool.values) {
      c.dispose();
    }
    _pool.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final thumb = widget.thumbnailUrl;
    final ready = c != null && c.value.isInitialized;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!ready)
          thumb != null
              ? MediaImage(
                imageUrl: thumb,
                fit: BoxFit.cover,
                placeholder:
                    (_, __) => const ColoredBox(color: AppColors.surface1),
                errorWidget:
                    (_, __, ___) => const ColoredBox(color: AppColors.surface1),
              )
              : const SkeletonBox(radius: 0, color: AppColors.surface1),
        if (ready)
          // A straight cut between clips, like a broadcast: the next clip is
          // already initialized, so there is no gap to hide.
          FittedBox(
            key: ValueKey(_currentUrl),
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: c.value.size.width,
              height: c.value.size.height,
              child: VideoPlayer(c),
            ),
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
