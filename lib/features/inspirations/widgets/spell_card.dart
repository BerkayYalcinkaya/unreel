import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../core/models/inspiration_model.dart';
import '../../../core/utils/media_source.dart';
import '../../../core/utils/media_utils.dart';
import '../../../core/widgets/kit.dart';

typedef ControllerReady = void Function(String url, VideoPlayerController ctrl);
typedef ControllerDisposed = void Function(String url);

/// A spell's preview: still frame underneath, looping muted video fading in
/// on top once it is ready. Lazy by default (starts when 30% visible);
/// [eager] starts immediately (hero card), optionally after [delay].
/// With [active] false the video stays paused (carousel slides that are not
/// on screen) and an eager video waits until it becomes active.
class SpellMedia extends StatelessWidget {
  const SpellMedia({
    super.key,
    required this.card,
    this.eager = false,
    this.active = true,
    this.delay = Duration.zero,
    this.onControllerReady,
    this.onControllerDisposed,
    this.alignment = Alignment.center,
  });

  final InspirationCard card;
  final bool eager;
  final bool active;
  final Duration delay;

  /// Focal point of the cover crop (portrait video in a wider card).
  final Alignment alignment;
  final ControllerReady? onControllerReady;
  final ControllerDisposed? onControllerDisposed;

  @override
  Widget build(BuildContext context) {
    final videoUrl = getPreviewVideoUrl(card);
    final thumbUrl = isVideoUrl(card.thumbnailUrl) ? null : card.thumbnailUrl;

    final Widget still =
        thumbUrl != null
            ? MediaImage(
              imageUrl: thumbUrl,
              fit: BoxFit.cover,
              alignment: alignment,
              placeholder: (_, __) => const SkeletonBox(radius: 0),
              errorWidget:
                  (_, __, ___) => const ColoredBox(color: AppColors.surface1),
            )
            : const SkeletonBox(radius: 0);

    if (videoUrl == null) return still;
    return SpellVideo(
      videoUrl: videoUrl,
      placeholder: still,
      alignment: alignment,
      eager: eager,
      active: active,
      delay: delay,
      onControllerReady: onControllerReady,
      onControllerDisposed: onControllerDisposed,
    );
  }
}

/// Looping, muted preview video that pauses when scrolled away.
class SpellVideo extends StatefulWidget {
  const SpellVideo({
    super.key,
    required this.videoUrl,
    this.placeholder,
    this.eager = false,
    this.active = true,
    this.delay = Duration.zero,
    this.onControllerReady,
    this.onControllerDisposed,
    this.alignment = Alignment.center,
  });

  final String videoUrl;
  final Widget? placeholder;
  final Alignment alignment;
  final bool eager;

  /// Only an active video plays.
  final bool active;
  final Duration delay;
  final ControllerReady? onControllerReady;
  final ControllerDisposed? onControllerDisposed;

  @override
  State<SpellVideo> createState() => _SpellVideoState();
}

class _SpellVideoState extends State<SpellVideo> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _initStarted = false;
  Timer? _delayTimer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    if (widget.eager && widget.active) _scheduleInit();
  }

  void _scheduleInit() {
    _initStarted = true;
    if (widget.delay == Duration.zero) {
      _initializeController();
    } else {
      _delayTimer = Timer(widget.delay, _initializeController);
    }
  }

  @override
  void didUpdateWidget(covariant SpellVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController(url: oldWidget.videoUrl);
      _initStarted = false;
      if (widget.eager && widget.active) _scheduleInit();
    } else if (oldWidget.active != widget.active) {
      if (!widget.active) {
        _controller?.pause();
      } else if (!_initStarted) {
        if (widget.eager) _scheduleInit();
      } else if (_isInitialized && _visible) {
        _controller?.play();
      }
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _disposeController(updateState: false);
    super.dispose();
  }

  Future<void> _initializeController() async {
    if (!mounted) return;
    try {
      final controller = videoControllerFor(widget.videoUrl);
      _controller = controller;
      await controller.initialize();
      if (!mounted || _controller != controller) {
        controller.dispose();
        return;
      }
      controller
        ..setLooping(true)
        ..setVolume(0);
      if (widget.active && _visible) controller.play();
      widget.onControllerReady?.call(widget.videoUrl, controller);
      setState(() => _isInitialized = true);
    } catch (_) {
      if (!mounted) return;
      _disposeController();
    }
  }

  void _disposeController({String? url, bool updateState = true}) {
    widget.onControllerDisposed?.call(url ?? widget.videoUrl);
    _controller?.dispose();
    _controller = null;
    if (updateState && mounted) {
      setState(() => _isInitialized = false);
    } else {
      _isInitialized = false;
    }
  }

  void _handleVisibility(VisibilityInfo info) {
    if (!mounted) return;
    _visible = info.visibleFraction > 0.2;
    if (!widget.eager &&
        widget.active &&
        info.visibleFraction > 0.3 &&
        !_initStarted) {
      _scheduleInit();
    } else if (_isInitialized && _controller != null) {
      // Pause only; an open photo sheet may still reuse this controller.
      if (_visible && widget.active) {
        _controller?.play();
      } else {
        _controller?.pause();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final showVideo = controller != null && _isInitialized;

    return VisibilityDetector(
      key: ValueKey('spell_video_${widget.videoUrl}_${widget.eager}'),
      onVisibilityChanged: _handleVisibility,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.placeholder != null) widget.placeholder!,
          AnimatedOpacity(
            opacity: showVideo ? 1.0 : 0.0,
            duration: AppDuration.float,
            curve: AppCurves.float,
            child:
                showVideo
                    ? ClipRect(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        alignment: widget.alignment,
                        child: SizedBox(
                          width: controller.value.size.width,
                          height: controller.value.size.height,
                          child: VideoPlayer(controller),
                        ),
                      ),
                    )
                    : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// Hero SpellCard (Spell of the week): full width, radius-card.
/// Taller than the kit's 230px (product owner, 2026-11-28: the portrait video was
/// cropped to the torso) and focused on the upper part where faces sit.
/// Eyebrow in caption apricot, name in title over the card scrim, an apricot
/// "Cast spell" tag top right.
class SpellHeroCard extends StatelessWidget {
  const SpellHeroCard({
    super.key,
    required this.card,
    required this.onTap,
    this.eyebrow = 'Spell of the week',
    this.active = true,
    this.onControllerReady,
    this.onControllerDisposed,
  });

  final InspirationCard card;
  final VoidCallback onTap;
  final String eyebrow;

  /// In the carousel only the visible slide plays its video.
  final bool active;
  final ControllerReady? onControllerReady;
  final ControllerDisposed? onControllerDisposed;

  /// Height for skeletons before the width is known.
  static const double height = 360;

  /// Width ÷ height of the card.
  static const double aspectRatio = 1.0;

  /// Faces in portrait videos sit in the upper third.
  static const Alignment focalPoint = Alignment(0, -0.45);

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: '$eyebrow: ${card.title}',
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Stack(
            fit: StackFit.expand,
            children: [
              SpellMedia(
                card: card,
                eager: true,
                active: active,
                alignment: focalPoint,
                onControllerReady: onControllerReady,
                onControllerDisposed: onControllerDisposed,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppEffects.cardScrim),
              ),
              Positioned(
                left: AppSpace.s4,
                right: AppSpace.s4,
                bottom: AppSpace.s4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      eyebrow,
                      style: AppText.caption.copyWith(color: AppColors.apricot),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title.copyWith(color: AppColors.onVideo),
                    ),
                  ],
                ),
              ),
              const Positioned(
                top: AppSpace.s3,
                right: AppSpace.s3,
                child: UnreelChip(
                  label: 'Cast spell',
                  variant: UnreelChipVariant.tagAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Row SpellCard: 176×240 (product owner: the kit's 132×176 read too small),
/// or the size the parent gives in grids. Radius-thumb, name in Bricolage
/// 17px over the card scrim.
class SpellRowCard extends StatelessWidget {
  static const double rowWidth = 176;
  static const double rowHeight = 240;

  const SpellRowCard({
    super.key,
    required this.card,
    required this.onTap,
    this.width = rowWidth,
    this.height = rowHeight,
    this.onControllerReady,
    this.onControllerDisposed,
  });

  final InspirationCard card;
  final VoidCallback onTap;

  /// Null fills the parent (grid cells).
  final double? width;
  final double? height;
  final ControllerReady? onControllerReady;
  final ControllerDisposed? onControllerDisposed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: card.title,
      child: SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          child: Stack(
            fit: StackFit.expand,
            children: [
              SpellMedia(
                card: card,
                onControllerReady: onControllerReady,
                onControllerDisposed: onControllerDisposed,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppEffects.cardScrim),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Text(
                  card.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.cardTitle.copyWith(fontSize: 17, height: 1.2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
