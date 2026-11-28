import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/widgets/aligned_app_cta.dart';
import '../../../core/widgets/kit.dart';
import '../widgets/auth_kit.dart';
import 'sign_in_page.dart';

const _kOnboardingSeenKey = 'onboarding_seen';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, this.onComplete});

  final VoidCallback? onComplete;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pageController = PageController();
  int _currentPage = 0;

  /// Flips to true once the intro sequence on page 0 has played. It is never
  /// reset, so swiping back to page 0 shows the finished state.
  final _introDoneNotifier = ValueNotifier<bool>(false);
  final _videoSlideButtonVisible = ValueNotifier<bool>(true);
  Timer? _videoSlideTimer;
  int? _navigationTarget;

  static const int _totalPages = 9;
  static const int _introPageIndex = 0;
  static const int _firstVideoSlideIndex = 1;
  static const int _videoSlideStartIndex = 4;
  static const int _firstSlideDelaySeconds = 1;
  static const int _firstVideoSlideDelaySeconds = 3;
  static const int _otherVideoSlideDelaySeconds = 1;

  bool _slideActive(int index) => _currentPage == index;

  /// Slides 0–3 keep the dots row (dots themselves only on 1–3).
  bool get _isIntroSlide => _currentPage <= 3;

  void _goToPage(int index) {
    if (!mounted || index >= _totalPages) return;
    // Guards the timer-vs-tap race: at most one advance.
    if (_navigationTarget == index || _currentPage == index) return;
    _navigationTarget = index;
    _pageController
        .animateToPage(
          index,
          duration: AppDuration.base,
          curve: AppCurves.float,
        )
        .whenComplete(() => _navigationTarget = null);
  }

  void _goToNextPage() {
    if (_currentPage >= _totalPages - 1) {
      unawaited(_completeOnboarding());
      return;
    }
    _goToPage(_currentPage + 1);
  }

  void _onPageChanged(int index) {
    _videoSlideTimer?.cancel();
    _videoSlideTimer = null;
    if (_isVideoSlide(index)) {
      _videoSlideButtonVisible.value = false;
      final delaySeconds =
          index == _firstVideoSlideIndex
              ? _firstSlideDelaySeconds
              : index == _videoSlideStartIndex
              ? _firstVideoSlideDelaySeconds
              : _otherVideoSlideDelaySeconds;
      _videoSlideTimer = Timer(Duration(seconds: delaySeconds), () {
        if (mounted) _videoSlideButtonVisible.value = true;
      });
    } else {
      _videoSlideButtonVisible.value = true;
    }
    setState(() => _currentPage = index);
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingSeenKey, true);
    if (!mounted) return;
    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const SignInPage()));
  }

  @override
  void dispose() {
    _videoSlideTimer?.cancel();
    _pageController.dispose();
    _introDoneNotifier.dispose();
    _videoSlideButtonVisible.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      body: Stack(
        children: [
          _IntroBackdrop(pageController: _pageController),
          SafeArea(
            child: Column(
              children: [
                Expanded(child: _buildPageView()),
                _buildBottomBlock(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageView() {
    return PageView(
      controller: _pageController,
      onPageChanged: _onPageChanged,
      children: [
        _IntroSlide(introDoneNotifier: _introDoneNotifier),
        _VideoSlide(
          videoPath: 'assets/onboarding/create.mp4',
          isActive: _slideActive(1),
          title: 'Describe a reel',
          subtitle: 'Type an idea. Unreel turns it into a short video.',
        ),
        _VideoSlide(
          videoPath: 'assets/onboarding/share.mp4',
          isActive: _slideActive(2),
          title: 'Release the ones you love',
          subtitle: 'Your reels stay private until you share them.',
        ),
        _VideoSlide(
          videoPath: 'assets/onboarding/socialize.mp4',
          isActive: _slideActive(3),
          title: 'Find your people',
          subtitle: 'Follow creators, leave a comment, Unreel their prompts.',
        ),
        _VideoSlide(
          videoPath: 'assets/onboarding/turn-yourself.mp4',
          isActive: _slideActive(4),
          title: 'Cast a spell on your photo',
          subtitle: 'Pick a Spell, add a photo, and watch yourself move.',
        ),
        _VideoSlide(
          videoPath: 'assets/onboarding/cartoon.mp4',
          isActive: _slideActive(5),
          title: 'Turn into a cartoon',
          subtitle: 'One photo and one Spell make a short reel.',
        ),
        _VideoSlide(
          videoPath: 'assets/onboarding/moon.mp4',
          isActive: _slideActive(6),
          title: 'Take a trip to the moon',
          subtitle: 'No rocket needed. Just a prompt.',
        ),
        _VideoSlide(
          videoPath: 'assets/onboarding/fly.mp4',
          isActive: _slideActive(7),
          title: 'Fly over the city',
          subtitle: 'Describe the shot and Unreel rolls the film.',
          videoScale: 1.18,
          videoAlignment: Alignment(0, -0.2),
        ),
        _VideoSlide(
          videoPath: 'assets/onboarding/polaroid.mp4',
          isActive: _slideActive(8),
          title: 'Bring old photos to life',
          subtitle: 'A favorite polaroid becomes a few seconds of motion.',
        ),
      ],
    );
  }

  /// The shared bottom of every slide: dots (intro slides) + CTA.
  Widget _buildBottomBlock(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isIntroSlide)
          SizedBox(
            height: _dotsRowHeight,
            width: double.infinity,
            child: Center(
              child:
                  _currentPage >= _firstVideoSlideIndex ? _buildDots() : null,
            ),
          ),
        SizedBox(
          width: double.infinity,
          height: AppSize.button + AppSpace.s3,
          child: _buildPrimaryCta(),
        ),
      ],
    );
  }

  Widget _buildDots() =>
      PageDots(count: 3, index: _currentPage - _firstVideoSlideIndex);

  Widget _buildPrimaryCta() {
    final isIntroPage = _currentPage == _introPageIndex;
    // With Reduce Motion the intro shows its final state at once.
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return _CtaStateBuilder(
      introDone: _introDoneNotifier,
      videoButtonVisible: _videoSlideButtonVisible,
      isIntroPage: isIntroPage,
      introSkipped: reduceMotion,
      isVideoSlide: _isVideoSlide(_currentPage),
      builder: (context, enabled) {
        final cta = AlignedAppCta(
          label: _ctaLabel,
          onTap: enabled ? _goToNextPage : null,
        );
        // On the intro the button floats in once the sequence ends; its
        // slot keeps the same rect the whole time.
        final hidden = isIntroPage && !enabled;
        return AnimatedSlide(
          offset: Offset(0, hidden ? 0.12 : 0),
          duration: AppDuration.float,
          curve: AppCurves.float,
          child: AnimatedOpacity(
            opacity: hidden ? 0 : 1,
            duration: AppDuration.float,
            curve: AppCurves.float,
            child: cta,
          ),
        );
      },
    );
  }

  String get _ctaLabel {
    if (_currentPage == _totalPages - 1) return 'Get started';
    if (_currentPage == _introPageIndex) return "Let's start";
    return 'Continue';
  }

  bool _isVideoSlide(int index) =>
      index >= _firstVideoSlideIndex && index < _totalPages;

  static const double _dotsRowHeight = 44;
}

/// Resolves whether the slide's CTA is currently tappable.
///
/// The button keeps its rect while disabled — it must never disappear, or the
/// primary slot would be empty and Rule 1's swipe test would fail. The one
/// exception is the intro on page 0: the button is transparent (same rect)
/// until the sequence ends, then floats in.
class _CtaStateBuilder extends StatelessWidget {
  const _CtaStateBuilder({
    required this.introDone,
    required this.videoButtonVisible,
    required this.isIntroPage,
    required this.introSkipped,
    required this.isVideoSlide,
    required this.builder,
  });

  final ValueNotifier<bool> introDone;
  final ValueNotifier<bool> videoButtonVisible;
  final bool isIntroPage;

  /// True when the intro is shown in its final state right away.
  final bool introSkipped;
  final bool isVideoSlide;
  final Widget Function(BuildContext context, bool enabled) builder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: introDone,
      builder: (context, introIsDone, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: videoButtonVisible,
          builder: (context, videoIsVisible, _) {
            final enabled =
                (!isIntroPage || introIsDone || introSkipped) &&
                (!isVideoSlide || videoIsVisible);
            return builder(context, enabled);
          },
        );
      },
    );
  }
}

class _VideoSlide extends StatefulWidget {
  const _VideoSlide({
    required this.videoPath,
    required this.isActive,
    required this.title,
    required this.subtitle,
    this.videoScale = 1,
    this.videoAlignment = Alignment.center,
  });

  final String videoPath;
  final bool isActive;
  final String title;
  final String subtitle;
  final double videoScale;
  final Alignment videoAlignment;

  @override
  State<_VideoSlide> createState() => _VideoSlideState();
}

class _VideoSlideState extends State<_VideoSlide> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        VideoPlayerController.asset(widget.videoPath)
          ..setLooping(true)
          ..setVolume(1.0);
    if (widget.isActive) {
      _controller!.initialize().then((_) {
        if (mounted) {
          setState(() {});
          _controller!.play();
        }
      });
    }
  }

  @override
  void didUpdateWidget(_VideoSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _controller!.initialize().then((_) {
          if (mounted) {
            setState(() {});
            _controller!.play();
          }
        });
      } else {
        _controller!.pause();
        _controller!.seekTo(Duration.zero);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isReady = _controller != null && _controller!.value.isInitialized;

    return LayoutBuilder(
      builder: (context, constraints) {
        const videoAspectRatio = 1.72;
        final preferredVideoWidth = constraints.maxWidth * 0.72;

        final caption = FloatIn(
          active: widget.isActive,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: AppText.title,
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.text2),
              ),
            ],
          ),
        );

        // The caption sits right under the video; video and caption are
        // centered together so there is no empty band between them.
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: LayoutBuilder(
            builder: (context, videoConstraints) {
              // Room kept for the title + subtitle under the video.
              const captionReserve = 112.0;
              final maxVideoHeight = (videoConstraints.maxHeight -
                      captionReserve -
                      AppSpace.s5)
                  .clamp(0.0, double.infinity);
              final heightLimitedWidth = maxVideoHeight / videoAspectRatio;
              final videoWidth =
                  preferredVideoWidth < heightLimitedWidth
                      ? preferredVideoWidth
                      : heightLimitedWidth;
              final videoHeight = videoWidth * videoAspectRatio;

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sheet),
                    child: SizedBox(
                      width: videoWidth,
                      height: videoHeight,
                      child:
                          widget.isActive && isReady
                              ? Transform.scale(
                                scale: widget.videoScale,
                                alignment: widget.videoAlignment,
                                child: FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: _controller!.value.size.width,
                                    height: _controller!.value.size.height,
                                    child: VideoPlayer(_controller!),
                                  ),
                                ),
                              )
                              : const ColoredBox(color: AppColors.surface1),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s5),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.edge,
                    ),
                    child: caption,
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

// ─── Slide 1: "Generative social media" intro ──────────────────────────

/// Timeline (ms) of the intro on page 0. The CTA floats in after [_endMs].
abstract final class _IntroTimeline {
  static const int generativeIn = 0;
  static const int mediaIn = 150;
  static const int wordInLength = 700;
  static const int splitStart = 1100;
  static const int splitEnd = 1900;
  static const int socialStart = 1500;
  static const int socialEnd = 2300;
  static const int logoSlotStart = 2400;
  static const int logoSlotEnd = 3000;
  static const int logoStart = 2550;
  static const int logoEnd = 3250;
  static const int endMs = 3250;
}

class _IntroSlide extends StatefulWidget {
  const _IntroSlide({required this.introDoneNotifier});

  final ValueNotifier<bool> introDoneNotifier;

  @override
  State<_IntroSlide> createState() => _IntroSlideState();
}

class _IntroSlideState extends State<_IntroSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  static const double _socialStartScale = 0.92;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _IntroTimeline.endMs),
    );
    // Already played (the page was rebuilt after swiping back): final state.
    if (widget.introDoneNotifier.value) _controller.value = 1;
    _controller.addStatusListener(_onStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!reduceMotion && !_controller.isCompleted) _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.introDoneNotifier.value = true;
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  /// Progress of the segment [startMs, endMs] at controller value [t].
  static double _seg(double t, int startMs, int endMs, Curve curve) {
    final ms = t * _IntroTimeline.endMs;
    final x = ((ms - startMs) / (endMs - startMs)).clamp(0.0, 1.0);
    return curve.transform(x);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isCompact = MediaQuery.sizeOf(context).height < 750;
    final wordStyle = AppText.displayXl.copyWith(
      fontSize: isCompact ? 46 : 54,
      height: 1.08,
      letterSpacing: isCompact ? -1.1 : -1.3,
    );
    final logoHeight = isCompact ? 36.0 : 44.0;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = reduceMotion ? 1.0 : _controller.value;

        final generative = _seg(
          t,
          _IntroTimeline.generativeIn,
          _IntroTimeline.generativeIn + _IntroTimeline.wordInLength,
          AppCurves.float,
        );
        final media = _seg(
          t,
          _IntroTimeline.mediaIn,
          _IntroTimeline.mediaIn + _IntroTimeline.wordInLength,
          AppCurves.float,
        );
        final split = _seg(
          t,
          _IntroTimeline.splitStart,
          _IntroTimeline.splitEnd,
          Curves.easeInOutCubic,
        );
        final social = _seg(
          t,
          _IntroTimeline.socialStart,
          _IntroTimeline.socialEnd,
          AppCurves.float,
        );
        final logoSlot = _seg(
          t,
          _IntroTimeline.logoSlotStart,
          _IntroTimeline.logoSlotEnd,
          Curves.easeInOutCubic,
        );
        final logo = _seg(
          t,
          _IntroTimeline.logoStart,
          _IntroTimeline.logoEnd,
          AppCurves.float,
        );

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The logo slot grows from zero, so the words glide down
                  // as the wordmark rises in above them.
                  Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: logoSlot,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s8),
                      child: _FloatFrame(
                        progress: logo,
                        child: AppLogo(size: logoHeight),
                      ),
                    ),
                  ),
                  _FloatFrame(
                    progress: generative,
                    child: Text('Generative', style: wordStyle, maxLines: 1),
                  ),
                  // "social" opens a gap between the two words.
                  Align(
                    heightFactor: split,
                    child: Opacity(
                      opacity: social,
                      child: Transform.scale(
                        scale:
                            _socialStartScale +
                            (1 - _socialStartScale) * social,
                        child: ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: AppEffects.opal.createShader,
                          child: Text('social', style: wordStyle, maxLines: 1),
                        ),
                      ),
                    ),
                  ),
                  _FloatFrame(
                    progress: media,
                    child: Text('media', style: wordStyle, maxLines: 1),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Kit "float" enter at a given [progress]: fade plus an 8px rise.
class _FloatFrame extends StatelessWidget {
  const _FloatFrame({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, (1 - progress) * AppCurves.riseOffset),
        child: child,
      ),
    );
  }
}

/// Optional full-bleed image behind page 0 ([AppConstants.onboardingIntroImage])
/// under a dark scrim. Fades out as the user swipes to page 1.
class _IntroBackdrop extends StatelessWidget {
  const _IntroBackdrop({required this.pageController});

  final PageController pageController;

  @override
  Widget build(BuildContext context) {
    const image = AppConstants.onboardingIntroImage;
    if (image == null) return const SizedBox.shrink();

    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: pageController,
          builder: (context, child) {
            final page =
                pageController.hasClients &&
                        pageController.position.haveDimensions
                    ? pageController.page ?? 0
                    : 0.0;
            return Opacity(opacity: (1 - page).clamp(0.0, 1.0), child: child);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(image, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.scrim,
                      AppColors.scrimStrong,
                      AppColors.night,
                    ],
                    stops: [0, 0.7, 1],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
