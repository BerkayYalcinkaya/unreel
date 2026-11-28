import 'dart:async';

import 'package:unreel/core/backend/app_auth.dart';
import 'package:unreel/core/backend/backend.dart';
import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/models/user_model.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../data/auth_events_repository.dart';
import '../data/auth_repository.dart';
import '../../profile/data/user_repository.dart';
import '../widgets/auth_kit.dart';
import '../widgets/google_logo_painter.dart';
import '../widgets/reset_password_dialog.dart';
import 'feature_tour_page.dart';
import 'signup_page.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  final _authRepository = AuthRepository();
  final _userRepository = UserRepository();
  final _authEventsRepository = AuthEventsRepository();
  bool _isLoading = false;
  String? _emailError;
  String? _passwordError;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_clearErrorsOnEdit);
    _passwordController.addListener(_clearErrorsOnEdit);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearErrorsOnEdit() {
    if (_emailError != null || _passwordError != null || _formError != null) {
      setState(() {
        _emailError = null;
        _passwordError = null;
        _formError = null;
      });
    }
  }

  /// Emulator builds only: signs in the seeded test account and plays the
  /// feature tour on top of the app, so a demo can start in one tap.
  Future<void> _devSignIn() async {
    dismissKeyboard(context);
    final nav = Navigator.of(context, rootNavigator: true);
    setState(() => _isLoading = true);
    try {
      await Backend.devSignIn();
      unawaited(
        nav.push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => FeatureTourPage(onComplete: () => nav.pop()),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showToast(
        context,
        "Dev sign in didn't work",
        detail:
            Backend.useEmulator
                ? 'Start the emulators and run npm run seed:emulator first.'
                : 'Check DEV_LOGIN in env.json.',
        tone: ToastTone.error,
      );
    }
  }

  Future<void> _handleLogin() async {
    dismissKeyboard(context);
    // Email only: username sign-in is gone on the backend.
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    String? emailErr;
    String? passwordErr;
    if (email.isEmpty) {
      emailErr = 'Enter your email';
    } else if (!isValidEmail(email)) {
      emailErr = 'Enter a valid email';
    }
    if (password.isEmpty) {
      passwordErr = 'Enter your password';
    }
    if (emailErr != null || passwordErr != null) {
      setState(() {
        _emailError = emailErr;
        _passwordError = passwordErr;
        _formError = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _emailError = null;
      _passwordError = null;
      _formError = null;
    });

    unawaited(
      _authEventsRepository.logSignInAttempted(
        provider: AuthProviderId.password,
      ),
    );

    try {
      final cred = await _authRepository.signInWithEmail(
        email: email,
        password: password,
      );
      unawaited(
        _authEventsRepository.logSignInSucceeded(
          provider: AuthProviderId.password,
          uid: cred?.user?.uid,
        ),
      );
      // AuthWrapper listens to authStateChanges and will route us from here.
      // It also refreshes lastLoginAt if a user doc already exists.
    } catch (e) {
      final friendly = _friendlyAuthError(e.toString());
      unawaited(
        _authEventsRepository.logSignInFailed(
          provider: AuthProviderId.password,
          errorMessage: e.toString(),
        ),
      );
      if (mounted) {
        setState(() => _formError = friendly);
      }
      _showError(friendly);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    dismissKeyboard(context);
    setState(() => _isLoading = true);
    unawaited(
      _authEventsRepository.logSignInAttempted(provider: AuthProviderId.google),
    );
    try {
      final cred = await _authRepository.signInWithGoogle();
      unawaited(
        _authEventsRepository.logSignInSucceeded(
          provider: AuthProviderId.google,
          uid: cred?.user?.uid,
        ),
      );
      // AuthWrapper takes over. No user-doc work here.
    } catch (e) {
      unawaited(
        _authEventsRepository.logSignInFailed(
          provider: AuthProviderId.google,
          errorMessage: e.toString(),
        ),
      );
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAppleSignIn() async {
    dismissKeyboard(context);
    setState(() => _isLoading = true);
    unawaited(
      _authEventsRepository.logSignInAttempted(provider: AuthProviderId.apple),
    );
    try {
      final cred = await _authRepository.signInWithApple();
      if (cred == null) {
        // User canceled the Apple sheet (or Apple returned no credential).
        unawaited(
          _authEventsRepository.logSignInCancelled(
            provider: AuthProviderId.apple,
          ),
        );
        return;
      }
      unawaited(
        _authEventsRepository.logSignInSucceeded(
          provider: AuthProviderId.apple,
          uid: cred.user?.uid,
        ),
      );
      // AuthWrapper takes over. No user-doc work here.
    } on AuthException catch (e) {
      // Preserve the exact Firebase error code for audit logging — this is
      // critical for triaging Apple Sign-In (e.g. `invalid-credential` vs
      // `operation-not-allowed` point at very different root causes).
      debugPrint(
        '[AppleSignIn] AuthException in UI '
        'code=${e.code} message=${e.message}',
      );
      unawaited(
        _authEventsRepository.logSignInFailed(
          provider: AuthProviderId.apple,
          errorCode: e.code,
          errorMessage: e.message ?? e.toString(),
        ),
      );
      _showError(_friendlyFirebaseAppleError(e));
    } catch (e) {
      debugPrint('[AppleSignIn] non-Firebase error in UI: $e');
      unawaited(
        _authEventsRepository.logSignInFailed(
          provider: AuthProviderId.apple,
          errorMessage: e.toString(),
        ),
      );
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Map raw Apple Sign-In error codes to copy users can act on. The [code]
  // stays in the message while the production Apple Sign-In failure is
  // being diagnosed, so a tester can read it off the screen.
  String _friendlyFirebaseAppleError(AuthException e) {
    final code = e.code;
    switch (code) {
      case 'operation-not-allowed':
        return 'Apple sign-in is off for this app. Contact support. '
            '[code: $code]';
      case 'invalid-credential':
      case 'missing-or-invalid-nonce':
        return "Apple sign-in didn't go through. Try again. [code: $code]";
      case 'account-exists-with-different-credential':
        return 'This email already has an account with another sign-in '
            'method. [code: $code]';
      case 'network-request-failed':
        return "You're offline. Check your connection. [code: $code]";
      case 'user-disabled':
        return 'This account has been disabled. [code: $code]';
      case 'too-many-requests':
        return 'Too many tries. Wait a moment and try again. [code: $code]';
      default:
        return "Apple sign-in didn't go through: ${e.message ?? code} "
            '[code: $code]';
    }
  }

  String _friendlyAuthError(String raw) {
    final msg = raw.toLowerCase();
    if (msg.contains('invalid-credential') ||
        msg.contains('wrong-password') ||
        msg.contains('user-not-found')) {
      return "That email and password don't match.";
    }
    if (msg.contains('user-disabled')) return 'This account has been disabled.';
    if (msg.contains('too-many-requests')) {
      return 'Too many tries. Wait a moment and try again.';
    }
    if (msg.contains('network')) {
      return "You're offline. Check your connection and try again.";
    }
    return raw;
  }

  void _showError(String message) {
    if (!mounted) return;
    showToast(context, message, tone: ToastTone.error);
  }

  Future<void> _showResetPasswordDialog() async {
    dismissKeyboard(context);
    final email = _emailController.text.trim();
    await showResetPasswordDialog(
      context: context,
      authRepository: _authRepository,
      userRepository: _userRepository,
      initialValue: isValidEmail(email) ? email : '',
      onError: _showError,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).height < 750;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: DismissKeyboard(
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: isCompact ? AppSpace.s8 : AppSpace.s12),
                FloatIn(
                  child: Column(
                    children: [
                      AppLogo(size: isCompact ? 32 : 40),
                      const SizedBox(height: AppSpace.s3),
                      Text(
                        'Short videos from a few words.',
                        textAlign: TextAlign.center,
                        style: AppText.body.copyWith(color: AppColors.text2),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isCompact ? AppSpace.s8 : AppSpace.s10),
                FloatIn(
                  delay: const Duration(milliseconds: 80),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SocialSignInButton(
                        label: 'Continue with Apple',
                        leading: const Icon(
                          PhosphorIconsFill.appleLogo,
                          size: 22,
                          color: AppColors.moon,
                        ),
                        onPressed: _isLoading ? null : _handleAppleSignIn,
                      ),
                      const SizedBox(height: AppSpace.s3),
                      SocialSignInButton(
                        label: 'Continue with Google',
                        leading: SizedBox(
                          width: 20,
                          height: 20,
                          child: CustomPaint(painter: GoogleLogoPainter()),
                        ),
                        onPressed: _isLoading ? null : _handleGoogleSignIn,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s6),
                const AuthDivider(label: 'or use your email'),
                const SizedBox(height: AppSpace.s6),
                AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthField(
                        controller: _emailController,
                        label: 'Email',
                        icon: PhosphorIconsRegular.envelope,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        errorText: _emailError,
                      ),
                      const SizedBox(height: AppSpace.s3),
                      AuthField(
                        controller: _passwordController,
                        label: 'Password',
                        icon: PhosphorIconsRegular.lock,
                        obscureText: _obscurePassword,
                        onToggleObscure:
                            () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                        autofillHints: const [AutofillHints.password],
                        autocorrect: false,
                        textInputAction: TextInputAction.done,
                        onSubmitted: _handleLogin,
                        errorText: _passwordError,
                      ),
                    ],
                  ),
                ),
                if (_formError != null) ...[
                  const SizedBox(height: AppSpace.s3),
                  AuthFormError(message: _formError!),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _isLoading ? null : _showResetPasswordDialog,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.text2,
                      textStyle: AppText.caption,
                    ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                UnreelButton.primary(
                  label: 'Sign in',
                  loading: _isLoading,
                  onPressed: _handleLogin,
                ),
                const SizedBox(height: AppSpace.s5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'New to Unreel?',
                      style: AppText.body.copyWith(color: AppColors.text2),
                    ),
                    TextButton(
                      onPressed:
                          _isLoading
                              ? null
                              : () {
                                dismissKeyboard(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const SignUpPage(),
                                  ),
                                );
                              },
                      child: const Text('Sign up'),
                    ),
                  ],
                ),
                if (Backend.devSignInAvailable) ...[
                  const SizedBox(height: AppSpace.s3),
                  UnreelButton.secondary(
                    label: 'Dev sign in',
                    onPressed: _isLoading ? null : _devSignIn,
                  ),
                ],
                const SizedBox(height: AppSpace.s6),
                const AuthLegalLine(),
                SizedBox(height: isCompact ? AppSpace.s5 : AppSpace.s8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
