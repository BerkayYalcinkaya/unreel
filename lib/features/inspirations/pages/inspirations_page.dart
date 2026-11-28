import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../core/models/inspiration_model.dart';
import '../../../core/utils/media_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../../features/create/providers/coin_provider.dart';
import '../../../features/create/data/generation_job_manager.dart';
import '../../../features/create/widgets/coin_gate.dart';
import '../../../navigation/main_tab_controller.dart';
import '../../../navigation/profile_tab_controller.dart';
import '../data/inspirations_repository.dart';
import '../widgets/spell_card.dart';
import '../widgets/spell_hero_carousel.dart';
import 'inspiration_category_fullscreen_page.dart';
import 'spell_preview_page.dart';

/// Spells: the hero Spell of the week, then category rows.
class InspirationsPage extends ConsumerStatefulWidget {
  const InspirationsPage({super.key});

  @override
  ConsumerState<InspirationsPage> createState() => _InspirationsPageState();
}

class _InspirationsPageState extends ConsumerState<InspirationsPage> {
  final InspirationsRepository _repository = InspirationsRepository();
  final GenerationJobManager _generationManager = GenerationJobManager();
  late Stream<List<InspirationCategory>> _categoriesStream =
      _repository.streamCategories();
  final Map<String, Stream<InspirationCard?>> _heroCardStreams = {};
  final Map<String, Stream<List<InspirationCard>>> _cardStreams = {};

  /// Oynayan controller'ların URL → controller haritası.
  /// Önizleme açılırken mevcut controller varsa sıfırdan yüklemeden kullanılır.
  final Map<String, VideoPlayerController> _controllerRegistry = {};

  void _registerController(String url, VideoPlayerController ctrl) {
    _controllerRegistry[url] = ctrl;
  }

  void _unregisterController(String url) {
    _controllerRegistry.remove(url);
  }

  @override
  void dispose() {
    _controllerRegistry.clear();
    super.dispose();
  }

  Stream<InspirationCard?> _latestHeroCardStream(String categoryId) {
    return _heroCardStreams.putIfAbsent(
      categoryId,
      () => _repository.streamLatestCard(categoryId),
    );
  }

  Stream<List<InspirationCard>> _cardsStream(String categoryId) {
    return _cardStreams.putIfAbsent(
      categoryId,
      () => _repository.streamCards(categoryId),
    );
  }

  void _retry() {
    setState(() {
      _heroCardStreams.clear();
      _cardStreams.clear();
      _categoriesStream = _repository.streamCategories();
    });
  }

  void _handleCardTap(
    InspirationCard card,
    String categoryId, {
    String? categoryTitle,
  }) {
    if (_generationManager.isBusy) {
      showToast(
        context,
        'One reel at a time. This one is almost here.',
        icon: PhosphorIconsFill.hourglassMedium,
      );
      return;
    }
    final videoUrl = getPreviewVideoUrl(card);
    final existingController =
        videoUrl != null ? _controllerRegistry[videoUrl] : null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (_) => SpellPreviewPage(
              card: card,
              categoryId: categoryId,
              categoryTitle: categoryTitle,
              existingController: existingController,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coins = ref.watch(coinBalanceProvider).valueOrNull;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<InspirationCategory>>(
          stream: _categoriesStream,
          builder: (context, snapshot) {
            final header = ScreenHeader(
              title: 'Spells',
              actions: [
                CoinBalance(
                  coins: coins,
                  showAdd: true,
                  onTap:
                      () => openCoinsOrPaywall(
                        context,
                        isPlus: ref.read(isProProvider),
                      ),
                ),
              ],
            );

            Widget body;
            if (snapshot.connectionState == ConnectionState.waiting) {
              body = const _SpellsSkeleton();
            } else if (snapshot.hasError) {
              body = _SpellsMessage(
                title: "Spells didn't load.",
                message: 'Check your connection and try again.',
                actionLabel: 'Try again',
                onAction: _retry,
              );
            } else if ((snapshot.data ?? const []).isEmpty) {
              body = const _SpellsMessage(
                title: 'No spells yet.',
                message: 'New ones land here soon.',
              );
            } else {
              final categories = snapshot.data!;
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: header),
                  SliverToBoxAdapter(child: _buildGenerationStatus()),
                  SliverToBoxAdapter(child: _buildHero(categories)),
                  for (final category in categories)
                    SliverToBoxAdapter(child: _buildCategorySection(category)),
                  SliverToBoxAdapter(
                    child: SizedBox(height: bottomInset + AppSpace.s4),
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [header, Expanded(child: body)],
            );
          },
        ),
      ),
    );
  }

  /// While a reel is Unreeling, the UnreelingCard sits above the hero.
  Widget _buildGenerationStatus() {
    return ValueListenableBuilder<GenerationJobState>(
      valueListenable: _generationManager.state,
      builder: (context, jobState, _) {
        if (!jobState.isBusy) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.edge,
            0,
            AppSpace.edge,
            AppSpace.s4,
          ),
          child: UnreelingCard(
            status:
                jobState.isSubmitting
                    ? 'Setting the scene. About 1 min.'
                    : 'Rolling the film. About 1 min.',
            onTap: () {
              MainTabController().openProfile();
              ProfileTabController().openDrafts();
            },
          ),
        );
      },
    );
  }

  /// Hero carousel: one slide per category, auto-advancing.
  Widget _buildHero(List<InspirationCategory> categories) {
    return SpellHeroCarousel(
      categories: categories,
      latestCardFor: _latestHeroCardStream,
      onCardTap:
          (card, category) =>
              _handleCardTap(card, category.id, categoryTitle: category.title),
      onControllerReady: _registerController,
      onControllerDisposed: _unregisterController,
    );
  }

  Widget _buildCategorySection(InspirationCategory category) {
    return StreamBuilder<List<InspirationCard>>(
      stream: _cardsStream(category.id),
      builder: (context, snapshot) {
        final cards = snapshot.data ?? [];
        if (cards.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: AppSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        category.title,
                        style: AppText.headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder:
                                (_) => InspirationCategoryFullscreenPage(
                                  category: category,
                                ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 2,
                        ),
                        child: Text(
                          'See all',
                          style: AppText.caption.copyWith(
                            color: AppColors.text2,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              SizedBox(
                height: SpellRowCard.rowHeight,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.edge,
                  ),
                  itemCount: cards.length,
                  separatorBuilder:
                      (_, __) => const SizedBox(width: AppSpace.s3),
                  itemBuilder: (context, index) {
                    final card = cards[index];
                    return SpellRowCard(
                      card: card,
                      onTap:
                          () => _handleCardTap(
                            card,
                            category.id,
                            categoryTitle: category.title,
                          ),
                      onControllerReady: _registerController,
                      onControllerDisposed: _unregisterController,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Loading: surface-1 placeholders in the final shapes.
class _SpellsSkeleton extends StatelessWidget {
  const _SpellsSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(height: SpellHeroCard.height),
          for (var s = 0; s < 2; s++) ...[
            const SizedBox(height: AppSpace.s8),
            const SkeletonBox(width: 120, height: 22, radius: AppRadius.sm),
            const SizedBox(height: AppSpace.s3),
            const Row(
              children: [
                SkeletonBox(
                  width: SpellRowCard.rowWidth,
                  height: SpellRowCard.rowHeight,
                  radius: AppRadius.thumb,
                ),
                SizedBox(width: AppSpace.s3),
                SkeletonBox(
                  width: SpellRowCard.rowWidth,
                  height: SpellRowCard.rowHeight,
                  radius: AppRadius.thumb,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SpellsMessage extends StatelessWidget {
  const _SpellsMessage({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.edge,
        AppSpace.s12,
        AppSpace.edge,
        0,
      ),
      child: Column(
        children: [
          const Icon(
            PhosphorIconsRegular.magicWand,
            size: 40,
            color: AppColors.text3,
          ),
          const SizedBox(height: AppSpace.s4),
          Text(title, style: AppText.headline, textAlign: TextAlign.center),
          const SizedBox(height: AppSpace.s1),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.text2),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpace.s5),
            UnreelButton.secondary(
              label: actionLabel!,
              expand: false,
              size: UnreelButtonSize.compact,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
