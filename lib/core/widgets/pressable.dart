import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Tap feedback from the kit: scales to 0.96 over dur-micro with ease-float.
/// No ripple, no bounce.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.onDoubleTap,
    this.scale = AppCurves.pressScale,
    this.semanticLabel,
    this.isButton = true,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDoubleTap;
  final double scale;
  final String? semanticLabel;
  final bool isButton;
  final HitTestBehavior behavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  bool get _enabled =>
      widget.onTap != null ||
      widget.onLongPress != null ||
      widget.onDoubleTap != null;

  void _set(bool value) {
    if (!_enabled || _down == value) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: widget.isButton && _enabled,
      label: widget.semanticLabel,
      enabled: _enabled,
      child: GestureDetector(
        behavior: widget.behavior,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onDoubleTap: widget.onDoubleTap,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedScale(
          scale: _down && !reduceMotion ? widget.scale : 1,
          duration: AppDuration.micro,
          curve: AppCurves.float,
          child: widget.child,
        ),
      ),
    );
  }
}
