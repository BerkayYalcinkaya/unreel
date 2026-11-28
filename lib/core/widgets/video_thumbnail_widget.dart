import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';
import 'package:unreel/core/utils/media_source.dart';

import '../theme/theme.dart';
import 'unreeling.dart';

class VideoThumbnailWidget extends StatefulWidget {
  final String videoUrl;

  const VideoThumbnailWidget({super.key, required this.videoUrl});

  @override
  State<VideoThumbnailWidget> createState() => _VideoThumbnailWidgetState();
}

class _VideoThumbnailWidgetState extends State<VideoThumbnailWidget> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      _controller = videoControllerFor(widget.videoUrl);
      await _controller.initialize().timeout(const Duration(seconds: 8));
      if (mounted) setState(() => _isInitialized = true);
    } catch (e) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return const ColoredBox(
        color: AppColors.surface1,
        child: Center(
          child: Icon(
            PhosphorIconsRegular.imageBroken,
            color: AppColors.text3,
            size: AppSize.icon,
          ),
        ),
      );
    }
    if (!_isInitialized) {
      // Loading placeholder in the final shape, no spinner.
      return const SkeletonBox(radius: 0);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final videoAspectRatio = _controller.value.aspectRatio;
        final containerAspectRatio = constraints.maxWidth / constraints.maxHeight;
        double videoWidth;
        double videoHeight;
        if (videoAspectRatio > containerAspectRatio) {
          videoHeight = constraints.maxHeight;
          videoWidth = videoHeight * videoAspectRatio;
        } else {
          videoWidth = constraints.maxWidth;
          videoHeight = videoWidth / videoAspectRatio;
        }
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: SizedBox(
                  width: videoWidth,
                  height: videoHeight,
                  child: VideoPlayer(_controller),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x000A0914), AppColors.scrim],
                    stops: [0.6, 1],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
