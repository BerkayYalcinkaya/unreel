import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/widgets/kit.dart';
import '../widgets/auth_kit.dart';

/// Short tour after sign-up. The videos in assets/feature_tour are
/// recordings of the old app; replacing them is a separate task.
class FeatureTourPage extends StatefulWidget {
  const FeatureTourPage({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<FeatureTourPage> createState() => _FeatureTourPageState();
}

class _FeatureTourPageState extends State<FeatureTourPage> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const int _totalPages = 6;

  static const List<_FeatureSlide> _slides = [
    _FeatureSlide(
      videoAssetPath: 'assets/feature_tour/feed.mp4',
      title: 'Home',
      subtitle: 'A feed of reels, start to finish',
      description: 'Swipe through short videos made in Unreel. Fresh every time you open it.',
    ),
    _FeatureSlide(
      videoAssetPath: 'assets/feature_tour/inspirations.mp4',
      title: 'Spells',
      subtitle: 'Cast a spell on your photo',
      description: 'Pick a Spell, add a photo, and Unreel turns it into a reel.',
    ),
    _FeatureSlide(
      videoAssetPath: 'assets/feature_tour/search.mp4',
      title: 'Search',
      subtitle: 'Find reels and people',
      description: 'Look up a word, a creator or a hashtag.',
    ),
    _FeatureSlide(
      videoAssetPath: 'assets/feature_tour/drafts-publishing.mp4',
      title: 'Unreleased',
      subtitle: 'Keep it private, release it later',
      description: 'New reels wait in Unreleased. Release the ones you love to the feed.',
    ),
    _FeatureSlide(
      videoAssetPath: 'assets/feature_tour/comment.mp4',
      title: 'Activity',
      subtitle: 'Like, comment, follow',
      description: 'Keep up with creators you enjoy and see who reacts to your reels.',
    ),
    _FeatureSlide(
      videoAssetPath: 'assets/feature_tour/create.mp4',
      title: 'Unreel',
      subtitle: 'Describe it, then Unreel it',
      description: 'Type a prompt, pick a model or let Auto choose.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _totalPages - 1;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    _FeatureTourSlide(
                      slide: _slides[i],
                      active: _currentPage == i,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.edge,
                AppSpace.s3,
                AppSpace.edge,
                AppSpace.s5,
              ),
              child: Column(
                children: [
                  PageDots(count: _totalPages, index: _currentPage),
                  const SizedBox(height: AppSpace.s5),
                  UnreelButton.primary(
                    label: isLastPage ? 'Start exploring' : 'Next',
                    onPressed: () {
                      if (isLastPage) {
                        widget.onComplete();
                      } else {
                        _pageController.nextPage(
                          duration: AppDuration.base,
                          curve: AppCurves.float,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureSlide {
  const _FeatureSlide({
    required this.videoAssetPath,
    required this.title,
    required this.subtitle,
    required this.description,
  });

  final String videoAssetPath;
  final String title;
  final String subtitle;
  final String description;
}

class _FeatureTourSlide extends StatelessWidget {
  const _FeatureTourSlide({required this.slide, required this.active});

  final _FeatureSlide slide;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSpace.s5),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxHeight = constraints.maxHeight;
              var width = maxHeight / 1.72;
              final maxAllowedWidth = MediaQuery.sizeOf(context).width * 0.72;
              if (width > maxAllowedWidth) width = maxAllowedWidth;
              final height = width * 1.72;

              return Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sheet),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: ColoredBox(
                      color: AppColors.surface1,
                      child: _FeatureVideoPlayer(
                        videoAssetPath: slide.videoAssetPath,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
          child: FloatIn(
            active: active,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.apricot),
                ),
                const SizedBox(height: AppSpace.s1),
                Text(
                  slide.subtitle,
                  textAlign: TextAlign.center,
                  style: AppText.title,
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  slide.description,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s2),
      ],
    );
  }
}

class _FeatureVideoPlayer extends StatefulWidget {
  const _FeatureVideoPlayer({required this.videoAssetPath});

  final String videoAssetPath;

  @override
  State<_FeatureVideoPlayer> createState() => _FeatureVideoPlayerState();
}

class _FeatureVideoPlayerState extends State<_FeatureVideoPlayer> {
  late VideoPlayerController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.videoAssetPath)
      ..setLooping(true)
      ..setVolume(0.0)
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.play();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Loading placeholder: the surface-1 frame behind it, no spinner.
    return AnimatedOpacity(
      opacity: _initialized ? 1 : 0,
      duration: AppDuration.float,
      curve: AppCurves.float,
      child: !_initialized
          ? const SizedBox.expand()
          : SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            ),
    );
  }
}
