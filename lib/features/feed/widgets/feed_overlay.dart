import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../core/backend/app_auth.dart';
import '../../../core/utils/media_source.dart';
import '../../../core/widgets/kit.dart';
import '../../profile/data/follow_repository.dart';

/// Everything drawn over a full-screen video (kit FeedOverlay): no glass,
/// no blur; legibility comes from soft shadows and a subtle scrim.

/// Vertical gap between rail items.
const double kRailGap = 10;

/// Distance of the rail from the right edge (Shorts style: flush right).
const double kRailRight = 0;

/// Width of one rail item (fits "Unreel", "Share" and the live timer).
const double kRailItemWidth = 52;

/// Rail icon size.
const double kRailIconSize = 26;

/// Creator avatar size on the rail.
const double kRailAvatarSize = 34;

/// Gap between the rail and the caption under it.
const double kRailCaptionGap = 12;

/// Rail counts and labels: Instrument Sans 12 w700 with a soft shadow.
final TextStyle kRailLabelStyle = AppText.railCount.copyWith(
  fontSize: 12,
  height: 15 / 12,
);

/// Shorts-style bottom block: the rail hugs the right edge and sits on top
/// of the caption; the caption runs the full width under it. Empty space
/// around them passes taps through to the video.
class FeedBottomOverlay extends StatelessWidget {
  const FeedBottomOverlay({
    super.key,
    required this.bottom,
    required this.rail,
    required this.caption,
  });

  final double bottom;
  final List<Widget> rail;
  final Widget caption;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: kRailRight),
              child: FeedRail(children: rail),
            ),
          ),
          const SizedBox(height: kRailCaptionGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
            child: caption,
          ),
        ],
      ),
    );
  }
}

/// The action rail: a plain column of items over the video.
class FeedRail extends StatelessWidget {
  const FeedRail({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: kRailItemWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: kRailGap),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Subtle right-edge transparent → scrim gradient behind the rail.
class FeedRailScrim extends StatelessWidget {
  const FeedRailScrim({super.key});

  @override
  Widget build(BuildContext context) {
    return const Positioned(
      top: 0,
      right: 0,
      bottom: 0,
      width: 72,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppEffects.railScrim),
        ),
      ),
    );
  }
}

/// One rail action: a 28px Fill icon in on-video over a bold, shadowed count.
class RailAction extends StatelessWidget {
  const RailAction({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.label,
    this.color = AppColors.onVideo,
    this.flipX = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String semanticLabel;
  final String? label;
  final Color color;

  /// Mirrors the glyph horizontally.
  final bool flipX;

  @override
  Widget build(BuildContext context) {
    Widget glyph = Icon(
      icon,
      size: kRailIconSize,
      color: color,
      shadows: AppEffects.videoIconShadow,
    );
    if (flipX) glyph = Transform.flip(flipX: true, child: glyph);
    return RailItem(
      glyph: glyph,
      label: label,
      semanticLabel: semanticLabel,
      onTap: onTap,
    );
  }
}

/// Layout shared by rail items: a glyph over an optional label.
class RailItem extends StatelessWidget {
  const RailItem({
    super.key,
    required this.glyph,
    required this.semanticLabel,
    required this.onTap,
    this.label,
  });

  final Widget glyph;
  final String semanticLabel;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel:
          label == null || label == semanticLabel
              ? semanticLabel
              : '$semanticLabel, $label',
      child: SizedBox(
        width: kRailItemWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: kRailIconSize, child: Center(child: glyph)),
            if (label != null && label!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                label!,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                textAlign: TextAlign.center,
                style: kRailLabelStyle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Unreel" on the rail: the U mark in white with a soft shadow, labelled
/// "Unreel" (product owner). Opens the Unreel screen with this reel's prompt.
class RailUnreelThis extends StatelessWidget {
  const RailUnreelThis({super.key, required this.onTap});

  final VoidCallback onTap;

  static const double _markHeight = 22;

  @override
  Widget build(BuildContext context) {
    // The ink mark is single-color, so tinting it is safe.
    Widget mark(Color color) => SvgPicture.asset(
      BrandAssets.markInk,
      height: _markHeight,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
    return RailItem(
      semanticLabel: 'Unreel this',
      label: 'Unreel',
      onTap: onTap,
      glyph: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(0, 1),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
              child: mark(const Color(0x80000000)),
            ),
          ),
          mark(AppColors.onVideo),
        ],
      ),
    );
  }
}

/// Creator avatar on the rail: 34px with a white ring and a small apricot
/// follow badge (Bold plus) while the viewer doesn't follow the creator yet.
class RailCreatorAvatar extends StatefulWidget {
  const RailCreatorAvatar({
    super.key,
    required this.uid,
    required this.photoUrl,
    required this.name,
    required this.onTap,
  });

  final String uid;
  final String? photoUrl;
  final String? name;
  final VoidCallback onTap;

  @override
  State<RailCreatorAvatar> createState() => _RailCreatorAvatarState();
}

class _RailCreatorAvatarState extends State<RailCreatorAvatar> {
  final FollowRepository _follows = FollowRepository();
  late Stream<bool> _isFollowing;
  bool _busy = false;

  bool get _isSelf => AppAuth.instance.currentUser?.uid == widget.uid;

  @override
  void initState() {
    super.initState();
    _isFollowing = _follows.streamIsFollowing(widget.uid);
  }

  @override
  void didUpdateWidget(covariant RailCreatorAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _isFollowing = _follows.streamIsFollowing(widget.uid);
    }
  }

  Future<void> _follow() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _follows.follow(widget.uid);
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "Couldn't follow right now.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = Pressable(
      onTap: widget.onTap,
      semanticLabel: widget.name == null ? 'Profile' : '@${widget.name}',
      child: UnreelAvatar(
        url: widget.photoUrl,
        name: widget.name,
        size: kRailAvatarSize,
        whiteRing: true,
      ),
    );

    return SizedBox(
      width: kRailItemWidth,
      height: kRailAvatarSize + 4 + 7,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          avatar,
          if (!_isSelf)
            StreamBuilder<bool>(
              stream: _isFollowing,
              initialData: true,
              builder: (context, snapshot) {
                final following = snapshot.data ?? true;
                return Positioned(
                  bottom: 0,
                  child: AnimatedSwitcher(
                    duration: AppDuration.micro,
                    switchInCurve: AppCurves.float,
                    switchOutCurve: AppCurves.exit,
                    child:
                        following
                            ? const SizedBox(key: ValueKey('following'))
                            : Pressable(
                              key: const ValueKey('follow'),
                              onTap: _follow,
                              semanticLabel: 'Follow',
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: AppColors.apricot,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.onVideo,
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  PhosphorIconsBold.plus,
                                  size: 9,
                                  color: AppColors.onApricot,
                                ),
                              ),
                            ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Caption block (bottom left): @handle, caption with hashtags in text-2
/// and the first line of the prompt. Runs the full width under the rail.
class FeedCaption extends StatelessWidget {
  const FeedCaption({
    super.key,
    required this.handle,
    this.description,
    this.hashtags = const [],
    this.prompt,
    this.onHandleTap,
    this.showPrompt = true,
    this.placeholder,
    this.leading,
  });

  final String handle;
  final String? description;
  final List<String> hashtags;
  final String? prompt;
  final VoidCallback? onHandleTap;

  /// Shows the first line of the prompt under the caption.
  final bool showPrompt;

  /// Shown in text-2 when there is no caption (e.g. an Unreleased reel).
  final String? placeholder;

  /// Optional widget above the handle (e.g. the Live badge).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final desc = description?.trim() ?? '';
    final promptLine = (prompt ?? '').trim().split('\n').first;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[leading!, const SizedBox(height: 10)],
        Pressable(
          onTap: onHandleTap,
          scale: 0.98,
          child: Text(
            '@$handle',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.buttonLabel.copyWith(
              color: AppColors.onVideo,
              shadows: AppText.videoTextShadow,
            ),
          ),
        ),
        if (desc.isNotEmpty || hashtags.isNotEmpty) ...[
          const SizedBox(height: 4),
          ExpandableCaption(text: desc, hashtags: hashtags),
        ] else if (placeholder != null) ...[
          const SizedBox(height: 4),
          Text(
            placeholder!,
            style: AppText.body.copyWith(
              color: AppColors.text2,
              shadows: AppText.videoTextShadow,
            ),
          ),
        ],
        if (showPrompt && promptLine.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            promptLine,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              color: AppColors.text2,
              shadows: AppText.videoTextShadow,
            ),
          ),
        ],
      ],
    );
  }
}

/// Caption text over video: body in on-video, #hashtags in text-2. Two
/// lines until tapped.
class ExpandableCaption extends StatefulWidget {
  const ExpandableCaption({
    super.key,
    required this.text,
    this.hashtags = const [],
  });

  final String text;
  final List<String> hashtags;

  @override
  State<ExpandableCaption> createState() => _ExpandableCaptionState();
}

class _ExpandableCaptionState extends State<ExpandableCaption> {
  bool _expanded = false;

  static final RegExp _tag = RegExp(r'#\w+');

  List<TextSpan> _spans() {
    final base = AppText.body.copyWith(
      color: AppColors.onVideo,
      shadows: AppText.videoTextShadow,
    );
    final tagStyle = base.copyWith(color: AppColors.text2);
    final text = widget.text;
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _tag.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start), style: base));
      }
      spans.add(TextSpan(text: m.group(0), style: tagStyle));
      last = m.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: base));
    }
    // Hashtags stored separately that the caption doesn't already contain.
    final extra =
        widget.hashtags
            .map((h) => h.startsWith('#') ? h : '#$h')
            .where((h) => !text.contains(h))
            .toList();
    if (extra.isNotEmpty) {
      spans.add(
        TextSpan(
          text: '${text.isEmpty ? '' : ' '}${extra.join(' ')}',
          style: tagStyle,
        ),
      );
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedSize(
        duration: AppDuration.base,
        curve: AppCurves.float,
        alignment: Alignment.topLeft,
        child: Text.rich(
          TextSpan(children: _spans()),
          maxLines: _expanded ? 12 : 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// 2px playback progress line: moon on 18% moon.
class FeedProgressLine extends StatelessWidget {
  const FeedProgressLine({super.key, required this.controller});

  final VideoPlayerController? controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    const track = ColoredBox(
      color: Color(0x2EF3EDE2), // moon 18%
      child: SizedBox(height: 2, width: double.infinity),
    );
    if (c == null) return track;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: c,
      builder: (context, value, _) {
        final total = value.duration.inMilliseconds;
        final t =
            total <= 0
                ? 0.0
                : (value.position.inMilliseconds / total).clamp(0.0, 1.0);
        return Stack(
          children: [
            track,
            FractionallySizedBox(
              widthFactor: t,
              child: const ColoredBox(
                color: AppColors.moon,
                child: SizedBox(height: 2),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Top chrome on Home: wordmark left, search right, over a scrim.
class FeedTopBar extends StatelessWidget {
  const FeedTopBar({super.key, required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return Stack(
      children: [
        IgnorePointer(
          child: Container(
            height: top + 120,
            decoration: const BoxDecoration(gradient: AppEffects.scrimTop),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.edge, top + 8, 8, 0),
          child: Row(
            children: [
              const AppLogo(size: 24),
              const Spacer(),
              UnreelIconButton(
                icon: PhosphorIconsRegular.magnifyingGlass,
                size: 26,
                color: AppColors.onVideo,
                shadows: AppEffects.videoIconShadow,
                semanticLabel: 'Search',
                onPressed: onSearch,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bottom scrim behind the caption (transparent → scrim-strong, 430px).
class FeedBottomScrim extends StatelessWidget {
  const FeedBottomScrim({super.key});

  @override
  Widget build(BuildContext context) {
    return const Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 430,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppEffects.scrimBottom),
        ),
      ),
    );
  }
}

/// Wraps a video with double-tap to like: a floating apricot heart rises
/// in over dur-float with ease-float, then fades out with ease-exit.
class DoubleTapLike extends StatefulWidget {
  const DoubleTapLike({
    super.key,
    required this.child,
    required this.onDoubleTap,
  });

  final Widget child;

  /// Performs the like; the heart floats once it resolves.
  final Future<void> Function() onDoubleTap;

  @override
  State<DoubleTapLike> createState() => _DoubleTapLikeState();
}

class _DoubleTapLikeState extends State<DoubleTapLike>
    with SingleTickerProviderStateMixin {
  static const Duration _hold = Duration(milliseconds: 420);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDuration.float,
    reverseDuration: AppDuration.base,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: AppCurves.float,
    reverseCurve: AppCurves.exit,
  );
  Timer? _holdTimer;
  bool _show = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handle() async {
    await widget.onDoubleTap();
    if (!mounted) return;
    _holdTimer?.cancel();
    setState(() => _show = true);
    await _controller.forward(from: 0);
    _holdTimer = Timer(_hold, () async {
      if (!mounted) return;
      await _controller.reverse();
      if (mounted) setState(() => _show = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(onDoubleTap: _handle, child: widget.child),
        if (_show)
          IgnorePointer(
            child: Center(
              child: AnimatedBuilder(
                animation: _curve,
                builder:
                    (context, child) => Opacity(
                      opacity: _curve.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, (1 - _curve.value) * 8),
                        child: Transform.scale(
                          scale: 0.9 + 0.1 * _curve.value,
                          child: child,
                        ),
                      ),
                    ),
                child: const Icon(
                  PhosphorIconsFill.heart,
                  size: 96,
                  color: AppColors.apricot,
                  shadows: AppEffects.videoIconShadow,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Placeholder while a reel loads: its still frame, or a surface-1 block.
class FeedVideoPlaceholder extends StatelessWidget {
  const FeedVideoPlaceholder({super.key, this.thumbnailUrl});

  final String? thumbnailUrl;

  @override
  Widget build(BuildContext context) {
    final thumb = thumbnailUrl;
    if (thumb == null || thumb.isEmpty) {
      return const SkeletonBox(radius: 0, color: AppColors.surface1);
    }
    return MediaImage(
      imageUrl: thumb,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, __) => const ColoredBox(color: AppColors.surface1),
      errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface1),
    );
  }
}

/// Shown when a reel can't play.
class FeedVideoError extends StatelessWidget {
  const FeedVideoError({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface1,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                PhosphorIconsRegular.warningCircle,
                size: 32,
                color: AppColors.danger,
              ),
              const SizedBox(height: AppSpace.s3),
              Text(
                "This reel didn't load.",
                textAlign: TextAlign.center,
                style: AppText.label,
              ),
              const SizedBox(height: AppSpace.s1),
              Text(
                'Swipe to the next one.',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: AppColors.text2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Center indicator after a long-press toggles sound.
class MuteIndicator extends StatelessWidget {
  const MuteIndicator({super.key, required this.muted});

  final bool muted;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(
            color: AppColors.scrim,
            shape: BoxShape.circle,
          ),
          child: Icon(
            muted
                ? PhosphorIconsFill.speakerSlash
                : PhosphorIconsFill.speakerHigh,
            size: 38,
            color: AppColors.onVideo,
          ),
        ),
      ),
    );
  }
}
