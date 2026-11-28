import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/inspiration_model.dart';
import '../../../core/widgets/kit.dart';
import 'spell_card.dart';

/// The Spells hero: one slide per category (its latest active card),
/// swipeable, advancing every [AppConstants.heroAutoScrollIntervalSeconds].
/// A drag pauses the timer and resets it when the swipe settles. Only the
/// visible slide plays its video. Dots under the card show the position.
class SpellHeroCarousel extends StatefulWidget {
  const SpellHeroCarousel({
    super.key,
    required this.categories,
    required this.latestCardFor,
    required this.onCardTap,
    this.onControllerReady,
    this.onControllerDisposed,
  });

  final List<InspirationCategory> categories;

  /// Stream of a category's latest active card (cached by the caller).
  final Stream<InspirationCard?> Function(String categoryId) latestCardFor;
  final void Function(InspirationCard card, InspirationCategory category)
  onCardTap;
  final ControllerReady? onControllerReady;
  final ControllerDisposed? onControllerDisposed;

  @override
  State<SpellHeroCarousel> createState() => _SpellHeroCarouselState();
}

class _SpellHeroCarouselState extends State<SpellHeroCarousel> {
  final PageController _pageController = PageController();
  final ValueNotifier<int> _index = ValueNotifier<int>(0);
  Timer? _timer;

  int get _count => widget.categories.length;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant SpellHeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categories.length != widget.categories.length) {
      if (_index.value >= _count) {
        _index.value = 0;
        if (_pageController.hasClients) _pageController.jumpToPage(0);
      }
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _index.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = null;
    if (_count <= 1) return;
    _timer = Timer.periodic(
      const Duration(seconds: AppConstants.heroAutoScrollIntervalSeconds),
      (_) => _advance(),
    );
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _advance() {
    if (!mounted || !_pageController.hasClients || _count <= 1) return;
    // Reduce Motion: no ambient movement.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    final next = (_index.value + 1) % _count;
    _pageController.animateToPage(
      next,
      duration: AppDuration.base,
      curve: AppCurves.float,
    );
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _stopTimer();
    } else if (notification is ScrollEndNotification && _timer == null) {
      _startTimer();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth - AppSpace.edge * 2;
        final cardHeight = cardWidth / SpellHeroCard.aspectRatio;

        return Column(
          children: [
            SizedBox(
              height: cardHeight,
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: PageView.builder(
                  controller: _pageController,
                  allowImplicitScrolling: true,
                  itemCount: _count,
                  onPageChanged: (i) => _index.value = i,
                  itemBuilder:
                      (context, i) => Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.edge,
                        ),
                        child: _HeroSlide(
                          key: ValueKey(widget.categories[i].id),
                          index: i,
                          currentIndex: _index,
                          category: widget.categories[i],
                          stream: widget.latestCardFor(widget.categories[i].id),
                          onCardTap: widget.onCardTap,
                          onControllerReady: widget.onControllerReady,
                          onControllerDisposed: widget.onControllerDisposed,
                        ),
                      ),
                ),
              ),
            ),
            if (_count > 1) ...[
              const SizedBox(height: AppSpace.s3),
              ValueListenableBuilder<int>(
                valueListenable: _index,
                builder:
                    (context, current, _) =>
                        _Dots(count: _count, current: current),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _HeroSlide extends StatelessWidget {
  const _HeroSlide({
    super.key,
    required this.index,
    required this.currentIndex,
    required this.category,
    required this.stream,
    required this.onCardTap,
    this.onControllerReady,
    this.onControllerDisposed,
  });

  final int index;
  final ValueNotifier<int> currentIndex;
  final InspirationCategory category;
  final Stream<InspirationCard?> stream;
  final void Function(InspirationCard card, InspirationCategory category)
  onCardTap;
  final ControllerReady? onControllerReady;
  final ControllerDisposed? onControllerDisposed;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<InspirationCard?>(
      stream: stream,
      builder: (context, snapshot) {
        final card = snapshot.data;
        if (card == null) return const SkeletonBox();
        return ValueListenableBuilder<int>(
          valueListenable: currentIndex,
          builder:
              (context, current, _) => SpellHeroCard(
                card: card,
                eyebrow: category.title,
                active: current == index,
                onTap: () => onCardTap(card, category),
                onControllerReady: onControllerReady,
                onControllerDisposed: onControllerDisposed,
              ),
        );
      },
    );
  }
}

/// Active: an 18×6 apricot pill. Others: 6px text-3 dots.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Spell ${current + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: AppDuration.base,
              curve: AppCurves.float,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == current ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == current ? AppColors.apricot : AppColors.text3,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
        ],
      ),
    );
  }
}
