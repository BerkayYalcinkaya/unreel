import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:unreel/core/utils/media_source.dart';
import 'package:unreel/core/backend/app_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/inspiration_model.dart';
import '../../../core/services/consent_service.dart';
import '../../../core/widgets/kit.dart';
import '../../create/data/video_generation_service.dart';
import '../../create/data/generation_job_manager.dart';
import '../../create/providers/coin_provider.dart';
import '../../create/widgets/ai_consent_dialog.dart';
import '../../create/widgets/coin_gate.dart';

/// The photo picker for a spell, shown as a kit BottomSheet body
/// (`showUnreelSheet`). Pops with `true` once the reel has been sent off.
class PhotoUploadModal extends ConsumerStatefulWidget {
  final InspirationCard card;
  final String categoryId;
  final String? videoUrl;
  final String? thumbnailUrl;

  /// Kart zaten oynuyorsa, sıfırdan yüklemeden direkt kullanılır.
  final VideoPlayerController? existingController;

  const PhotoUploadModal({
    super.key,
    required this.card,
    required this.categoryId,
    this.videoUrl,
    this.thumbnailUrl,
    this.existingController,
  });

  @override
  ConsumerState<PhotoUploadModal> createState() => _PhotoUploadModalState();
}

class _PhotoUploadModalState extends ConsumerState<PhotoUploadModal> {
  final ImagePicker _picker = ImagePicker();
  final VideoGenerationService _videoService = VideoGenerationService();
  final GenerationJobManager _generationManager = GenerationJobManager();

  File? _selectedImage;
  bool _starting = false;

  void _explainWait() {
    showToast(
      context,
      'One reel at a time. This one is almost here.',
      icon: PhosphorIconsFill.hourglassMedium,
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    // Spells are coin-only now: no Unreel+ requirement to pick a photo.
    try {
      if (source == ImageSource.camera) {
        final isAvailable = _picker.supportsImageSource(ImageSource.camera);
        if (!isAvailable) {
          if (mounted) {
            showToast(
              context,
              "This device doesn't have a camera",
              detail: 'Choose a photo instead.',
              tone: ToastTone.warning,
            );
          }
          return;
        }
      }

      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 90,
        preferredCameraDevice: CameraDevice.front,
      );

      if (image == null) return;

      File resultFile = File(image.path);

      // Front camera returns mirrored image — flip immediately so
      // the preview and the uploaded image are both un-mirrored.
      if (source == ImageSource.camera) {
        final bytes = await resultFile.readAsBytes();
        final decoded = img.decodeImage(bytes);
        if (decoded != null) {
          final flipped = img.flipHorizontal(decoded);
          final flippedBytes = img.encodeJpg(flipped, quality: 90);
          await resultFile.writeAsBytes(flippedBytes, flush: true);
        }
      }

      if (!mounted) return;
      setState(() => _selectedImage = resultFile);
    } on PlatformException catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        showToast(
          context,
          "That photo didn't load",
          detail: 'Try another one?',
          tone: ToastTone.error,
        );
      }
    }
  }

  Future<void> _startGeneration() async {
    if (_selectedImage == null || _starting) return;

    if (_generationManager.isBusy) {
      _explainWait();
      return;
    }

    // Match the server's direct-photo and edited-photo prices.
    final requiredCoins =
        widget.card.nanobananaPrompt.trim().isEmpty
            ? AppConstants.inspirationVideoCredits
            : AppConstants.inspirationEditedVideoCredits;
    final coins = await ref.read(coinBalanceProvider.future);
    if (!mounted) return;
    if (coins < requiredCoins) {
      await handleShortOnCoins(
        context,
        isPlus: ref.read(isProProvider),
        cost: requiredCoins,
        balance: coins,
      );
      return;
    }

    // AI consent check — same gate as the Unreel screen.
    if (!await ConsentService.hasAiConsent()) {
      if (!mounted) return;
      final agreed = await showAiConsentDialog(context, photo: true);
      if (!agreed) return;
      await ConsentService.setAiConsent();
    }
    if (!mounted) return;

    if (_generationManager.isBusy) {
      _explainWait();
      return;
    }

    setState(() => _starting = true);
    // The sheet closes before the reel is sent; toasts go to the app root.
    final rootContext = Navigator.of(context, rootNavigator: true).context;

    try {
      await AppAuth.instance.currentUser?.getIdToken(true);

      final bytes = await _selectedImage!.readAsBytes();
      final base64Image = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      final card = widget.card;

      if (mounted) Navigator.of(context).pop(true);

      final outcome = await _generationManager.submitAndTrack(
        () => _videoService.generateInspirationVideo(
          card: card,
          categoryId: widget.categoryId,
          imageBase64: base64Image,
        ),
      );

      if (!rootContext.mounted) return;
      if (outcome == SubmitAndTrackResult.rejectedBusy) {
        showToast(
          rootContext,
          'One reel at a time. This one is almost here.',
          icon: PhosphorIconsFill.hourglassMedium,
        );
      } else if (outcome == SubmitAndTrackResult.submitted) {
        showToast(
          rootContext,
          "We'll ping you when it's ready",
          detail: 'Feel free to keep exploring.',
          actionLabel: 'Got it',
          onAction: () {},
        );
      }
      // A failed submit is announced app-wide by MainScreen.
    } catch (e) {
      if (!rootContext.mounted) return;
      showToast(
        rootContext,
        'That reel got tangled. Try again?',
        tone: ToastTone.error,
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final hasPhoto = _selectedImage != null;
    final requiredCoins =
        widget.card.nanobananaPrompt.trim().isEmpty
            ? AppConstants.inspirationVideoCredits
            : AppConstants.inspirationEditedVideoCredits;

    return UnreelSheet(
      title: 'Pick a photo',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SpellSummary(
                    title: widget.card.title,
                    videoUrl: widget.videoUrl,
                    thumbnailUrl: widget.thumbnailUrl,
                    existingController: widget.existingController,
                  ),
                  const SizedBox(height: AppSpace.s4),
                  if (hasPhoto) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: Image.file(
                        _selectedImage!,
                        height: (size.height * 0.3).clamp(200.0, 300.0),
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Row(
                      children: [
                        UnreelChip(
                          label: 'Retake',
                          icon: PhosphorIconsRegular.camera,
                          inSheet: true,
                          onTap: () => _pickImage(ImageSource.camera),
                        ),
                        const SizedBox(width: AppSpace.s2),
                        UnreelChip(
                          label: 'Change photo',
                          icon: PhosphorIconsRegular.images,
                          inSheet: true,
                          onTap: () => _pickImage(ImageSource.gallery),
                        ),
                      ],
                    ),
                  ] else ...[
                    _PhotoOption(
                      icon: PhosphorIconsRegular.camera,
                      title: 'Take a selfie',
                      subtitle: 'Best with your face in soft light',
                      onTap: () => _pickImage(ImageSource.camera),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    _PhotoOption(
                      icon: PhosphorIconsRegular.images,
                      title: 'Choose a photo',
                      subtitle: 'Any photo from your library',
                      onTap: () => _pickImage(ImageSource.gallery),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (hasPhoto) ...[
            const SizedBox(height: AppSpace.s6),
            UnreelButton.primary(
              label: 'Cast this spell',
              cost: requiredCoins,
              loading: _starting,
              onPressed: _startGeneration,
            ),
          ],
        ],
      ),
    );
  }
}

/// A 56×76 preview of the spell next to its name.
class _SpellSummary extends StatelessWidget {
  const _SpellSummary({
    required this.title,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.existingController,
  });

  final String title;
  final String? videoUrl;
  final String? thumbnailUrl;
  final VideoPlayerController? existingController;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.surface3,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 56,
              height: 76,
              child:
                  videoUrl != null
                      ? _PreviewVideo(
                        videoUrl: videoUrl!,
                        thumbnailUrl: thumbnailUrl,
                        existingController: existingController,
                      )
                      : thumbnailUrl != null
                      ? MediaImage(imageUrl: thumbnailUrl!, fit: BoxFit.cover)
                      : const ColoredBox(color: AppColors.surface2),
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Spell',
                  style: AppText.caption.copyWith(color: AppColors.text2),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoOption extends StatelessWidget {
  const _PhotoOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface3,
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.apricotTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.apricot, size: AppSize.icon),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.label),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppText.caption.copyWith(color: AppColors.text2),
                  ),
                ],
              ),
            ),
            const Icon(
              PhosphorIconsRegular.caretRight,
              color: AppColors.text2,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewVideo extends StatefulWidget {
  final String videoUrl;
  final String? thumbnailUrl;
  final VideoPlayerController? existingController;

  const _PreviewVideo({
    required this.videoUrl,
    this.thumbnailUrl,
    this.existingController,
  });

  @override
  State<_PreviewVideo> createState() => _PreviewVideoState();
}

class _PreviewVideoState extends State<_PreviewVideo> {
  /// Sadece BİZ oluşturduksak dispose ederiz.
  VideoPlayerController? _ownedController;
  bool _ownedInitialized = false;

  VideoPlayerController? get _activeController =>
      widget.existingController ?? _ownedController;

  bool get _isReady {
    final c = _activeController;
    if (c == null) return false;
    if (widget.existingController != null) return c.value.isInitialized;
    return _ownedInitialized;
  }

  @override
  void initState() {
    super.initState();
    if (widget.existingController != null &&
        widget.existingController!.value.isInitialized) {
      // Hazır controller var — anında göster, play garantile
      widget.existingController!.play();
    } else if (widget.existingController == null) {
      _initializeOwned();
    }
  }

  @override
  void dispose() {
    // Sadece kendi oluşturduğumuzu dispose ederiz;
    // existingController'ın sahibi kart widget'ıdır.
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _initializeOwned() async {
    try {
      final controller = videoControllerFor(widget.videoUrl);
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
      setState(() => _ownedInitialized = true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final controller = _activeController;
    final showVideo = _isReady && controller != null;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.thumbnailUrl != null)
          MediaImage(
            imageUrl: widget.thumbnailUrl!,
            fit: BoxFit.cover,
            placeholder: (_, __) => const ColoredBox(color: AppColors.surface2),
            errorWidget:
                (_, __, ___) => const ColoredBox(color: AppColors.surface2),
          )
        else
          const ColoredBox(color: AppColors.surface2),
        AnimatedOpacity(
          opacity: showVideo ? 1.0 : 0.0,
          duration: AppDuration.base,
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
      ],
    );
  }
}
