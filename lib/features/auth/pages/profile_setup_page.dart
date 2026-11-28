import 'dart:async';
import 'dart:io';

import 'package:unreel/core/backend/app_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../widgets/auth_kit.dart';
import '../data/auth_events_repository.dart';
import '../data/auth_repository.dart';
import '../data/profile_storage_service.dart';
import '../../profile/data/user_repository.dart';

/// Single source of truth for writing the user document. Reached whenever
/// AuthWrapper detects a signed-in user without a completed profile (no
/// Firestore doc, or `profileSetupComplete != true`). There is no manual
/// navigation out of this page — when the profile is saved successfully the
/// Firestore stream in AuthWrapper rebuilds and moves the user on.
class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key, required this.firebaseUser});

  final AppUser firebaseUser;

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

enum _UsernameCheckState { idle, checking, available, taken, invalid }

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _userRepository = UserRepository();
  final _authRepository = AuthRepository();
  final _authEventsRepository = AuthEventsRepository();
  final _profileStorageService = ProfileStorageService();

  static const _pendingUsernamePrefsKey = 'pending_username';
  static const _pendingProviderPrefsKey = 'pending_auth_provider';

  bool _isLoading = false;
  String? _errorMessage;
  File? _pickedImage;
  String? _existingPhotoUrl;

  // Username live-check state.
  _UsernameCheckState _usernameState = _UsernameCheckState.idle;
  String _lastCheckedUsername = '';
  Timer? _debounce;

  // Provider badge — resolved once in initState from pending prefs (for brand-
  // new email sign-ups, saved before auth completed) or from the Firebase
  // provider list (Apple, Google, or existing Email account).
  String _provider = 'unknown';

  // Device snapshot stamped on every save so App Review / support can see what
  // device produced each account.
  Map<String, dynamic>? _deviceSnapshot;

  static final _usernameRegex = RegExp(r'^[a-zA-Z0-9._-]+$');

  @override
  void initState() {
    super.initState();
    _existingPhotoUrl = widget.firebaseUser.photoURL;
    _usernameController.addListener(_onUsernameChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _usernameController.removeListener(_onUsernameChanged);
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    // Prime the device snapshot in the background — cheap, never blocks UI.
    unawaited(_prepareDeviceSnapshot());

    // Record that the user reached this screen for audit purposes. If the
    // user abandons here without saving, we'll still see the "opened" event
    // followed by silence, and we'll be able to find them in support.
    unawaited(_userRepository
        .markProfileSetupStartedIfAbsent(widget.firebaseUser.uid));
    unawaited(_authEventsRepository
        .logProfileSetupOpened(uid: widget.firebaseUser.uid));

    await _resolveProvider();
    await _loadInitialUsername();
  }

  Future<void> _prepareDeviceSnapshot() async {
    try {
      final snap = <String, dynamic>{};
      if (!mounted) return;
      setState(() => _deviceSnapshot = snap);
    } catch (_) {
      // Non-critical.
    }
  }

  Future<void> _resolveProvider() async {
    // 1) Explicit pending provider from the email sign-up flow.
    try {
      final prefs = await SharedPreferences.getInstance();
      final pending = prefs.getString(_pendingProviderPrefsKey);
      if (pending != null && pending.isNotEmpty) {
        if (!mounted) return;
        setState(() => _provider = pending);
        return;
      }
    } catch (_) {}

    // 2) Derive from Firebase Auth provider list.
    final providers = widget.firebaseUser.providerData
        .map((p) => p.providerId)
        .toList(growable: false);
    String resolved;
    if (providers.contains('apple.com')) {
      resolved = AuthProviderId.apple;
    } else if (providers.contains('google.com')) {
      resolved = AuthProviderId.google;
    } else if (providers.contains('password')) {
      resolved = AuthProviderId.password;
    } else {
      resolved = providers.isNotEmpty ? providers.first : 'unknown';
    }
    if (!mounted) return;
    setState(() => _provider = resolved);
  }

  Future<void> _loadInitialUsername() async {
    // 1) A username explicitly chosen during sign-up wins.
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getString(_pendingUsernamePrefsKey);
    String? suggestion = pending?.trim();

    // 2) Otherwise suggest a slug from the Firebase display name
    //    (Google, Apple first sign-in, email sign-up).
    if (suggestion == null || suggestion.isEmpty) {
      suggestion = _slugify(widget.firebaseUser.displayName);
    }

    // 3) Otherwise fall back to the existing Firestore username if any
    //    (e.g. a returning user whose setup was never marked complete).
    if (suggestion.isEmpty) {
      try {
        final existing =
            await _userRepository.getUserDocument(widget.firebaseUser.uid);
        if (existing?.username != null && existing!.username!.isNotEmpty) {
          suggestion = existing.username;
        }
      } catch (_) {}
    }

    // 4) Apple often returns name only on the first ever authorization. App
    // Review and fresh test accounts may therefore arrive here with no usable
    // display name; give them a valid username so they can continue directly.
    if (suggestion == null || suggestion.isEmpty) {
      suggestion = _fallbackUsernameFromUid(widget.firebaseUser.uid);
    }

    if (!mounted) return;
    if (suggestion.isNotEmpty) {
      _usernameController.text = suggestion;
      _runUsernameCheck(suggestion, immediate: true);
    }
  }

  String _slugify(String? value) {
    if (value == null || value.trim().isEmpty) return '';
    final lower = value.trim().toLowerCase();
    final replaced = lower
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9._-]'), '');
    if (replaced.length > AppConstants.usernameMaxLength) {
      return replaced.substring(0, AppConstants.usernameMaxLength);
    }
    return replaced;
  }

  String _fallbackUsernameFromUid(String uid) {
    final cleaned = uid
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final suffixLength = AppConstants.usernameMaxLength - 'unreel_'.length;
    final suffix = cleaned.length > suffixLength
        ? cleaned.substring(0, suffixLength)
        : cleaned;
    final username = 'unreel_$suffix';
    return username.length >= AppConstants.usernameMinLength
        ? username
        : 'unreel_user';
  }

  String? _validateUsernameShape(String username) {
    if (username.isEmpty) return 'Pick a username.';
    if (username.length < AppConstants.usernameMinLength) {
      return 'Use at least ${AppConstants.usernameMinLength} characters.';
    }
    if (username.length > AppConstants.usernameMaxLength) {
      return 'Use at most ${AppConstants.usernameMaxLength} characters.';
    }
    if (!_usernameRegex.hasMatch(username)) {
      return 'Letters, numbers, dots, hyphens and underscores only.';
    }
    return null;
  }

  void _onUsernameChanged() {
    final value = _usernameController.text.trim().toLowerCase();
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
    _runUsernameCheck(value);
  }

  void _runUsernameCheck(String value, {bool immediate = false}) {
    _debounce?.cancel();

    final shapeError = _validateUsernameShape(value);
    if (shapeError != null) {
      setState(() {
        _usernameState = _UsernameCheckState.invalid;
        _lastCheckedUsername = value;
      });
      return;
    }

    setState(() => _usernameState = _UsernameCheckState.checking);

    void run() async {
      try {
        final existing = await _userRepository.getUserByUsername(value);
        if (!mounted) return;
        if (_usernameController.text.trim().toLowerCase() != value) {
          // The field changed while we were checking; ignore the result.
          return;
        }
        final isSelf = existing?.uid == widget.firebaseUser.uid;
        setState(() {
          _lastCheckedUsername = value;
          _usernameState = (existing == null || isSelf)
              ? _UsernameCheckState.available
              : _UsernameCheckState.taken;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => _usernameState = _UsernameCheckState.idle);
      }
    }

    if (immediate) {
      run();
    } else {
      _debounce = Timer(const Duration(milliseconds: 400), run);
    }
  }

  Future<void> _pickImage() async {
    final source = await showUnreelSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => UnreelSheet(
        title: 'Add a photo',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetOption(
              icon: PhosphorIconsRegular.images,
              label: 'Choose from library',
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            SheetOption(
              icon: PhosphorIconsRegular.camera,
              label: 'Take a photo',
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(
          source: source, maxWidth: 512, imageQuality: 85);
      if (xFile != null && mounted) {
        setState(() {
          _pickedImage = File(xFile.path);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = "That photo didn't load. Try another one.");
    }
  }

  Future<void> _handleContinue() async {
    dismissKeyboard(context);
    final username = _usernameController.text.trim().toLowerCase();

    final validationError = _validateUsernameShape(username);
    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }

    // Final availability check if the live check hasn't confirmed this
    // username yet (e.g. the user typed fast and pressed Continue).
    if (_lastCheckedUsername != username ||
        _usernameState == _UsernameCheckState.taken ||
        _usernameState == _UsernameCheckState.checking) {
      _runUsernameCheck(username, immediate: true);
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Uniqueness check — allow the user to keep their own existing username.
      final existingWithName = await _userRepository.getUserByUsername(username);
      if (existingWithName != null &&
          existingWithName.uid != widget.firebaseUser.uid) {
        if (mounted) {
          setState(() {
            _errorMessage = 'That username is taken.';
            _usernameState = _UsernameCheckState.taken;
          });
        }
        unawaited(_authEventsRepository.logProfileSetupFailed(
          uid: widget.firebaseUser.uid,
          errorCode: 'username_taken',
          errorMessage: 'Username "$username" already in use.',
        ));
        return;
      }

      String? photoUrl = _existingPhotoUrl;
      if (_pickedImage != null) {
        photoUrl = await _profileStorageService.uploadProfilePhoto(
          widget.firebaseUser.uid,
          _pickedImage!,
        );
      }

      final bio = _bioController.text.trim();
      final docExists =
          await _userRepository.userDocumentExists(widget.firebaseUser.uid);

      final device = _deviceSnapshot ?? <String, dynamic>{};
      final providers = widget.firebaseUser.providerData
          .map((p) => p.providerId)
          .where((id) => id.isNotEmpty)
          .toList();

      if (docExists) {
        await _userRepository.updateUserDocument(
          uid: widget.firebaseUser.uid,
          username: username,
          bio: bio.isEmpty ? null : bio,
          photoURL: photoUrl,
          profileSetupComplete: true,
        );
        // Refresh last-sign-in metadata so the device info is accurate even
        // when an existing doc got completed here.
        await _userRepository.recordSignIn(
          uid: widget.firebaseUser.uid,
          provider: _provider,
          linkedProviders: providers,
          deviceInfo: device,
        );
      } else {
        await _userRepository.createUserDocument(
          uid: widget.firebaseUser.uid,
          email: widget.firebaseUser.email ?? '',
          username: username,
          displayName: widget.firebaseUser.displayName,
          photoURL: photoUrl,
          bio: bio.isEmpty ? null : bio,
          profileSetupComplete: true,
          signUpProvider: _provider,
          lastSignInProvider: _provider,
          linkedProviders: providers,
          lastDeviceInfo: device,
        );
      }

      // Clean up the pending hints from sign-up — we no longer need them.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pendingUsernamePrefsKey);
      await prefs.remove(_pendingProviderPrefsKey);

      unawaited(_authEventsRepository.logProfileSetupSucceeded(
        uid: widget.firebaseUser.uid,
        metadata: {
          'provider': _provider,
          'hasPhoto': photoUrl != null,
          'bioLength': bio.length,
          'usernameLength': username.length,
          'docPath': docExists ? 'update' : 'create',
        },
      ));

      // Light haptic to confirm success; keeps the transition feeling snappy.
      HapticFeedback.selectionClick();

      // No explicit navigation. AuthWrapper is listening to the user doc
      // stream; once profileSetupComplete flips to true it will rebuild
      // and replace this page with the next step in the onboarding flow.
    } catch (e) {
      unawaited(_authEventsRepository.logProfileSetupFailed(
        uid: widget.firebaseUser.uid,
        errorMessage: e.toString(),
      ));
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message:
          "Your profile isn't saved yet. You can pick up here when you sign back in.",
      confirmLabel: 'Sign out',
      cancelLabel: 'Stay',
      icon: PhosphorIconsRegular.signOut,
    );
    if (confirmed) await _handleSignOut();
  }

  Future<void> _handleSignOut() async {
    try {
      unawaited(
          _authEventsRepository.logSignedOut(uid: widget.firebaseUser.uid));
      await _authRepository.signOut();
      // AuthWrapper will react to the auth state change.
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = !_isLoading &&
        _usernameState == _UsernameCheckState.available;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: DismissKeyboard(
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: AppSpace.s2),
                    child: TextButton(
                      onPressed: _isLoading ? null : _confirmSignOut,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.text2,
                      ),
                      child: const Text('Sign out'),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.edge,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildProviderChip(),
                      const SizedBox(height: AppSpace.s5),
                      FloatIn(
                        child: Column(
                          children: [
                            const Text(
                              'Pick a username',
                              textAlign: TextAlign.center,
                              style: AppText.display,
                            ),
                            const SizedBox(height: AppSpace.s2),
                            Text(
                              "It's how people find you. Change your photo and bio any time.",
                              textAlign: TextAlign.center,
                              style: AppText.body.copyWith(
                                color: AppColors.text2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      _buildAvatar(),
                      const SizedBox(height: AppSpace.s8),
                      _buildUsernameField(),
                      const SizedBox(height: AppSpace.s2),
                      _buildUsernameStatusRow(),
                      const SizedBox(height: AppSpace.s4),
                      _buildBioField(),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: AppSpace.s3),
                        AuthFormError(message: _errorMessage!),
                      ],
                      const SizedBox(height: AppSpace.s8),
                      UnreelButton.primary(
                        label: 'Continue',
                        loading: _isLoading,
                        onPressed: canContinue ? _handleContinue : null,
                      ),
                      const SizedBox(height: AppSpace.s5),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProviderChip() {
    final (icon, label) = _providerChipStyle(_provider);
    final email = widget.firebaseUser.email ?? '';
    return Center(
      child: Container(
        height: AppSize.tag + 4,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surface1,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.moon),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                email.isEmpty ? label : '$label · $email',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.micro.copyWith(color: AppColors.text2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Returns (icon, label) for each provider.
  (IconData, String) _providerChipStyle(String provider) {
    switch (provider) {
      case AuthProviderId.apple:
        return (PhosphorIconsFill.appleLogo, 'Signed in with Apple');
      case AuthProviderId.google:
        return (PhosphorIconsRegular.googleLogo, 'Signed in with Google');
      case AuthProviderId.password:
        return (PhosphorIconsRegular.envelope, 'Signed in with email');
      default:
        return (PhosphorIconsRegular.sealCheck, 'Signed in');
    }
  }

  Widget _buildAvatar() {
    final hasImage = _pickedImage != null || _existingPhotoUrl != null;
    final source = _pickedImage?.path ?? _existingPhotoUrl;
    return Center(
      child: Pressable(
        onTap: _isLoading ? null : _pickImage,
        semanticLabel: hasImage ? 'Change photo' : 'Add a photo',
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            UnreelAvatar(
              url: source,
              size: 104,
              name: widget.firebaseUser.displayName,
              ring: true,
            ),
            Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.apricot,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.night, width: 2),
                ),
                child: Icon(
                  hasImage
                      ? PhosphorIconsBold.pencilSimple
                      : PhosphorIconsBold.camera,
                  size: 16,
                  color: AppColors.onApricot,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsernameField() {
    final borderColor = switch (_usernameState) {
      _UsernameCheckState.available => AppColors.success,
      _UsernameCheckState.taken => AppColors.danger,
      _UsernameCheckState.invalid => AppColors.danger,
      _ => null,
    };

    return AuthField(
      controller: _usernameController,
      label: 'username',
      icon: PhosphorIconsRegular.at,
      autocorrect: false,
      autofillHints: const [AutofillHints.newUsername],
      textInputAction: TextInputAction.next,
      maxLength: AppConstants.usernameMaxLength,
      borderColor: borderColor,
      suffix: _buildUsernameStatusIcon(),
    );
  }

  Widget? _buildUsernameStatusIcon() {
    switch (_usernameState) {
      case _UsernameCheckState.checking:
        return const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.text3,
            ),
          ),
        );
      case _UsernameCheckState.available:
        return const Icon(
          PhosphorIconsFill.checkCircle,
          size: 20,
          color: AppColors.success,
        );
      case _UsernameCheckState.taken:
        return const Icon(
          PhosphorIconsFill.xCircle,
          size: 20,
          color: AppColors.danger,
        );
      case _UsernameCheckState.invalid:
        return const Icon(
          PhosphorIconsFill.warningCircle,
          size: 20,
          color: AppColors.danger,
        );
      case _UsernameCheckState.idle:
        return null;
    }
  }

  Widget _buildUsernameStatusRow() {
    final (text, color) = switch (_usernameState) {
      _UsernameCheckState.available => ('Available', AppColors.success),
      _UsernameCheckState.taken => ('That username is taken.', AppColors.danger),
      _UsernameCheckState.invalid => (
          _validateUsernameShape(
                  _usernameController.text.trim().toLowerCase()) ??
              '',
          AppColors.danger,
        ),
      _UsernameCheckState.checking => ('Checking…', AppColors.text3),
      _UsernameCheckState.idle => (
          '${AppConstants.usernameMinLength} to ${AppConstants.usernameMaxLength} characters. Letters, numbers, dots, hyphens and underscores.',
          AppColors.text3,
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
      child: Text(text, style: AppText.caption.copyWith(color: color)),
    );
  }

  Widget _buildBioField() {
    return AuthField(
      controller: _bioController,
      label: 'Bio (optional)',
      icon: PhosphorIconsRegular.pencilSimple,
      maxLines: 3,
      maxLength: 150,
      showCounter: true,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      onSubmitted: () => dismissKeyboard(context),
    );
  }
}
