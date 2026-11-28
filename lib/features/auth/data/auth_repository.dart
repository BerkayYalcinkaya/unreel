import '../../../core/backend/app_auth.dart';

/// Auth facade over [AppAuth] (Firebase Auth). Pages talk to this, so the
/// error copy lives in one place.
class AuthRepository {
  final AppAuth _auth = AppAuth.instance;

  AppUser? get currentUser => _auth.currentUser;
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;
  Stream<AppUser?> get authStateChanges => _auth.authStateChanges();

  Future<AuthResult?> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _wrap(() => _auth.signInWithEmail(email, password));

  Future<bool> isEmailInUse(String email) => _auth.isEmailInUse(email);

  Future<AuthResult?> signUpWithEmail({
    required String email,
    required String password,
  }) =>
      _wrap(() => _auth.createUserWithEmail(email, password));

  Future<AuthResult?> signInWithGoogle() => _wrap(_auth.signInWithGoogle);

  Future<AuthResult?> signInWithApple() => _wrap(_auth.signInWithApple);

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      throw 'Could not sign out. Try again.';
    }
  }

  Future<void> sendEmailVerification() => _auth.sendEmailVerification();

  Future<void> sendPasswordResetEmail(String email) =>
      _wrap(() => _auth.sendPasswordResetEmail(email));

  Future<AppUser?> reloadCurrentUser() async {
    await _auth.reload();
    return _auth.currentUser;
  }

  Future<void> deleteCurrentUser() => _auth.deleteCurrentUser();

  Future<T> _wrap<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on AuthException catch (e) {
      throw _message(e);
    } catch (e) {
      if (e is String) rethrow;
      throw 'Something went wrong. Try again.';
    }
  }

  String _message(AuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Use a password with at least 8 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Try again in a few minutes.';
      case 'network-request-failed':
        return "You're offline. Check your connection.";
      case 'operation-not-allowed':
        return e.message ?? 'This sign-in method is not available yet.';
      default:
        return e.message ?? 'Sign-in failed. Try again.';
    }
  }
}
