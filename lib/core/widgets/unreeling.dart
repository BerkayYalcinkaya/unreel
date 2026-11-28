import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'app_logo.dart';

/// A mark that drifts 4px up and down over dur-drift with ease-drift while a
/// reel is being made. Static when Reduce Motion is on.
class DriftingMark extends StatefulWidget {
  const DriftingMark({super.key, this.size = 28, this.ink = true});

  final double size;
  final bool ink;

  @override
  State<DriftingMark> createState() => _DriftingMarkState();
}

class _DriftingMarkState extends State<DriftingMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDuration.drift,
  );
  late final Animation<double> _offset = Tween<double>(begin: -2, end: 2)
      .animate(CurvedAnimation(parent: _controller, curve: AppCurves.drift));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, _offset.value), child: child),
      child: AppMark(size: widget.size, ink: widget.ink),
    );
  }
}

/// A 6px opal progress bar on surface-3. [value] null = indeterminate drift.
class OpalProgressBar extends StatelessWidget {
  const OpalProgressBar({super.key, this.value, this.height = 6});

  final double? value;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        height: height,
        color: AppColors.surface3,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final v = (value ?? 0.35).clamp(0.04, 1.0);
            return Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: AppDuration.float,
                curve: AppCurves.float,
                width: constraints.maxWidth * v,
                decoration: BoxDecoration(
                  gradient: AppEffects.opal,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Kit UnreelingCard: the status of a reel being made. A 1.5px opal ring
/// around a surface-1 card, a 56×76 opal thumbnail with the drifting ink
/// mark, "Unreeling…", a film-words status line and an opal progress bar.
class UnreelingCard extends StatelessWidget {
  const UnreelingCard({
    super.key,
    this.status = 'Rolling the film. About 1 min.',
    this.progress,
    this.onTap,
  });

  final String status;
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          gradient: AppEffects.opal,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface1,
            borderRadius: BorderRadius.circular(AppRadius.card - 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: AppEffects.opal,
                  borderRadius: BorderRadius.circular(AppRadius.thumb),
                ),
                child: const DriftingMark(size: 28, ink: true),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Unreeling…', style: AppText.label),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      style: AppText.caption.copyWith(color: AppColors.text2),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    OpalProgressBar(value: progress),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Generating VideoTile (Unreleased tab, first position): surface-1 with a
/// 16% opal wash, the opal mark and "Unreeling…". Square corners in grids.
class UnreelingTile extends StatelessWidget {
  const UnreelingTile({super.key, this.borderRadius = BorderRadius.zero});

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.surface1),
          Opacity(
            opacity: 0.16,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppEffects.opal),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const DriftingMark(size: 30, ink: false),
              const SizedBox(height: 10),
              Text(
                'Unreeling…',
                style: AppText.caption.copyWith(color: AppColors.moon),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Loading placeholder in the final shape: a soft surface-1 block with a
/// gentle pulse (static with Reduce Motion). Never a spinner in content.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.radius = AppRadius.card,
    this.shape = BoxShape.rectangle,
    this.color = AppColors.surface1,
  });

  final double? width;
  final double? height;
  final double radius;
  final BoxShape shape;
  final Color color;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _opacity = Tween<double>(begin: 0.55, end: 1)
      .animate(CurvedAnimation(parent: _controller, curve: AppCurves.drift));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: widget.color,
          shape: widget.shape,
          borderRadius: widget.shape == BoxShape.circle
              ? null
              : BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}
