import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../pages/community_guidelines_page.dart';

/// Shared building blocks for the sign-in, sign-up and setup screens.

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Basic email shape check used by every auth form.
bool isValidEmail(String value) => _emailPattern.hasMatch(value.trim());

/// Opens a legal page in the browser; tells the user plainly if it fails.
Future<void> openLegalUrl(BuildContext context, String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    if (!context.mounted) return;
    showToast(
      context,
      "That page didn't open. Try again in a moment.",
      tone: ToastTone.error,
    );
  }
}

/// Kit text field for auth forms: surface-1 fill, field radius, line border
/// and apricot focus come from the theme. Errors show inline in danger.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.prefixText,
    this.obscureText = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.onChanged,
    this.validator,
    this.errorText,
    this.helperText,
    this.maxLines = 1,
    this.maxLength,
    this.showCounter = false,
    this.autocorrect = true,
    this.textCapitalization = TextCapitalization.none,
    this.suffix,
    this.enabled = true,
    this.borderColor,
  });

  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final String? prefixText;
  final bool obscureText;

  /// When set, shows an eye / eye-slash toggle.
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final VoidCallback? onSubmitted;
  final ValueChanged<String>? onChanged;

  /// Form validation (uses TextFormField when set).
  final String? Function(String?)? validator;
  final String? errorText;
  final String? helperText;
  final int maxLines;
  final int? maxLength;
  final bool showCounter;
  final bool autocorrect;
  final TextCapitalization textCapitalization;
  final Widget? suffix;
  final bool enabled;

  /// Overrides the idle border (e.g. success on an available username).
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    Widget? suffixIcon = suffix;
    if (onToggleObscure != null) {
      suffixIcon = UnreelIconButton(
        icon: obscureText
            ? PhosphorIconsRegular.eyeSlash
            : PhosphorIconsRegular.eye,
        size: 20,
        color: AppColors.text3,
        semanticLabel: obscureText ? 'Show password' : 'Hide password',
        onPressed: onToggleObscure,
      );
    }

    OutlineInputBorder? border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide(color: color, width: width),
        );

    final decoration = InputDecoration(
      hintText: label,
      prefixIcon: icon == null
          ? null
          : Icon(icon, size: 20, color: AppColors.text3),
      prefixText: prefixText,
      prefixStyle: AppText.body.copyWith(color: AppColors.text3),
      suffixIcon: suffixIcon,
      errorText: errorText,
      errorMaxLines: 3,
      helperText: helperText,
      helperMaxLines: 3,
      counterText: showCounter ? null : '',
      counterStyle: AppText.micro,
      enabledBorder: borderColor == null ? null : border(borderColor!),
    );

    final style = AppText.body;
    final submitted = onSubmitted == null ? null : (_) => onSubmitted!();

    if (validator != null) {
      return TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        onFieldSubmitted: submitted,
        onChanged: onChanged,
        validator: validator,
        maxLines: maxLines,
        maxLength: maxLength,
        autocorrect: autocorrect,
        enableSuggestions: autocorrect,
        textCapitalization: textCapitalization,
        enabled: enabled,
        onTapOutside: (_) => dismissKeyboard(context),
        style: style,
        cursorColor: AppColors.apricot,
        decoration: decoration,
      );
    }
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onSubmitted: submitted,
      onChanged: onChanged,
      maxLines: maxLines,
      maxLength: maxLength,
      autocorrect: autocorrect,
      enableSuggestions: autocorrect,
      textCapitalization: textCapitalization,
      enabled: enabled,
      onTapOutside: (_) => dismissKeyboard(context),
      style: style,
      cursorColor: AppColors.apricot,
      decoration: decoration,
    );
  }
}

/// Inline form error: a danger icon plus plain words, never color alone.
class AuthFormError extends StatelessWidget {
  const AuthFormError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            PhosphorIconsFill.warningCircle,
            size: 18,
            color: AppColors.danger,
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        Expanded(
          child: Text(
            message,
            style: AppText.caption.copyWith(color: AppColors.danger),
          ),
        ),
      ],
    );
  }
}

/// "Continue with Apple / Google": a secondary pill with a leading mark.
class SocialSignInButton extends StatelessWidget {
  const SocialSignInButton({
    super.key,
    required this.label,
    required this.leading,
    required this.onPressed,
  });

  final String label;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      child: AnimatedOpacity(
        duration: AppDuration.micro,
        opacity: onPressed == null ? 0.45 : 1,
        child: Container(
          height: AppSize.button,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6),
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 22, height: 22, child: Center(child: leading)),
              const SizedBox(width: AppSpace.s3),
              Flexible(
                child: Text(
                  label,
                  style: AppText.buttonLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A hairline divider with a word in the middle ("or").
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, this.label = 'or'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.line)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: Text(label, style: AppText.caption.copyWith(color: AppColors.text3)),
        ),
        const Expanded(child: Divider(color: AppColors.line)),
      ],
    );
  }
}

/// Legal line under the sign-in options: "By continuing, you agree to our
/// Terms, Privacy Policy and Community guidelines." (App Review 1.2.)
class AuthLegalLine extends StatelessWidget {
  const AuthLegalLine({
    super.key,
    this.lead = 'By continuing, you agree to our ',
    this.trail = '.',
    this.textAlign = TextAlign.center,
  });

  final String lead;
  final String trail;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final base = AppText.caption.copyWith(color: AppColors.text3);
    final link = base.copyWith(
      color: AppColors.text2,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.text3,
    );

    Widget linkSpan(String text, VoidCallback onTap) => Semantics(
      link: true,
      child: GestureDetector(
        onTap: onTap,
        child: Text(text, style: link),
      ),
    );

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: lead),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: linkSpan(
              'Terms',
              () => openLegalUrl(context, AppConstants.termsUrl),
            ),
          ),
          const TextSpan(text: ', '),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: linkSpan(
              'Privacy policy',
              () => openLegalUrl(context, AppConstants.privacyUrl),
            ),
          ),
          const TextSpan(text: ' and '),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: linkSpan(
              'Community guidelines',
              () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CommunityGuidelinesPage(),
                ),
              ),
            ),
          ),
          TextSpan(text: trail),
        ],
      ),
      textAlign: textAlign,
    );
  }
}

/// Floats its child in once: fade plus an 8px rise over dur-float with
/// ease-float, after an optional [delay]. Plain fade with Reduce Motion.
class FloatIn extends StatefulWidget {
  const FloatIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.active = true,
  });

  final Widget child;
  final Duration delay;

  /// Replays the entrance each time this flips to true.
  final bool active;

  @override
  State<FloatIn> createState() => _FloatInState();
}

class _FloatInState extends State<FloatIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDuration.float,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: AppCurves.float,
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _play();
  }

  @override
  void didUpdateWidget(covariant FloatIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _controller.value = 0;
      _play();
    }
  }

  Future<void> _play() async {
    if (widget.delay > Duration.zero) {
      await Future<void>.delayed(widget.delay);
    }
    if (mounted && widget.active) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(
            0,
            reduceMotion ? 0 : (1 - _curve.value) * AppCurves.riseOffset,
          ),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Small page-indicator dots: the active one is a 24px apricot pill.
class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        count,
        (i) => AnimatedContainer(
          duration: AppDuration.base,
          curve: AppCurves.float,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == index ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: i == index ? AppColors.apricot : AppColors.lineStrong,
          ),
        ),
      ),
    );
  }
}
