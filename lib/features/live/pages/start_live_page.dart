import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../create/providers/coin_provider.dart';
import '../../create/widgets/coin_gate.dart';
import '../data/live_repository.dart';
import '../widgets/live_widgets.dart';
import 'live_stream_page.dart';

/// "Go live": opening scene + model + coin budget → live time.
class StartLivePage extends ConsumerStatefulWidget {
  const StartLivePage({super.key});

  @override
  ConsumerState<StartLivePage> createState() => _StartLivePageState();
}

class _StartLivePageState extends ConsumerState<StartLivePage> {
  static const int _promptMax = 200;

  final _promptController = TextEditingController();
  final _repo = LiveRepository();
  String _modelId = AppConstants.liveModels.first.id;
  int _budget = AppConstants.liveStartCoinOptions[1];
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _promptController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  LiveModel get _model => AppConstants.liveModelById(_modelId);

  Future<void> _start() async {
    dismissKeyboard(context);
    if (_promptController.text.trim().isEmpty) {
      showToast(
        context,
        'Describe the opening scene first.',
        detail: 'Viewers take it from there.',
        tone: ToastTone.warning,
      );
      return;
    }
    final existing = _repo.myActiveLive();
    if (existing != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LiveStreamPage(liveId: existing.liveId),
        ),
      );
      return;
    }
    final charge = _model.chargeFor(_budget);
    final balance = ref.read(coinBalanceProvider).valueOrNull ?? 0;
    if (balance < charge) {
      await handleShortOnCoins(
        context,
        isPlus: ref.read(isProProvider),
        cost: charge,
        balance: balance,
      );
      return;
    }
    if (!await ensureLiveAiConsent(context)) return;

    setState(() => _starting = true);
    try {
      final liveId = await _repo.startLive(
        modelId: _modelId,
        coins: _budget,
        prompt: _promptController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LiveStreamPage(liveId: liveId)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _starting = false);
      showToast(
        context,
        "Couldn't go live.",
        detail: liveErrorText(e),
        tone: ToastTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final coins = ref.watch(coinBalanceProvider).valueOrNull;
    final isPlus = ref.watch(isProProvider);
    final model = _model;
    final charge = model.chargeFor(_budget);
    final seconds = model.secondsFor(_budget);
    final clips = model.clipsFor(_budget);

    return Scaffold(
      backgroundColor: AppColors.night,
      body: DismissKeyboard(
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 44,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: UnreelIconButton(
                      icon: PhosphorIconsRegular.caretLeft,
                      semanticLabel: 'Back',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ),
              ScreenHeader(
                title: 'Go live',
                actions: [
                  CoinBalance(
                    coins: coins,
                    showAdd: true,
                    onTap: () => openCoinsOrPaywall(context, isPlus: isPlus),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.edge,
                    0,
                    AppSpace.edge,
                    AppSpace.s6,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A live stream your viewers steer. Their prompts '
                        'become the next scene; chat stays free.',
                        style: AppText.body.copyWith(color: AppColors.text2),
                      ),
                      const SizedBox(height: AppSpace.s6),
                      _sectionTitle('Opening scene'),
                      const SizedBox(height: AppSpace.s3),
                      _promptField(),
                      const SizedBox(height: AppSpace.s8),
                      _sectionTitle('Model'),
                      const SizedBox(height: AppSpace.s3),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final m in AppConstants.liveModels) ...[
                              Expanded(child: _modelCard(m)),
                              if (m != AppConstants.liveModels.last)
                                const SizedBox(width: AppSpace.s3),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      _sectionTitle('Budget'),
                      const SizedBox(height: AppSpace.s3),
                      Row(
                        children: [
                          for (final c
                              in AppConstants.liveStartCoinOptions) ...[
                            Expanded(child: _budgetPill(c)),
                            if (c != AppConstants.liveStartCoinOptions.last)
                              const SizedBox(width: AppSpace.s2),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpace.s4),
                      _summary(seconds, clips),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.edge,
                  AppSpace.s2,
                  AppSpace.edge,
                  AppSpace.s3,
                ),
                child: UnreelButton.primary(
                  label: 'Go live',
                  cost: charge,
                  icon: PhosphorIconsRegular.broadcast,
                  loading: _starting,
                  onPressed: _start,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(text, style: AppText.headline);

  Widget _promptField() {
    final length = _promptController.text.characters.length;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _promptController,
            maxLines: 5,
            minLines: 4,
            maxLength: _promptMax,
            style: AppText.bodyLg,
            cursorColor: AppColors.apricot,
            decoration: InputDecoration(
              filled: false,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              counterText: '',
              hintText: 'A neon city at night, rain on the streets…',
              hintStyle: AppText.bodyLg.copyWith(color: AppColors.text3),
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            length == 0 ? ' ' : '$length / $_promptMax',
            style: AppText.caption.copyWith(color: AppColors.text3),
          ),
        ],
      ),
    );
  }

  Widget _modelCard(LiveModel m) {
    final selected = m.id == _modelId;
    return Pressable(
      onTap: () => setState(() => _modelId = m.id),
      semanticLabel: m.name,
      child: AnimatedContainer(
        duration: AppDuration.micro,
        curve: AppCurves.float,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.apricotTint : AppColors.surface1,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: selected ? AppColors.apricot : AppColors.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    m.name,
                    style: AppText.label.copyWith(
                      color: selected ? AppColors.apricot : AppColors.moon,
                    ),
                  ),
                ),
                Icon(
                  m.hasAudio
                      ? PhosphorIconsRegular.speakerHigh
                      : PhosphorIconsRegular.speakerSlash,
                  size: 18,
                  color: selected ? AppColors.apricot : AppColors.text3,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s1),
            Text(
              m.tagline,
              style: AppText.caption.copyWith(color: AppColors.text2),
            ),
            const SizedBox(height: AppSpace.s3),
            Row(
              children: [
                const Icon(
                  PhosphorIconsFill.coins,
                  size: 16,
                  color: AppColors.apricot,
                ),
                const SizedBox(width: AppSpace.s1),
                Flexible(
                  child: Text(
                    '${UnreelFormat.number(m.coinsPerClip)} per '
                    '${AppConstants.liveClipSeconds} s',
                    style: AppText.caption.copyWith(color: AppColors.moon),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _budgetPill(int coins) {
    final selected = coins == _budget;
    return Pressable(
      onTap: () => setState(() => _budget = coins),
      semanticLabel: UnreelFormat.coins(coins),
      child: AnimatedContainer(
        duration: AppDuration.micro,
        curve: AppCurves.float,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.apricotTint : AppColors.surface2,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          UnreelFormat.number(coins),
          style: AppText.label.copyWith(
            color: selected ? AppColors.apricot : AppColors.moon,
          ),
        ),
      ),
    );
  }

  Widget _summary(int seconds, int clips) {
    final model = _model;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                PhosphorIconsRegular.timer,
                color: AppColors.moon,
                size: AppSize.icon,
              ),
              const SizedBox(width: AppSpace.s2),
              Text(
                formatLiveDuration(Duration(seconds: seconds)),
                style: AppText.title.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Flexible(
                child: Text(
                  'live time · ${UnreelFormat.number(clips)} '
                  '${clips == 1 ? 'clip' : 'clips'}',
                  style: AppText.caption.copyWith(color: AppColors.text2),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            'Viewers keep it going: every prompt adds '
            '${AppConstants.liveClipSeconds} s for '
            '${UnreelFormat.coins(model.coinsPerClip)}.',
            style: AppText.caption.copyWith(color: AppColors.text2),
          ),
        ],
      ),
    );
  }
}
