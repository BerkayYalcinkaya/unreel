import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import 'app_text.dart';
import 'app_tokens.dart';

/// The single Unreel theme, "Lucid night".
class AppTheme {
  AppTheme._();

  static ThemeData get night {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.apricot,
      onPrimary: AppColors.onApricot,
      primaryContainer: AppColors.apricotTint,
      onPrimaryContainer: AppColors.apricot,
      secondary: AppColors.apricot,
      onSecondary: AppColors.onApricot,
      tertiary: AppColors.opalPeach,
      onTertiary: AppColors.onOpal,
      surface: AppColors.night,
      onSurface: AppColors.moon,
      onSurfaceVariant: AppColors.text2,
      surfaceContainerLowest: AppColors.night,
      surfaceContainerLow: AppColors.surface1,
      surfaceContainer: AppColors.surface1,
      surfaceContainerHigh: AppColors.surface2,
      surfaceContainerHighest: AppColors.surface3,
      error: AppColors.danger,
      onError: AppColors.onDanger,
      outline: AppColors.lineStrong,
      outlineVariant: AppColors.line,
      scrim: AppColors.dim,
      shadow: Color(0xFF000000),
    );

    const textTheme = TextTheme(
      displayLarge: AppText.displayXl,
      displayMedium: AppText.display,
      displaySmall: AppText.title,
      headlineLarge: AppText.display,
      headlineMedium: AppText.title,
      headlineSmall: AppText.headline,
      titleLarge: AppText.title,
      titleMedium: AppText.label,
      titleSmall: AppText.caption,
      bodyLarge: AppText.bodyLg,
      bodyMedium: AppText.body,
      bodySmall: AppText.caption,
      labelLarge: AppText.label,
      labelMedium: AppText.caption,
      labelSmall: AppText.micro,
    );

    const pillShape = StadiumBorder();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      fontFamily: AppText.uiFamily,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      primaryColor: AppColors.apricot,
      scaffoldBackgroundColor: AppColors.night,
      canvasColor: AppColors.night,
      cardColor: AppColors.surface1,
      dividerColor: AppColors.line,
      disabledColor: AppColors.text3,
      hintColor: AppColors.text3,
      splashFactory: NoSplash.splashFactory,
      highlightColor: AppColors.line,
      splashColor: Colors.transparent,
      hoverColor: Colors.transparent,
      iconTheme: const IconThemeData(
        color: AppColors.moon,
        size: AppSize.icon,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: UnreelPageTransitionsBuilder(),
          TargetPlatform.android: UnreelPageTransitionsBuilder(),
          TargetPlatform.macOS: UnreelPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.night,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.moon,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppText.headline,
        iconTheme: IconThemeData(color: AppColors.moon, size: AppSize.icon),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface2,
        modalBackgroundColor: AppColors.surface2,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: AppColors.dim,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surface2,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.dim,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
        ),
        titleTextStyle: AppText.title,
        contentTextStyle: TextStyle(
          fontFamily: AppText.uiFamily,
          fontSize: 16,
          height: 22 / 16,
          fontWeight: FontWeight.w400,
          color: AppColors.text2,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface3,
        elevation: 0,
        insetPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        contentTextStyle: AppText.label,
        actionTextColor: AppColors.apricot,
        closeIconColor: AppColors.text2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.apricot,
          foregroundColor: AppColors.onApricot,
          disabledBackgroundColor: AppColors.surface2,
          disabledForegroundColor: AppColors.text3,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(64, AppSize.buttonCompact),
          shape: pillShape,
          textStyle: AppText.label,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.apricot,
          foregroundColor: AppColors.onApricot,
          disabledBackgroundColor: AppColors.surface2,
          disabledForegroundColor: AppColors.text3,
          minimumSize: const Size(64, AppSize.buttonCompact),
          shape: pillShape,
          textStyle: AppText.label,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.moon,
          backgroundColor: AppColors.surface2,
          side: BorderSide.none,
          minimumSize: const Size(64, AppSize.buttonCompact),
          shape: pillShape,
          textStyle: AppText.label,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.apricot,
          textStyle: AppText.label,
          shape: pillShape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.moon,
          minimumSize: const Size(AppSize.touch, AppSize.touch),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface1,
        hintStyle: AppText.body.copyWith(color: AppColors.text3),
        labelStyle: AppText.body.copyWith(color: AppColors.text2),
        floatingLabelStyle: AppText.caption.copyWith(color: AppColors.apricot),
        helperStyle: AppText.caption.copyWith(color: AppColors.text3),
        errorStyle: AppText.caption.copyWith(color: AppColors.danger),
        prefixIconColor: AppColors.text3,
        suffixIconColor: AppColors.text3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s4,
        ),
        border: _fieldBorder(AppColors.line),
        enabledBorder: _fieldBorder(AppColors.line),
        focusedBorder: _fieldBorder(AppColors.apricot, width: 1.5),
        errorBorder: _fieldBorder(AppColors.danger),
        focusedErrorBorder: _fieldBorder(AppColors.danger, width: 1.5),
        disabledBorder: _fieldBorder(AppColors.line),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.apricot,
        selectionColor: AppColors.apricot.withValues(alpha: 0.32),
        selectionHandleColor: AppColors.apricot,
      ),
      cupertinoOverrideTheme: const CupertinoThemeData(
        primaryColor: AppColors.apricot,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.night,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.apricot,
        linearTrackColor: AppColors.surface3,
        circularTrackColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onApricot
              : AppColors.text2,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.apricot
              : AppColors.surface3,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.apricot
              : Colors.transparent,
        ),
        checkColor: WidgetStateProperty.all(AppColors.onApricot),
        side: const BorderSide(color: AppColors.lineStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.apricot
              : AppColors.text3,
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.moon,
        unselectedLabelColor: AppColors.text3,
        labelStyle: AppText.label,
        unselectedLabelStyle: AppText.label,
        indicatorColor: AppColors.apricot,
        dividerColor: AppColors.line,
        indicatorSize: TabBarIndicatorSize.tab,
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.moon,
        textColor: AppColors.moon,
        titleTextStyle: AppText.label,
        subtitleTextStyle: AppText.caption,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.field)),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.surface2,
        surfaceTintColor: Colors.transparent,
        textStyle: AppText.label,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        ),
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: BorderSide(color: color, width: width),
      );

  /// Bottom sheet motion: opens over dur-base with ease-float, closes with
  /// ease-exit.
  static const AnimationStyle sheetAnimation = AnimationStyle(
    duration: AppDuration.base,
    reverseDuration: AppDuration.base,
    curve: AppCurves.float,
    reverseCurve: AppCurves.exit,
  );
}

/// Screen transitions.
///
/// Regular pushes keep the native iOS slide so the interactive edge swipe
/// back keeps working (it needs Cupertino's private gesture detector).
/// Full-screen dialogs (paywall, full-screen flows) float in: a fade plus an
/// 8px rise with ease-float, leaving with ease-exit.
class UnreelPageTransitionsBuilder extends PageTransitionsBuilder {
  const UnreelPageTransitionsBuilder();

  static const CupertinoPageTransitionsBuilder _cupertino =
      CupertinoPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!route.fullscreenDialog) {
      return _cupertino.buildTransitions<T>(
        route,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    return FloatingTransition(animation: animation, child: child);
  }
}

/// Fade plus an 8px rise with ease-float in, ease-exit out.
class FloatingTransition extends StatefulWidget {
  const FloatingTransition({
    super.key,
    required this.animation,
    required this.child,
    this.rise = AppCurves.riseOffset,
  });

  final Animation<double> animation;
  final Widget child;
  final double rise;

  @override
  State<FloatingTransition> createState() => _FloatingTransitionState();
}

class _FloatingTransitionState extends State<FloatingTransition> {
  late CurvedAnimation _curved;

  @override
  void initState() {
    super.initState();
    _curved = _build();
  }

  CurvedAnimation _build() => CurvedAnimation(
    parent: widget.animation,
    curve: AppCurves.float,
    reverseCurve: AppCurves.exit,
  );

  @override
  void didUpdateWidget(covariant FloatingTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _curved.dispose();
      _curved = _build();
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return FadeTransition(
      opacity: _curved,
      child: reduceMotion
          ? widget.child
          : AnimatedBuilder(
              animation: _curved,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, (1 - _curved.value) * widget.rise),
                child: child,
              ),
              child: widget.child,
            ),
    );
  }
}
