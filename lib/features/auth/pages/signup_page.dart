import 'dart:async';

import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../data/auth_events_repository.dart';
import '../data/auth_repository.dart';
import '../widgets/auth_kit.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  bool _acceptedTerms = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  final _authRepository = AuthRepository();
  final _authEventsRepository = AuthEventsRepository();
  // Key used by ProfileSetupPage to pre-fill the username field after sign-up.
  static const _pendingUsernamePrefsKey = 'pending_username';
  // Shared with ProfileSetupPage so it can stamp the doc with the right provider.
  static const _pendingProviderPrefsKey = 'pending_auth_provider';

  int get _currentStep {
    final email = _emailController.text.trim();
    final username = _usernameController.text.trim();
    final fullName = _fullNameController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;
    if (!email.contains('@')) return 0;
    if (username.length < 3) return 1;
    if (fullName.isEmpty) return 2;
    if (password.length < AppConstants.passwordMinLength) return 3;
    if (confirm.isEmpty) return 4;
    return 5;
  }


  void _onFieldChanged([_]) => setState(() {});

  String? _validateUsername(String? value) {
    if (value == null || value.isEmpty) return 'Pick a username';
    if (value.contains('@')) return 'Leave out the @';
    if (value.contains(' ')) return 'No spaces in usernames';
    if (value.length < AppConstants.usernameMinLength ||
        value.length > AppConstants.usernameMaxLength) {
      return 'Use ${AppConstants.usernameMinLength} to ${AppConstants.usernameMaxLength} characters';
    }
    if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(value)) {
      return 'Letters, numbers, dots, underscores and hyphens only';
    }
    return null;
  }

  String? _validateStrongPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Enter a password';
    if (password.length < AppConstants.passwordMinLength) {
      return 'Use at least ${AppConstants.passwordMinLength} characters';
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) return 'Add an uppercase letter';
    if (!RegExp(r'[a-z]').hasMatch(password)) return 'Add a lowercase letter';
    if (!RegExp(r'\d').hasMatch(password)) return 'Add a number';
    return null;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _usernameController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    dismissKeyboard(context);
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) {
      _showError("Passwords don't match.");
      return;
    }

    setState(() => _isLoading = true);
    unawaited(_authEventsRepository
        .logSignUpAttempted(provider: AuthProviderId.password));

    try {
      // Hand the chosen username + provider to ProfileSetupPage via
      // SharedPreferences BEFORE the auth call, so the page (which AuthWrapper
      // opens as soon as the new Firebase user appears) can read them on first
      // build. Both values are consumed exactly once and then cleared.
      final username = _usernameController.text.trim().toLowerCase();
      final prefs = await SharedPreferences.getInstance();
      if (username.isNotEmpty) {
        await prefs.setString(_pendingUsernamePrefsKey, username);
      }
      await prefs.setString(_pendingProviderPrefsKey, AuthProviderId.password);

      final userCredential = await _authRepository.signUpWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = userCredential?.user;
      if (user == null) {
        unawaited(_authEventsRepository.logSignUpFailed(
          provider: AuthProviderId.password,
          errorMessage: 'userCredential.user was null',
        ));
        _showError("We couldn't set up your account. Try again.");
        return;
      }

      unawaited(_authEventsRepository.logSignUpSucceeded(
        provider: AuthProviderId.password,
        uid: user.uid,
      ));

      // Save the Firebase display name so it appears on the profile screen.
      // Non-critical — if it fails we still continue to ProfileSetupPage.
      final fullName = _fullNameController.text.trim();
      if (fullName.isNotEmpty) {
        try {
          await user.updateDisplayName(fullName);
        } catch (_) {}
      }

      // We do NOT create a user doc here. AuthWrapper detects the new auth
      // state and routes the user into ProfileSetupPage, which is the only
      // place that writes the user document. Just close this screen.
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      unawaited(_authEventsRepository.logSignUpFailed(
        provider: AuthProviderId.password,
        errorMessage: e.toString(),
      ));
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showToast(context, message, tone: ToastTone.error);
  }

  @override
  Widget build(BuildContext context) {
    final step = _currentStep;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: DismissKeyboard(
        child: SafeArea(
          child: Column(
            children: [
              SubpageHeader(
                onBack: () {
                  dismissKeyboard(context);
                  Navigator.pop(context);
                },
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.edge,
                  ),
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: AppSpace.s2),
                          FloatIn(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Join Unreel', style: AppText.display),
                                const SizedBox(height: AppSpace.s2),
                                Text(
                                  'A few details and you can Unreel your first reel.',
                                  style: AppText.body.copyWith(
                                    color: AppColors.text2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpace.s8),
                          AuthField(
                            controller: _emailController,
                            label: 'Email',
                            icon: PhosphorIconsRegular.envelope,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            onChanged: _onFieldChanged,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter your email';
                              }
                              if (!isValidEmail(value)) {
                                return 'Enter a valid email';
                              }
                              return null;
                            },
                          ),
                          _reveal(
                            visible: step >= 1,
                            child: AuthField(
                              controller: _usernameController,
                              label: 'Username',
                              icon: PhosphorIconsRegular.at,
                              autofillHints: const [AutofillHints.newUsername],
                              autocorrect: false,
                              textInputAction: TextInputAction.next,
                              onChanged: _onFieldChanged,
                              validator: _validateUsername,
                            ),
                          ),
                          _reveal(
                            visible: step >= 2,
                            child: AuthField(
                              controller: _fullNameController,
                              label: 'Your name',
                              icon: PhosphorIconsRegular.user,
                              autofillHints: const [AutofillHints.name],
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              onChanged: _onFieldChanged,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your name';
                                }
                                return null;
                              },
                            ),
                          ),
                          _reveal(
                            visible: step >= 3,
                            child: AuthField(
                              controller: _passwordController,
                              label: 'Password',
                              icon: PhosphorIconsRegular.lock,
                              obscureText: _obscurePassword,
                              onToggleObscure: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              autofillHints: const [AutofillHints.newPassword],
                              autocorrect: false,
                              textInputAction: TextInputAction.next,
                              onChanged: _onFieldChanged,
                              validator: _validateStrongPassword,
                              helperText:
                                  'At least ${AppConstants.passwordMinLength} characters, with an uppercase letter, a lowercase letter and a number.',
                            ),
                          ),
                          _reveal(
                            visible: step >= 4,
                            child: AuthField(
                              controller: _confirmPasswordController,
                              label: 'Confirm password',
                              icon: PhosphorIconsRegular.lock,
                              obscureText: _obscureConfirmPassword,
                              onToggleObscure: () => setState(
                                () => _obscureConfirmPassword =
                                    !_obscureConfirmPassword,
                              ),
                              autocorrect: false,
                              textInputAction: TextInputAction.done,
                              onChanged: _onFieldChanged,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Confirm your password';
                                }
                                if (value != _passwordController.text) {
                                  return "Passwords don't match";
                                }
                                return null;
                              },
                            ),
                          ),
                          _reveal(
                            visible: step >= 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 32,
                                      height: 32,
                                      child: Checkbox(
                                        value: _acceptedTerms,
                                        onChanged: (v) => setState(
                                          () => _acceptedTerms = v ?? false,
                                        ),
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpace.s2),
                                    const Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(top: 6),
                                        child: AuthLegalLine(
                                          lead: 'I agree to the ',
                                          trail:
                                              ". There's zero tolerance for objectionable content or abusive behavior.",
                                          textAlign: TextAlign.start,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpace.s5),
                                UnreelButton.primary(
                                  label: 'Sign up',
                                  loading: _isLoading,
                                  onPressed: _isLoading || !_acceptedTerms
                                      ? null
                                      : _handleSignUp,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpace.s5),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Already have an account?',
                                style: AppText.body.copyWith(
                                  color: AppColors.text2,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  dismissKeyboard(context);
                                  Navigator.pop(context);
                                },
                                child: const Text('Sign in'),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.s10),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Reveals the next field with the kit's floating motion.
  Widget _reveal({required bool visible, required Widget child}) {
    return AnimatedSize(
      duration: AppDuration.base,
      curve: AppCurves.float,
      alignment: Alignment.topCenter,
      child: visible
          ? Padding(
              padding: const EdgeInsets.only(top: AppSpace.s3),
              child: FloatIn(child: child),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
