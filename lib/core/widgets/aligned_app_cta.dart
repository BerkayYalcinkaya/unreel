import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'pressable.dart';

/// Full-width bottom CTA used by onboarding: the kit's primary block button
/// (apricot pill, on-apricot label, glow-apricot), on the screen edge.
class AlignedAppCta extends StatelessWidget {
  const AlignedAppCta({
    super.key,
    required this.label,
    this.onTap,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.apricot;
    final fg = foregroundColor ?? AppColors.onApricot;
    final enabled = onTap != null;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.edge,
          0,
          AppSpace.edge,
          AppSpace.s3,
        ),
        child: Pressable(
          onTap: onTap,
          semanticLabel: label,
          child: AnimatedOpacity(
            duration: AppDuration.micro,
            opacity: enabled ? 1 : 0.45,
            child: Container(
              width: double.infinity,
              height: AppSize.button,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: enabled && bg == AppColors.apricot
                    ? AppEffects.glowApricot
                    : null,
              ),
              child: Text(label, style: AppText.buttonLabel.copyWith(color: fg)),
            ),
          ),
        ),
      ),
    );
  }
}
