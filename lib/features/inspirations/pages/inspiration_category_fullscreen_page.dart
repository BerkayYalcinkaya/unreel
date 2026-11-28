import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../core/models/inspiration_model.dart';
import '../../../core/utils/media_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../create/data/generation_job_manager.dart';
import '../data/inspirations_repository.dart';
import '../widgets/spell_card.dart';
import 'spell_preview_page.dart';

/// "See all" for one spell category: a 2-column grid of SpellCards.
class InspirationCategoryFullscreenPage extends StatefulWidget {
  final InspirationCategory category;

  const InspirationCategoryFullscreenPage({super.key, required this.category});

  @override
  State<InspirationCategoryFullscreenPage> createState() =>
      _InspirationCategoryFullscreenPageState();
}

class _InspirationCategoryFullscreenPageState
    extends State<InspirationCategoryFullscreenPage> {
  final InspirationsRepository _repository = InspirationsRepository();
  final GenerationJobManager _generationManager = GenerationJobManager();
  final Map<String, VideoPlayerController> _controllerRegistry = {};
  late final Stream<List<InspirationCard>> _cardsStream = _repository
      .streamCards(widget.category.id);

  void _registerController(String url, VideoPlayerController ctrl) {
    _controllerRegistry[url] = ctrl;
  }

  void _unregisterController(String url) {
    _controllerRegistry.remove(url);
  }

  void _openSpell(InspirationCard card) {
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
              categoryId: widget.category.id,
              categoryTitle: widget.category.title,
              existingController: existingController,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SubpageHeader(title: widget.category.title),
            Expanded(
              child: StreamBuilder<List<InspirationCard>>(
                stream: _cardsStream,
                builder: (context, snapshot) {
                  final waiting =
                      snapshot.connectionState == ConnectionState.waiting;
                  final cards = snapshot.data ?? [];

                  if (!waiting && cards.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.edge,
                        AppSpace.s12,
                        AppSpace.edge,
                        0,
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'No spells here yet.',
                            style: AppText.headline,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpace.s1),
                          Text(
                            'New ones land here soon.',
                            textAlign: TextAlign.center,
                            style: AppText.body.copyWith(
                              color: AppColors.text2,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return GridView.builder(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.edge,
                      AppSpace.s2,
                      AppSpace.edge,
                      bottomInset + AppSpace.s6,
                    ),
                    physics:
                        waiting ? const NeverScrollableScrollPhysics() : null,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: AppSpace.s3,
                          mainAxisSpacing: AppSpace.s3,
                          childAspectRatio:
                              SpellRowCard.rowWidth / SpellRowCard.rowHeight,
                        ),
                    itemCount: waiting ? 4 : cards.length,
                    itemBuilder: (context, index) {
                      if (waiting) {
                        return const SkeletonBox(radius: AppRadius.thumb);
                      }
                      final card = cards[index];
                      return SpellRowCard(
                        card: card,
                        width: null,
                        height: null,
                        onTap: () => _openSpell(card),
                        onControllerReady: _registerController,
                        onControllerDisposed: _unregisterController,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
