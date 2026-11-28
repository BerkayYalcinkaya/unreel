import 'dart:async';
import 'package:unreel/core/backend/app_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models/user_model.dart';
import '../features/profile/data/user_repository.dart';
import '../features/auth/pages/community_guidelines_page.dart';
import '../features/auth/pages/feature_tour_page.dart';
import '../features/auth/pages/invite_friends_page.dart';
import '../features/auth/pages/onboarding_page.dart';
import '../features/auth/pages/profile_setup_page.dart';
import '../features/auth/pages/sign_in_page.dart';
import 'app_initializer.dart';
import 'main_screen.dart';
import 'splash_screen.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _ready = false;
  bool _onboardingSeen = false;
  bool _inviteFriendsSeen = false;
  bool _featureTourSeen = false;
  bool _termsAccepted = false;
  final _userRepository = UserRepository();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await AppInitializer.initialize();
    final prefs = await SharedPreferences.getInstance();
    _onboardingSeen = prefs.getBool('onboarding_seen') ?? false;

    _inviteFriendsSeen = prefs.getBool('invite_friends_seen') ?? false;
    _featureTourSeen = prefs.getBool('feature_tour_seen') ?? false;
    _termsAccepted = prefs.getBool('terms_accepted_v1') ?? false;

    // Mevcut kullanıcı yeni cihazda giriş yaptıysa tur flagleri SharedPrefs'te yoktur.
    // username set ise kullanıcı daha önce setup'ı tamamlamış → turları tekrar gösterme.
    if (!_inviteFriendsSeen || !_featureTourSeen) {
      final firebaseUser = AppAuth.instance.currentUser;
      if (firebaseUser != null) {
        final userModel = await _userRepository.getUserDocument(
          firebaseUser.uid,
        );
        final hasUsername = userModel?.username?.isNotEmpty == true;
        final explicitComplete = userModel?.profileSetupComplete == true;
        final legacyComplete =
            hasUsername && userModel?.profileSetupComplete == null;
        if (explicitComplete || legacyComplete) {
          _inviteFriendsSeen = true;
          _featureTourSeen = true;
          await prefs.setBool('invite_friends_seen', true);
          await prefs.setBool('feature_tour_seen', true);
        }
      }
    }

    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SplashScreen();

    return StreamBuilder<AppUser?>(
      stream: AppAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final firebaseUser = snapshot.data;
        if (firebaseUser == null) {
          return _onboardingSeen
              ? const SignInPage()
              : OnboardingPage(
                onComplete: () {
                  if (mounted) setState(() => _onboardingSeen = true);
                },
              );
        }

        return StreamBuilder<UserModel?>(
          key: ValueKey(firebaseUser.uid),
          stream: _userRepository.streamUser(firebaseUser.uid),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting &&
                !userSnap.hasData) {
              return const SplashScreen();
            }
            final userModel = userSnap.data;
            final hasUsername = userModel?.username?.isNotEmpty == true;
            // For new accounts we set profileSetupComplete explicitly (true/false).
            // For legacy accounts the field may be missing (null). In that case
            // having a username already is enough evidence that setup is done.
            final explicitComplete = userModel?.profileSetupComplete == true;
            final legacyComplete =
                hasUsername && userModel?.profileSetupComplete == null;
            final setupComplete = explicitComplete || legacyComplete;
            if (!setupComplete) {
              return ProfileSetupPage(firebaseUser: firebaseUser);
            }
            if (!_inviteFriendsSeen) {
              return InviteFriendsPage(
                photoURL: userModel?.photoURL ?? firebaseUser.photoURL,
                onContinue: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('invite_friends_seen', true);
                  if (mounted) setState(() => _inviteFriendsSeen = true);
                },
              );
            }
            if (!_featureTourSeen) {
              return FeatureTourPage(
                onComplete: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('feature_tour_seen', true);
                  if (mounted) setState(() => _featureTourSeen = true);
                },
              );
            }
            if (!_termsAccepted) {
              return CommunityGuidelinesPage(
                onAccept: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('terms_accepted_v1', true);
                  if (mounted) setState(() => _termsAccepted = true);
                },
              );
            }
            return MainScreen(key: ValueKey('main_${firebaseUser.uid}'));
          },
        );
      },
    );
  }
}
