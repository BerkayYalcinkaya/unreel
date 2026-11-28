import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/services/consent_service.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../../navigation/main_tab_controller.dart';
import '../../../navigation/profile_tab_controller.dart';
import '../data/video_generation_service.dart';
import '../data/generation_job_manager.dart';
import '../../../core/services/purchases_service.dart';
import '../data/discover_templates.dart';
import '../providers/coin_provider.dart';
import '../../live/pages/start_live_page.dart';
import '../widgets/ai_consent_dialog.dart';
import '../widgets/coin_gate.dart';
import '../widgets/model_picker_sheet.dart';
import '../widgets/prompt_field.dart';
import '../widgets/style_picker_sheet.dart';

/// The Unreel screen: describe a reel, pick a style, Unreel it.
class CreatePage extends ConsumerStatefulWidget {
  final String? initialPrompt;

  const CreatePage({super.key, this.initialPrompt});

  @override
  ConsumerState<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends ConsumerState<CreatePage> {
  final TextEditingController _promptController = TextEditingController();
  final VideoGenerationService _videoService = VideoGenerationService();
  final GenerationJobManager _generationManager = GenerationJobManager();
  bool _isCreateLocked = false;
  bool _showAllTemplates = false;

  final String _selectedVisibility = 'public';

  VideoStyle _selectedStyle = AppConstants.videoStyles.first;
  ReelModel _selectedModel = AppConstants.reelModelById('auto');

  /// True while the Auto suggestion is being fetched.
  bool _suggesting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      _promptController.text = widget.initialPrompt!;
    }
    // Generation results (ready / failed) are announced app-wide by
    // MainScreen, so this screen does not show its own failure message.
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _fillSurprisePrompt() {
    final prompts = List<String>.from(AppConstants.samplePrompts);
    prompts.shuffle();
    _promptController.text = prompts.first;
  }

  bool get _isPlus => ref.read(isProProvider);

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final coins = ref.watch(coinBalanceProvider).valueOrNull;
    return Scaffold(
      backgroundColor: AppColors.night,
      body: DismissKeyboard(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(bottom: bottomInset + AppSpace.s6),
            child: ValueListenableBuilder<GenerationJobState>(
              valueListenable: _generationManager.state,
              builder: (context, jobState, _) {
                final busy = jobState.isBusy;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(coins),
                    AnimatedSwitcher(
                      duration: AppDuration.float,
                      switchInCurve: AppCurves.float,
                      switchOutCurve: AppCurves.exit,
                      child: busy
                          ? Padding(
                              key: const ValueKey('unreeling'),
                              padding: const EdgeInsets.fromLTRB(
                                AppSpace.edge,
                                0,
                                AppSpace.edge,
                                AppSpace.s4,
                              ),
                              child: _UnreelingStatus(
                                key: ValueKey(jobState.postId),
                                submitting: jobState.isSubmitting,
                                onTap: () {
                                  MainTabController().openProfile();
                                  ProfileTabController().openDrafts();
                                },
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.edge,
                      ),
                      child: PromptField(
                        controller: _promptController,
                        compact: busy,
                        onSurprise: _fillSurprisePrompt,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.edge,
                      ),
                      // Style and Model share the row equally.
                      child: Row(
                        children: [
                          Expanded(
                            child: UnreelChip(
                              label: isNoStyle(_selectedStyle)
                                  ? 'Style'
                                  : 'Style: ${styleLabel(_selectedStyle)}',
                              icon: PhosphorIconsRegular.palette,
                              caret: true,
                              fill: true,
                              onTap: _openStylePicker,
                            ),
                          ),
                          const SizedBox(width: AppSpace.s2),
                          Expanded(
                            child: UnreelChip(
                              label: 'Model: ${_selectedModel.name}',
                              icon: PhosphorIconsRegular.filmStrip,
                              caret: true,
                              fill: true,
                              onTap: _openModelPicker,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s6),
                    _buildUnreelButton(busy),
                    if (busy) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.edge,
                          ),
                          child: Text(
                            'One reel at a time. This one is almost here.',
                            textAlign: TextAlign.center,
                            style: AppText.caption.copyWith(
                              color: AppColors.text3,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.s8),
                    _buildGoLiveCard(),
                    const SizedBox(height: AppSpace.s8),
                    _buildTryReelSection(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Unreel+ on the far left, coins on the far right (product owner: no
  /// title and no back arrow here; iOS swipe-back still closes a pushed
  /// Unreel screen). Members have no Unreel+ pill, so only the coins show.
  Widget _buildHeader(int? coins) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.edge,
        AppSpace.s3,
        AppSpace.edge,
        AppSpace.s2,
      ),
      child: Row(
        children: [
          if (!ref.watch(isProProvider))
            UnreelPlusBadge(onTap: _onPlusBadgeTap),
          const Spacer(),
          CoinBalance(
            coins: coins,
            showAdd: true,
            onTap: () {
              dismissKeyboard(context);
              openCoinsOrPaywall(context, isPlus: _isPlus);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _onPlusBadgeTap() async {
    dismissKeyboard(context);
    if (_isPlus) {
      showToast(
        context,
        "You're on Unreel+",
        icon: PhosphorIconsFill.checkCircle,
        actionLabel: 'Get coins',
        onAction: () => openCoinShop(context),
      );
      return;
    }
    await PurchasesService.presentPaywall(context);
  }

  Widget _buildUnreelButton(bool busy) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
      child: busy || _isCreateLocked
          // No price here: Auto can't know it yet, and every reel is
          // approved (model, length, price) in a sheet before coins move.
          ? UnreelButton.wait(
              label: 'Unreel it',
              labelSize: 19,
              onPressed: _explainWait,
            )
          : UnreelButton.primary(
              label: 'Unreel it',
              labelSize: 19,
              loading: _suggesting,
              onPressed: _suggesting ? null : _onCreate,
            ),
    );
  }

  void _explainWait() {
    showToast(
      context,
      'One reel at a time. This one is almost here.',
      icon: PhosphorIconsFill.hourglassMedium,
    );
  }

  /// Entry to Endless Live (start a stream that viewers steer).
  Widget _buildGoLiveCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
      child: Pressable(
        semanticLabel: 'Go live',
        onTap: () {
          dismissKeyboard(context);
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const StartLivePage()),
          );
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s4,
            AppSpace.s3,
            AppSpace.s4,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface1,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.surface2,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  PhosphorIconsRegular.broadcast,
                  color: AppColors.moon,
                  size: AppSize.icon,
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text('Go live', style: AppText.label),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'An endless stream your viewers steer',
                      style: AppText.caption.copyWith(color: AppColors.text2),
                    ),
                  ],
                ),
              ),
              const Icon(
                PhosphorIconsRegular.caretRight,
                color: AppColors.text3,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTryReelSection() {
    final templates = _showAllTemplates
        ? kDiscoverTemplates
        : kDiscoverTemplates.take(2).toList();
    final canExpand = kDiscoverTemplates.length > 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
          child: Row(
            children: [
              const Expanded(child: Text('Try a reel', style: AppText.headline)),
              if (canExpand)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      setState(() => _showAllTemplates = !_showAllTemplates),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      _showAllTemplates ? 'Show less' : 'See all',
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
          child: GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpace.s3,
              mainAxisSpacing: AppSpace.s3,
              childAspectRatio: 0.8,
            ),
            itemCount: templates.length,
            itemBuilder: (context, index) =>
                _buildTryReelCard(templates[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildTryReelCard(DiscoverTemplate template) {
    return Pressable(
      semanticLabel: template.title,
      onTap: () => _showTemplateSheet(template),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              template.thumbPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: AppColors.surface1),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: UnreelChip(
                label: 'Use prompt',
                icon: PhosphorIconsRegular.arrowUpRight,
                variant: UnreelChipVariant.tag,
                onTap: () => _usePrompt(template.prompt),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _usePrompt(String prompt) {
    _promptController.text = prompt;
    showToast(
      context,
      'Prompt added',
      detail: 'Tweak it or Unreel it as is.',
      icon: PhosphorIconsFill.pencilSimple,
    );
  }

  void _showTemplateSheet(DiscoverTemplate template) {
    showUnreelSheet<void>(
      context: context,
      builder: (context) => _TryReelSheet(
        title: template.title,
        prompt: template.prompt,
        videoPath: template.videoPath,
        onUsePrompt: (p) => _promptController.text = p,
      ),
    );
  }

  Future<void> _openStylePicker() async {
    dismissKeyboard(context);
    final picked = await showStylePicker(context, selected: _selectedStyle);
    if (picked != null && mounted) setState(() => _selectedStyle = picked);
  }

  Future<void> _openModelPicker() async {
    dismissKeyboard(context);
    final picked = await showModelPicker(context, selected: _selectedModel);
    if (picked != null && mounted) setState(() => _selectedModel = picked);
  }

  /// Approval before coins move. Auto: fetch the fal LLM suggestion first.
  /// The sheet lets the user pick a length (price follows) or change the
  /// model. Returns null if the user backs out.
  Future<ReelApproval?> _approve(String prompt) async {
    var model = _selectedModel;
    String? reason;

    if (model.id == 'auto') {
      setState(() => _suggesting = true);
      AutoSuggestion? suggestion;
      try {
        suggestion = await _videoService.recommendModel(prompt);
      } catch (_) {
        suggestion = null;
      } finally {
        if (mounted) setState(() => _suggesting = false);
      }
      if (!mounted) return null;
      if (suggestion == null) {
        final picked = await showModelPicker(
          context,
          selected: AppConstants.reelModelById('h3-max'),
        );
        if (picked == null || picked.id == 'auto' || !mounted) return null;
        model = picked;
      } else {
        model = suggestion.model;
        reason = suggestion.reason;
      }
    }

    while (mounted) {
      final approval = await showReelApproval(
        context,
        model: model,
        reason: reason,
      );
      if (approval == null || !mounted) return null;
      if (!approval.pickAnother) return approval;
      final other = await showModelPicker(context, selected: model);
      if (other == null || !mounted) return null;
      if (other.id != 'auto') {
        model = other;
        reason = null;
      }
    }
    return null;
  }

  Future<void> _onCreate() async {
    dismissKeyboard(context);
    if (_generationManager.isBusy || _isCreateLocked) {
      if (!mounted) return;
      _explainWait();
      return;
    }

    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      showToast(
        context,
        'Describe your reel first',
        detail: 'Or tap Surprise me for an idea.',
        icon: PhosphorIconsFill.pencilSimple,
      );
      return;
    }

    // AI consent check (one-time)
    if (!await ConsentService.hasAiConsent()) {
      if (!mounted) return;
      final agreed = await showAiConsentDialog(context);
      if (!agreed) {
        if (mounted) setState(() => _isCreateLocked = false);
        return;
      }
      await ConsentService.setAiConsent();
    }

    String finalPrompt = prompt;
    if (_selectedStyle.promptModifier != null) {
      finalPrompt = '$prompt, ${_selectedStyle.promptModifier}';
    }

    // Approve model, length and price (Auto asks the fal LLM first).
    final approval = await _approve(finalPrompt);
    if (approval == null || !mounted) return;
    final model = approval.model;

    // Coin check. Short on coins: Unreel+ members get the coin shop, everyone
    // else the Unreel+ paywall.
    final coins = await ref.read(coinBalanceProvider.future);
    if (!mounted) return;
    final requiredCoins = approval.coins;
    if (coins < requiredCoins) {
      await handleShortOnCoins(
        context,
        isPlus: _isPlus,
        cost: requiredCoins,
        balance: coins,
      );
      return;
    }

    setState(() => _isCreateLocked = true);

    try {
      final outcome = await _generationManager.submitAndTrack(
        () => _videoService.generateVideo(
          modelId: model.id,
          seconds: approval.seconds,
          prompt: finalPrompt,
          visibility: _selectedVisibility,
        ),
      );

      if (!mounted) return;

      if (outcome == SubmitAndTrackResult.rejectedBusy) {
        _explainWait();
        return;
      }

      // A failure event is announced by MainScreen.
      if (outcome == SubmitAndTrackResult.failed) return;

      ref.invalidate(coinBalanceProvider);
      _promptController.clear();

      showToast(
        context,
        "We'll ping you when it's ready",
        detail: 'Feel free to keep exploring.',
        actionLabel: 'Got it',
        onAction: () {},
      );
    } catch (e) {
      if (!mounted) return;
      showToast(
        context,
        'That reel got tangled. Try again?',
        tone: ToastTone.error,
      );
    } finally {
      if (mounted) setState(() => _isCreateLocked = false);
    }
  }
}

/// The UnreelingCard with a soft, time-based progress estimate and a status
/// line from the film pool.
class _UnreelingStatus extends StatelessWidget {
  const _UnreelingStatus({
    super.key,
    required this.submitting,
    required this.onTap,
  });

  final bool submitting;
  final VoidCallback onTap;

  static String _statusFor(double progress) {
    if (progress < 0.35) return 'Setting the scene. About 1 min.';
    if (progress < 0.8) return 'Rolling the film. About 1 min.';
    return 'Almost there.';
  }

  @override
  Widget build(BuildContext context) {
    if (submitting) {
      return UnreelingCard(
        status: 'Setting the scene. About 1 min.',
        progress: 0.06,
        onTap: onTap,
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.06, end: 0.92),
      duration: const Duration(seconds: 90),
      builder: (context, value, _) => UnreelingCard(
        status: _statusFor(value),
        progress: value,
        onTap: onTap,
      ),
    );
  }
}

// ─────────────────────────────── Try a reel sheet ──────────────────────────

class _TryReelSheet extends StatefulWidget {
  final String title;
  final String prompt;
  final String? videoPath;
  final void Function(String) onUsePrompt;

  const _TryReelSheet({
    required this.title,
    required this.prompt,
    required this.videoPath,
    required this.onUsePrompt,
  });

  @override
  State<_TryReelSheet> createState() => _TryReelSheetState();
}

class _TryReelSheetState extends State<_TryReelSheet> {
  VideoPlayerController? _controller;
  bool _isReady = false;
  bool _promptCopied = false;
  Timer? _copiedResetTimer;

  @override
  void initState() {
    super.initState();
    if (widget.videoPath != null) {
      _controller = VideoPlayerController.asset(widget.videoPath!)
        ..initialize().then((_) {
          if (mounted) {
            setState(() => _isReady = true);
            _controller!.setLooping(true);
            _controller!.play();
          }
        });
    }
  }

  @override
  void dispose() {
    _copiedResetTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _copyPrompt() {
    Clipboard.setData(ClipboardData(text: widget.prompt));
    _copiedResetTimer?.cancel();
    setState(() => _promptCopied = true);
    _copiedResetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _promptCopied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    return UnreelSheet(
      title: widget.title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: SizedBox(
                      height: (screenH * 0.42).clamp(260.0, 380.0),
                      child: _controller != null && _isReady
                          ? _VideoPlayer(controller: _controller!)
                          : const SkeletonBox(color: AppColors.surface3),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Container(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    decoration: BoxDecoration(
                      color: AppColors.surface3,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Prompt',
                          style: AppText.caption.copyWith(
                            color: AppColors.text2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(widget.prompt, style: AppText.body),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          Row(
            children: [
              Expanded(
                child: UnreelButton.secondary(
                  label: _promptCopied ? 'Copied' : 'Copy prompt',
                  icon: _promptCopied
                      ? PhosphorIconsRegular.check
                      : PhosphorIconsRegular.copy,
                  inSheet: true,
                  onPressed: _copyPrompt,
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: UnreelButton.primary(
                  label: 'Use prompt',
                  onPressed: () {
                    widget.onUsePrompt(widget.prompt);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;
  const _VideoPlayer({required this.controller});

  @override
  State<_VideoPlayer> createState() => _VideoPlayerState();
}

class _VideoPlayerState extends State<_VideoPlayer> {
  void _toggle() {
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
    } else {
      widget.controller.play();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: widget.controller.value.size.width,
              height: widget.controller.value.size.height,
              child: VideoPlayer(widget.controller),
            ),
          ),
          if (!widget.controller.value.isPlaying)
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.scrim,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  PhosphorIconsFill.play,
                  color: AppColors.onVideo,
                  size: 30,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
