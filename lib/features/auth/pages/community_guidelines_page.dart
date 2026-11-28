import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/widgets/kit.dart';

/// Displays the Community guidelines in-app.
///
/// - Pass [onAccept] to use this as an acceptance gate (shows an "I agree"
///   button, no back navigation).
/// - Omit [onAccept] to use this as a plain, dismissible viewer page
///   (e.g. pushed from a "Community guidelines" link).
class CommunityGuidelinesPage extends StatelessWidget {
  final VoidCallback? onAccept;

  const CommunityGuidelinesPage({super.key, this.onAccept});

  static const List<(IconData, String)> _rules = [
    (PhosphorIconsRegular.prohibit, 'No offensive, illegal or harmful content'),
    (PhosphorIconsRegular.handPalm, 'No harassment or abuse'),
    (PhosphorIconsRegular.flag, 'No spam or misleading content'),
    (
      PhosphorIconsRegular.clock,
      'Content that breaks these rules is removed within 24 hours',
    ),
  ];

  Future<void> _launch(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isGate = onAccept != null;
    final linkStyle = AppText.caption.copyWith(
      color: AppColors.text2,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.text3,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isGate) ...[
          const AppMark(size: 40),
          const SizedBox(height: AppSpace.s5),
        ],
        const Text('Community guidelines', style: AppText.display),
        const SizedBox(height: AppSpace.s2),
        Text(
          'Unreel is for making and sharing reels. Keep it kind and safe.',
          style: AppText.body.copyWith(color: AppColors.text2),
        ),
        const SizedBox(height: AppSpace.s6),
        for (final (icon, rule) in _rules)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s3),
            child: Container(
              padding: const EdgeInsets.all(AppSpace.s3),
              decoration: BoxDecoration(
                color: AppColors.surface1,
                borderRadius: BorderRadius.circular(AppRadius.field),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.apricotTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 20, color: AppColors.apricot),
                  ),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(child: Text(rule, style: AppText.body)),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpace.s3),
        Row(
          children: [
            GestureDetector(
              onTap: () => _launch(AppConstants.termsUrl),
              child: Text('Terms of use', style: linkStyle),
            ),
            Text(
              '  ·  ',
              style: AppText.caption.copyWith(color: AppColors.text3),
            ),
            GestureDetector(
              onTap: () => _launch(AppConstants.privacyUrl),
              child: Text('Privacy policy', style: linkStyle),
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isGate) const SubpageHeader(),
            Expanded(
              child: isGate
                  ? LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.edge,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Center(child: content),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.edge,
                        AppSpace.s2,
                        AppSpace.edge,
                        AppSpace.s8,
                      ),
                      child: content,
                    ),
            ),
            if (isGate)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.edge,
                  AppSpace.s3,
                  AppSpace.edge,
                  AppSpace.s5,
                ),
                child: UnreelButton.primary(
                  label: 'I agree',
                  onPressed: onAccept,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
