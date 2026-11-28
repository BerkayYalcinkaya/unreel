import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/inspiration_model.dart';
import '../../../core/utils/media_source.dart';
import '../../../core/utils/media_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../create/data/generation_job_manager.dart';
import '../../create/providers/coin_provider.dart';
import '../../create/widgets/coin_gate.dart';
import '../widgets/photo_upload_modal.dart';

/// Full-screen spell preview: the looping preview video with on-video
/// chrome over scrims and the primary "Cast this spell · cost". Casting opens
/// the photo picker sheet; once the reel starts, this page closes.
class SpellPreviewPage extends ConsumerStatefulWidget {
  const SpellPreviewPage({
    super.key,
    required this.card,
    required this.categoryId,
    this.categoryTitle,
    this.existingController,
  });

  final InspirationCard card;
  final String categoryId;
  final String? categoryTitle;

  /// A controller already playing this preview (owned by the card widget).
  final VideoPlayerController? existingController;

  @override
  ConsumerState<SpellPreviewPage> createState() => _SpellPreviewPageState();
}

class _SpellPreviewPageState extends ConsumerState<SpellPreviewPage> {
  final GenerationJobManager _generationManager = GenerationJobManager();
  VideoPlayerController? _ownedController;
  bool _ownedReady = false;

  String? get _videoUrl => getPreviewVideoUrl(widget.card);
  String? get _thumbUrl =>
      isVideoUrl(widget.card.thumbnailUrl) ? null : widget.card.thumbnailUrl;

  VideoPlayerController? get _controller {
    final existing = widget.existingController;
    if (existing != null && existing.value.isInitialized) return existing;
    return _ownedController;
  }

  bool get _videoReady {
    final existing = widget.existingController;
    if (existing != null && existing.value.isInitialized) return true;
    return _ownedReady;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingController;
    if (existing != null && existing.value.isInitialized) {
      existing.play();
    } else if (_videoUrl != null) {
      _initOwned(_videoUrl!);
    }
  }

  Future<void> _initOwned(String url) async {
    try {
      final controller = videoControllerFor(url);
      _ownedController = controller;
      await controller.initialize();
      if (!mounted) {
        controller.dispose();
        _ownedController = null;
        return;
      }
      controller
        ..setLooping(true)
        ..setVolume(0)
        ..play();
      setState(() => _ownedReady = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    // Only dispose what this page created; the card owns existingController.
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _cast() async {
    if (_generationManager.isBusy) {
      showToast(
        context,
        'One reel at a time. This one is almost here.',
        icon: PhosphorIconsFill.hourglassMedium,
      );
      return;
    }

    const cost = AppConstants.spellCoins;
    final coins = await ref.read(coinBalanceProvider.future);
    if (!mounted) return;
    if (coins < cost) {
      await handleShortOnCoins(
        context,
        isPlus: ref.read(isProProvider),
        cost: cost,
        balance: coins,
      );
      return;
    }

    final started = await showUnreelSheet<bool>(
      context: context,
      builder:
          (_) => PhotoUploadModal(
            card: widget.card,
            categoryId: widget.categoryId,
            videoUrl: _videoUrl,
            thumbnailUrl: _thumbUrl,
            existingController: _controller,
          ),
    );
    if (started == true && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final controller = _controller;
    final showVideo = controller != null && _videoReady;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_thumbUrl != null)
            MediaImage(
              imageUrl: _thumbUrl!,
              fit: BoxFit.cover,
              placeholder:
                  (_, __) => const ColoredBox(color: AppColors.surface1),
              errorWidget:
                  (_, __, ___) => const ColoredBox(color: AppColors.surface1),
            )
          else
            const ColoredBox(color: AppColors.surface1),
          AnimatedOpacity(
            opacity: showVideo ? 1 : 0,
            duration: AppDuration.float,
            curve: AppCurves.float,
            child:
                showVideo
                    ? FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: controller.value.size.width,
                        height: controller.value.size.height,
                        child: VideoPlayer(controller),
                      ),
                    )
                    : const SizedBox.shrink(),
          ),
          // Top scrim + close.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 160,
            child: const DecoratedBox(
              decoration: BoxDecoration(gradient: AppEffects.scrimTop),
            ),
          ),
          Positioned(
            top: padding.top + 4,
            left: 8,
            child: UnreelIconButton(
              icon: PhosphorIconsRegular.caretLeft,
              semanticLabel: 'Back',
              color: AppColors.onVideo,
              shadows: AppEffects.videoIconShadow,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          // Bottom scrim + title + cast.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 430,
            child: const DecoratedBox(
              decoration: BoxDecoration(gradient: AppEffects.scrimBottom),
            ),
          ),
          Positioned(
            left: AppSpace.edge,
            right: AppSpace.edge,
            bottom:
                (padding.bottom > 0 ? padding.bottom : AppSpace.s4) +
                AppSpace.s2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.categoryTitle != null &&
                    widget.categoryTitle!.isNotEmpty)
                  Text(
                    widget.categoryTitle!,
                    style: AppText.caption.copyWith(color: AppColors.apricot),
                  ),
                const SizedBox(height: 2),
                Text(
                  widget.card.title,
                  style: AppText.display.copyWith(
                    color: AppColors.onVideo,
                    shadows: AppText.videoTextShadow,
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  'Add one photo and we turn it into a reel like this.',
                  style: AppText.body.copyWith(
                    color: AppColors.onVideo.withValues(alpha: 0.86),
                    shadows: AppText.videoTextShadow,
                  ),
                ),
                const SizedBox(height: AppSpace.s5),
                UnreelButton.primary(
                  label: 'Cast this spell',
                  cost: AppConstants.spellCoins,
                  onPressed: _cast,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
