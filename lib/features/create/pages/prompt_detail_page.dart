import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/widgets/kit.dart';

/// A ready-made prompt: preview card, the prompt text and "Use prompt".
class PromptDetailPage extends StatelessWidget {
  final String title;
  final String prompt;
  final List<Color> gradientColors;
  final void Function(String prompt) onUsePrompt;

  const PromptDetailPage({
    super.key,
    required this.title,
    required this.prompt,
    required this.gradientColors,
    required this.onUsePrompt,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SubpageHeader(title: title),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.edge,
                  AppSpace.s2,
                  AppSpace.edge,
                  AppSpace.s6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // TODO(data): no preview frame is passed in; the hero uses
                    // the template's colors until a thumbnail is available.
                    Container(
                      height: 300,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: gradientColors,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Container(
                      padding: const EdgeInsets.all(AppSpace.s4),
                      decoration: BoxDecoration(
                        color: AppColors.surface1,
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
                          Text(prompt, style: AppText.body),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.edge,
                AppSpace.s3,
                AppSpace.edge,
                (bottom > 0 ? bottom : AppSpace.s4) + AppSpace.s2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: UnreelButton.secondary(
                      label: 'Copy prompt',
                      icon: PhosphorIconsRegular.copy,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: prompt));
                        showToast(
                          context,
                          'Prompt copied',
                          tone: ToastTone.success,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(
                    child: UnreelButton.primary(
                      label: 'Use prompt',
                      onPressed: () {
                        onUsePrompt(prompt);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
