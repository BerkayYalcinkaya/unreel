import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/widgets/kit.dart';

/// What the user chose in the Auto suggestion pop-up.
enum AutoSuggestionChoice { accept, pickAnother }

/// The Auto suggestion pop-up: the model the fal LLM picked, its price and
/// why. Resolves to accept / pickAnother, or null when dismissed.
Future<AutoSuggestionChoice?> showAutoSuggestion(
  BuildContext context, {
  required ReelModel model,
  required String reason,
}) {
  return showUnreelSheet<AutoSuggestionChoice>(
    context: context,
    builder: (_) => _AutoSuggestionSheet(model: model, reason: reason),
  );
}

class _AutoSuggestionSheet extends StatelessWidget {
  const _AutoSuggestionSheet({required this.model, required this.reason});

  final ReelModel model;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return UnreelSheet(
      title: 'Auto picked',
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
                    const Spacer(),
                    const Icon(
                      PhosphorIconsFill.coins,
                      size: 20,
                      color: AppColors.apricot,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      UnreelFormat.number(model.coins),
                      style: AppText.headline,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  model.tagline,
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
                const SizedBox(height: AppSpace.s3),
                Text(reason, style: AppText.bodyLg),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s5),
          UnreelButton.primary(
            label: 'Unreel with ${model.name}',
            cost: model.coins,
            onPressed: () =>
                Navigator.of(context).pop(AutoSuggestionChoice.accept),
          ),
          const SizedBox(height: AppSpace.s2),
          UnreelButton.secondary(
            label: 'Choose another',
            inSheet: true,
            onPressed: () =>
                Navigator.of(context).pop(AutoSuggestionChoice.pickAnother),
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
