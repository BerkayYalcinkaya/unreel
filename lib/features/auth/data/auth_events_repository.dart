/// Canonical audit event types emitted by the auth flow. When adding a new
/// value, update the dashboards / support queries that read this collection.
class AuthEventType {
  static const String appLaunched = 'app_launched';
  static const String signInAttempted = 'sign_in_attempted';
  static const String signInSucceeded = 'sign_in_succeeded';
  static const String signInFailed = 'sign_in_failed';
  static const String signInCancelled = 'sign_in_cancelled';
  static const String signUpAttempted = 'sign_up_attempted';
  static const String signUpSucceeded = 'sign_up_succeeded';
  static const String signUpFailed = 'sign_up_failed';
  static const String profileSetupOpened = 'profile_setup_opened';
  static const String profileSetupSucceeded = 'profile_setup_succeeded';
  static const String profileSetupFailed = 'profile_setup_failed';
  static const String signedOut = 'signed_out';
  static const String accountDeleted = 'account_deleted';
}

/// Auth audit log. In Genso this wrote to Firestore; while Unreel has no
/// backend it is a no-op that keeps the same API so call sites stay intact.
class AuthEventsRepository {
  Future<void> log(
    String eventType, {
    String? uid,
    String? provider,
    Map<String, dynamic>? metadata,
    String? errorCode,
    String? errorMessage,
  }) async {}

  /// Convenience wrappers for the most common call sites.
  Future<void> logSignInAttempted({required String provider}) =>
      log(AuthEventType.signInAttempted, provider: provider);

  Future<void> logSignInSucceeded({required String provider, String? uid}) =>
      log(AuthEventType.signInSucceeded, provider: provider, uid: uid);

  Future<void> logSignInFailed({
    required String provider,
    String? errorCode,
    String? errorMessage,
  }) =>
      log(
        AuthEventType.signInFailed,
        provider: provider,
        errorCode: errorCode,
        errorMessage: errorMessage,
      );

  Future<void> logSignInCancelled({required String provider}) =>
      log(AuthEventType.signInCancelled, provider: provider);

  Future<void> logSignUpAttempted({required String provider}) =>
      log(AuthEventType.signUpAttempted, provider: provider);

  Future<void> logSignUpSucceeded({required String provider, String? uid}) =>
      log(AuthEventType.signUpSucceeded, provider: provider, uid: uid);

  Future<void> logSignUpFailed({
    required String provider,
    String? errorCode,
    String? errorMessage,
  }) =>
      log(
        AuthEventType.signUpFailed,
        provider: provider,
        errorCode: errorCode,
        errorMessage: errorMessage,
      );

  Future<void> logProfileSetupOpened({required String uid}) =>
      log(AuthEventType.profileSetupOpened, uid: uid);

  Future<void> logProfileSetupSucceeded({
    required String uid,
    required Map<String, dynamic> metadata,
  }) =>
      log(
        AuthEventType.profileSetupSucceeded,
        uid: uid,
        metadata: metadata,
      );

  Future<void> logProfileSetupFailed({
    required String uid,
    String? errorCode,
    String? errorMessage,
  }) =>
      log(
        AuthEventType.profileSetupFailed,
        uid: uid,
        errorCode: errorCode,
        errorMessage: errorMessage,
      );

  Future<void> logSignedOut({String? uid}) =>
      log(AuthEventType.signedOut, uid: uid);
}
