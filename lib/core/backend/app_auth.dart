import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../firebase_options.dart';

/// Provider IDs, same strings Firebase uses.
class AuthProviderIds {
  static const String apple = 'apple.com';
  static const String google = 'google.com';
  static const String password = 'password';
}

class AppUserInfo {
  final String providerId;
  const AppUserInfo(this.providerId);
}

/// The parts of Firebase's `User` the UI reads. Pages depend on this type,
/// not on firebase_auth, so the auth backend stays swappable.
class AppUser {
  final fb.User _user;
  AppUser._(this._user);

  String get uid => _user.uid;
  String? get email => _user.email;
  String? get displayName => _user.displayName;
  String? get photoURL => _user.photoURL;
  bool get emailVerified => _user.emailVerified;
  List<AppUserInfo> get providerData =>
      _user.providerData.map((p) => AppUserInfo(p.providerId)).toList();

  Future<String?> getIdToken([bool forceRefresh = false]) =>
      _user.getIdToken(forceRefresh);

  Future<void> updateDisplayName(String? name) => _user.updateDisplayName(name);

  /// Deletes every piece of the user's data on the server, then the account.
  Future<void> delete() async {
    await FirebaseFunctions.instanceFor(
      region: DefaultFirebaseOptions.functionsRegion,
    ).httpsCallable('deleteMyAccount').call<void>();
    await AppAuth.instance.signOut();
  }
}

class AuthResult {
  final AppUser? user;
  final bool isNewUser;
  const AuthResult({this.user, this.isNewUser = false});
}

class AuthException implements Exception {
  final String code;
  final String? message;
  const AuthException(this.code, [this.message]);

  @override
  String toString() => message ?? code;
}

/// Firebase Auth behind a small API (email, Google, Apple).
class AppAuth {
  AppAuth._();
  static final AppAuth instance = AppAuth._();

  fb.FirebaseAuth get _auth => fb.FirebaseAuth.instance;

  bool _googleReady = false;

  Future<void> _ensureGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(
      clientId: DefaultFirebaseOptions.iosClientId,
    );
    _googleReady = true;
  }

  AppUser? _wrap(fb.User? u) => u == null ? null : AppUser._(u);

  AppUser? get currentUser => _wrap(_auth.currentUser);

  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_wrap);

  Stream<AppUser?> userChanges() => _auth.userChanges().map(_wrap);

  bool get googleSignInAvailable =>
      DefaultFirebaseOptions.iosClientId != null;

  Future<bool> isEmailInUse(String email) async {
    // Email enumeration protection hides this on new projects; sign-up
    // reports `email-already-in-use` instead.
    return false;
  }

  Future<AuthResult> signInWithEmail(String email, String password) =>
      _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return AuthResult(user: _wrap(cred.user));
      });

  Future<AuthResult> createUserWithEmail(String email, String password) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return AuthResult(user: _wrap(cred.user), isNewUser: true);
      });

  Future<AuthResult?> signInWithGoogle() => _guard(() async {
        if (!googleSignInAvailable) {
          throw const AuthException(
            'operation-not-allowed',
            'Google sign-in is not set up yet. Use email or Apple for now.',
          );
        }
        await _ensureGoogle();
        final GoogleSignInAccount account;
        try {
          account = await GoogleSignIn.instance.authenticate();
        } on GoogleSignInException catch (e) {
          if (e.code == GoogleSignInExceptionCode.canceled) return null;
          throw AuthException('google-${e.code.name}', e.description);
        }
        final credential = fb.GoogleAuthProvider.credential(
          idToken: account.authentication.idToken,
        );
        final cred = await _auth.signInWithCredential(credential);
        return AuthResult(
          user: _wrap(cred.user),
          isNewUser: cred.additionalUserInfo?.isNewUser ?? false,
        );
      });

  /// Native Sign in with Apple. Only the identity token + raw nonce go to
  /// Firebase (no authorization code), so the Apple provider works without
  /// a Services ID / private key in the Firebase console.
  Future<AuthResult?> signInWithApple() async {
    final rawNonce = _nonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
    final AuthorizationCredentialAppleID apple;
    try {
      apple = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw AuthException('apple-${e.code.name}', e.message);
    }
    final idToken = apple.identityToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthException(
        'apple-no-token',
        'Apple did not return an identity token. Try again.',
      );
    }
    return _guard(() async {
      final credential = fb.OAuthProvider('apple.com').credential(
        idToken: idToken,
        rawNonce: rawNonce,
      );
      final cred = await _auth.signInWithCredential(credential);
      // Apple shares the name only on the first authorization.
      final name =
          '${apple.givenName ?? ''} ${apple.familyName ?? ''}'.trim();
      if (name.isNotEmpty && (cred.user?.displayName ?? '').isEmpty) {
        try {
          await cred.user?.updateDisplayName(name);
        } catch (_) {}
      }
      return AuthResult(
        user: _wrap(cred.user),
        isNewUser: cred.additionalUserInfo?.isNewUser ?? false,
      );
    });
  }

  Future<void> sendPasswordResetEmail(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> sendEmailVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  Future<void> reload() async {
    try {
      await _auth.currentUser?.reload();
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'user-disabled') {
        await signOut();
      }
    } catch (_) {}
  }

  Future<void> updateDisplayName(String? name) async {
    await _auth.currentUser?.updateDisplayName(name);
  }

  Future<void> updatePhotoURL(String? url) async {
    await _auth.currentUser?.updatePhotoURL(url);
  }

  Future<void> signOut() async {
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  Future<void> deleteCurrentUser() async {
    final user = currentUser;
    if (user != null) await user.delete();
  }

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(e.code, e.message);
    }
  }

  static String _nonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }
}
