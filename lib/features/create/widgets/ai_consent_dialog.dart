import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/kit.dart';

/// One-time data disclosure before the first reel or spell: what is sent to
/// the AI provider and where its privacy policy lives. Resolves to true when
/// the user agrees.
Future<bool> showAiConsentDialog(
  BuildContext context, {
  bool photo = false,
}) async {
  final message = photo
      ? 'To cast a spell, your photo and the spell prompt are sent to fal.ai, '
            'the AI service we use. Your photo may show your face. Unreel '
            "doesn't keep it; fal.ai handles it under its privacy policy."
      : 'To make your reel, your prompt is sent to fal.ai, the AI service we '
            "use. Unreel doesn't keep this data; fal.ai handles it under its "
            'privacy policy.';

  final result = await showUnreelDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => UnreelDialog(
      icon: PhosphorIconsRegular.info,
      title: photo ? 'Before your first spell' : 'Before your first reel',
      message: message,
      actions: [
        UnreelButton.secondary(
          label: 'Not now',
          size: UnreelButtonSize.dialog,
          inSheet: true,
          onPressed: () => Navigator.pop(ctx, false),
        ),
        UnreelButton.primary(
          label: 'I agree',
          size: UnreelButtonSize.dialog,
          onPressed: () => Navigator.pop(ctx, true),
        ),
      ],
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          try {
            await launchUrl(
              Uri.parse('https://fal.ai/privacy'),
              mode: LaunchMode.externalApplication,
            );
          } catch (_) {}
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            'Read the fal.ai privacy policy',
            style: AppText.label.copyWith(color: AppColors.apricot),
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}
