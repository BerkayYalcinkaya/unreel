import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../data/auth_repository.dart';
import '../../profile/data/user_repository.dart';
import 'auth_kit.dart';

/// Asks for an email and sends a password reset link.
///
/// Email only: username sign-in is gone on the backend, so [userRepository]
/// is kept for call-site compatibility but no longer used. Errors show
/// inline in the dialog; [onError] is kept for compatibility.
Future<void> showResetPasswordDialog({
  required BuildContext context,
  required AuthRepository authRepository,
  UserRepository? userRepository,
  String initialValue = '',
  void Function(String message)? onError,
}) async {
  final sent = await showUnreelDialog<bool>(
    context: context,
    builder: (_) => _ResetPasswordDialog(
      authRepository: authRepository,
      initialValue: initialValue,
    ),
  );
  if (sent == true && context.mounted) {
    showToast(
      context,
      'Check your inbox for the reset link.',
      tone: ToastTone.success,
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({
    required this.authRepository,
    required this.initialValue,
  });

  final AuthRepository authRepository;
  final String initialValue;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  String? _error;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_clearError);
  }

  @override
  void dispose() {
    _controller.removeListener(_clearError);
    _controller.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _send() async {
    dismissKeyboard(context);
    final email = _controller.text.trim();
    if (!isValidEmail(email)) {
      setState(() => _error = 'Enter a valid email');
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.authRepository.sendPasswordResetEmail(email);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = "We couldn't send the link. Check the email and try again.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return UnreelDialog(
      icon: PhosphorIconsRegular.envelope,
      title: 'Reset your password',
      message: "Enter your email and we'll send you a link.",
      actions: [
        UnreelButton.secondary(
          label: 'Cancel',
          size: UnreelButtonSize.dialog,
          inSheet: true,
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
        ),
        UnreelButton.primary(
          label: 'Send link',
          size: UnreelButtonSize.dialog,
          loading: _sending,
          onPressed: _send,
        ),
      ],
      child: AuthField(
        controller: _controller,
        label: 'Email',
        icon: PhosphorIconsRegular.envelope,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        autocorrect: false,
        textInputAction: TextInputAction.send,
        onSubmitted: _sending ? null : _send,
        errorText: _error,
      ),
    );
  }
}
