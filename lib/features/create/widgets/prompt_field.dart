import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';

/// Kit PromptField: the large card where the user describes a reel.
///
/// surface-1, line border, radius-card, 16 padding, 196px tall (150px while
/// a reel is Unreeling). body-lg text, apricot caret. Bottom row: character
/// counter (only once typing) and the Surprise me chip.
class PromptField extends StatelessWidget {
  const PromptField({
    super.key,
    required this.controller,
    required this.onSurprise,
    this.compact = false,
    this.maxLength = 500,
  });

  final TextEditingController controller;
  final VoidCallback onSurprise;

  /// While a reel is Unreeling: 150px and "Describe your next reel…".
  final bool compact;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDuration.base,
      curve: AppCurves.float,
      height: compact ? AppSize.promptFieldCompact : AppSize.promptField,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s4,
        AppSpace.s3,
        AppSpace.s3,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
              onTapOutside: (_) => dismissKeyboard(context),
              onSubmitted: (_) => dismissKeyboard(context),
              cursorColor: AppColors.apricot,
              style: AppText.bodyLg,
              decoration: InputDecoration(
                hintText: compact
                    ? 'Describe your next reel…'
                    : 'Describe a reel…',
                hintStyle: AppText.bodyLg.copyWith(color: AppColors.text3),
                filled: false,
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              Expanded(
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return Text(
                      '${value.text.characters.length} / $maxLength',
                      style: AppText.caption.copyWith(color: AppColors.text3),
                    );
                  },
                ),
              ),
              UnreelChip(
                label: 'Surprise me',
                icon: PhosphorIconsRegular.shuffle,
                onTap: onSurprise,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
