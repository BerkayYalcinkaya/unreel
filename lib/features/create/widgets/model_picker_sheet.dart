import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/widgets/kit.dart';

/// Result of the approval sheet: Unreel with [model] for [seconds], or the
/// user wants to pick a different model ([pickAnother]).
class ReelApproval {
  final ReelModel model;
  final int seconds;
  final bool pickAnother;

  const ReelApproval.accept(this.model, this.seconds) : pickAnother = false;
  const ReelApproval.pickAnother(this.model)
    : seconds = 0,
      pickAnother = true;

  int get coins => model.coinsFor(seconds);
}

/// Approval before any coins move: the model ([reason] set when Auto picked
/// it), a length choice and the price for that length. Null when dismissed.
Future<ReelApproval?> showReelApproval(
  BuildContext context, {
  required ReelModel model,
  String? reason,
}) {
  return showUnreelSheet<ReelApproval>(
    context: context,
    builder: (_) => _ApprovalSheet(model: model, reason: reason),
  );
}

class _ApprovalSheet extends StatefulWidget {
  const _ApprovalSheet({required this.model, this.reason});

  final ReelModel model;
  final String? reason;

  @override
  State<_ApprovalSheet> createState() => _ApprovalSheetState();
}

class _ApprovalSheetState extends State<_ApprovalSheet> {
  late int _seconds = widget.model.defaultSeconds;

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final coins = model.coinsFor(_seconds);
    final auto = widget.reason != null;

    return UnreelSheet(
      title: auto ? 'Auto picked' : 'Ready to Unreel',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpace.s4),
            decoration: BoxDecoration(
              color: AppColors.apricotTint,
              borderRadius: BorderRadius.circular(AppRadius.field),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        model.name,
                        style: AppText.headline.copyWith(
                          color: AppColors.apricot,
                        ),
                      ),
                    ),
                    if (model.hasAudio) ...[
                      const SizedBox(width: 8),
                      const Icon(
                        PhosphorIconsRegular.speakerHigh,
                        size: 20,
                        color: AppColors.apricot,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  model.tagline,
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
                if (auto) ...[
                  const SizedBox(height: AppSpace.s3),
                  Text(widget.reason!, style: AppText.bodyLg),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s5),
          Text(
            'Length',
            style: AppText.label.copyWith(color: AppColors.text2),
          ),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              for (final s in model.durations) ...[
                if (s != model.durations.first)
                  const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: _LengthOption(
                    seconds: s,
                    coins: model.coinsFor(s),
                    selected: s == _seconds,
                    onTap: () => setState(() => _seconds = s),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          UnreelButton.primary(
            label: 'Unreel it',
            labelSize: 19,
            cost: coins,
            onPressed: () => Navigator.of(
              context,
            ).pop(ReelApproval.accept(model, _seconds)),
          ),
          const SizedBox(height: AppSpace.s2),
          UnreelButton.secondary(
            label: auto ? 'Choose another' : 'Change model',
            inSheet: true,
            onPressed: () =>
                Navigator.of(context).pop(ReelApproval.pickAnother(model)),
          ),
          const SizedBox(height: AppSpace.s3),
          Text(
            'Powered by fal',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: AppColors.text3),
          ),
        ],
      ),
    );
  }
}

/// One length choice: "5 s" over its coin price. Selected = apricot ring.
class _LengthOption extends StatelessWidget {
  const _LengthOption({
    required this.seconds,
    required this.coins,
    required this.selected,
    required this.onTap,
  });

  final int seconds;
  final int coins;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$seconds seconds, ${UnreelFormat.coins(coins)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDuration.micro,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.apricotTint : AppColors.surface3,
            borderRadius: BorderRadius.circular(AppRadius.field),
            border: Border.all(
              color: selected ? AppColors.apricot : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Text(
                '$seconds s',
                style: AppText.headline.copyWith(
                  color: selected ? AppColors.apricot : AppColors.moon,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    PhosphorIconsFill.coins,
                    size: 14,
                    color: AppColors.apricot,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    UnreelFormat.number(coins),
                    style: AppText.caption.copyWith(color: AppColors.text2),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the "Pick a model" BottomSheet listing [AppConstants.reelModels].
/// Selecting a row closes the sheet and resolves to that model.
Future<ReelModel?> showModelPicker(
  BuildContext context, {
  required ReelModel selected,
}) {
  return showUnreelSheet<ReelModel>(
    context: context,
    builder: (_) => _ModelPickerSheet(selected: selected),
  );
}

class _ModelPickerSheet extends StatelessWidget {
  const _ModelPickerSheet({required this.selected});

  final ReelModel selected;

  @override
  Widget build(BuildContext context) {
    const models = AppConstants.reelModels;
    Widget row(ReelModel m) => _ModelRow(
      model: m,
      selected: m.id == selected.id,
      onTap: () => Navigator.of(context).pop(m),
    );
    return UnreelSheet(
      title: 'Pick a model',
      scrollable: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final m in models.where((m) => m.tier == null)) row(m),
          for (final tier in AppConstants.reelModelTiers) ...[
            _TierHeader(tier),
            for (final m in models.where((m) => m.tier == tier)) ...[
              row(m),
              const SizedBox(height: AppSpace.s1),
            ],
          ],
          const SizedBox(height: AppSpace.s3),
          Text(
            'Powered by fal',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: AppColors.text3),
          ),
        ],
      ),
    );
  }
}

/// Section label above a group of models.
class _TierHeader extends StatelessWidget {
  const _TierHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, AppSpace.s4, 14, AppSpace.s1),
      child: Text(
        label,
        style: AppText.caption.copyWith(color: AppColors.text3),
      ),
    );
  }
}

/// One model: name (label), tagline (caption text-2), sound icon when the
/// model makes audio, and its coin price on the right. Selected = apricot-tint.
class _ModelRow extends StatefulWidget {
  const _ModelRow({
    required this.model,
    required this.selected,
    required this.onTap,
  });

  final ReelModel model;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ModelRow> createState() => _ModelRowState();
}

class _ModelRowState extends State<_ModelRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final selected = widget.selected;
    final bg =
        selected
            ? AppColors.apricotTint
            : _pressed
            ? AppColors.surface3
            : Colors.transparent;
    final titleColor = selected ? AppColors.apricot : AppColors.moon;

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${model.name}, ${model.tagline}, ${UnreelFormat.coins(model.coins)}'
          '${model.hasAudio ? ', with sound' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: AppDuration.micro,
          curve: AppCurves.float,
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadius.field),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            model.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label.copyWith(color: titleColor),
                          ),
                        ),
                        if (model.hasAudio) ...[
                          const SizedBox(width: 6),
                          Icon(
                            PhosphorIconsRegular.speakerHigh,
                            size: AppSize.iconChip,
                            color:
                                selected ? AppColors.apricot : AppColors.text2,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      model.tagline,
                      style: AppText.caption.copyWith(color: AppColors.text2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              const Icon(
                PhosphorIconsFill.coins,
                size: 18,
                color: AppColors.apricot,
              ),
              const SizedBox(width: AppSpace.s1),
              Text(UnreelFormat.number(model.coins), style: AppText.label),
            ],
          ),
        ),
      ),
    );
  }
}
