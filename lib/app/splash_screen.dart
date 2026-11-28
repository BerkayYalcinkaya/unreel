import 'package:flutter/material.dart';

import '../core/config/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/app_logo.dart';

/// Launch screen: the wordmark floats in on night. No spinner.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).height < 750;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppDuration.float,
          curve: AppCurves.float,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, (1 - t) * AppCurves.riseOffset),
              child: child,
            ),
          ),
          child: AppLogo(size: isCompact ? 36 : 44),
        ),
      ),
    );
  }
}
