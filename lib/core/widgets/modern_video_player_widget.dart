import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../theme/theme.dart';

class ModernVideoPlayerWidget extends StatefulWidget {
  final VideoPlayerController controller;
  final bool looping;
  final bool muted;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ModernVideoPlayerWidget({
    super.key,
    required this.controller,
    this.looping = true,
    this.muted = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<ModernVideoPlayerWidget> createState() =>
      _ModernVideoPlayerWidgetState();
}

class _ModernVideoPlayerWidgetState extends State<ModernVideoPlayerWidget> {
  late VideoPlayerController _controller;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
    _controller.addListener(_onPlayerStateChanged);
    _configureController();
    _isPlaying = _controller.value.isPlaying;
  }

  @override
  void didUpdateWidget(ModernVideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onPlayerStateChanged);
      _controller = widget.controller;
      _controller.addListener(_onPlayerStateChanged);
      _isPlaying = _controller.value.isPlaying;
      _configureController();
    }
    if (oldWidget.muted != widget.muted || oldWidget.looping != widget.looping) {
      _configureController();
    }
  }

  Future<void> _configureController() async {
    if (!_controller.value.isInitialized) return;
    await _controller.setLooping(widget.looping);
    await _controller.setVolume(widget.muted ? 0.0 : 1.0);
  }

  void _onPlayerStateChanged() {
    final isPlaying = _controller.value.isPlaying;
    if (isPlaying != _isPlaying && mounted) {
      setState(() => _isPlaying = isPlaying);
    }
  }

  Future<void> _togglePlayPause() async {
    if (!_controller.value.isInitialized) return;
    if (_controller.value.isPlaying) {
      await _controller.pause();
    } else {
      await _controller.play();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onPlayerStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) {
      return const ColoredBox(color: AppColors.night);
    }
    return GestureDetector(
      onTap: widget.onTap ?? _togglePlayPause,
      onLongPress: widget.onLongPress,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller.value.size.width,
                height: _controller.value.size.height,
                child: VideoPlayer(_controller),
              ),
            ),
          ),
          if (_controller.value.isBuffering && !_controller.value.isPlaying)
            const Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: AppColors.onVideo,
                  strokeWidth: 2,
                ),
              ),
            ),
          if (!_isPlaying && !_controller.value.isBuffering)
            const Center(
              child: Icon(
                PhosphorIconsFill.play,
                color: AppColors.onVideo,
                size: 56,
                shadows: AppEffects.videoIconShadow,
              ),
            ),
        ],
      ),
    );
  }
}
