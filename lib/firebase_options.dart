// Firebase client config for project `orvion-unreel` (iOS app
// com.orvion.unreel).
//
// The iOS API key below is a Firebase client identifier, not a secret: it
// ships inside every build of the app. It is restricted to the
// com.orvion.unreel bundle in Google Cloud, and access is enforced by the
// security rules and Cloud Functions (coins, testers allowlist). The fal key
// never leaves Secret Manager.
//
// Optional git-ignored env.json can override it and add a dev login:
//   flutter run --dart-define-from-file=env.json
// env.json: {"FIREBASE_IOS_API_KEY": "...", "DEV_LOGIN": "email:password"}
//
// `iosClientId` is filled in after Google sign-in is enabled (it appears as
// CLIENT_ID in GoogleService-Info.plist). Until then Google sign-in is
// unavailable; email and Apple still work.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static const String _apiKey = String.fromEnvironment(
    'FIREBASE_IOS_API_KEY',
    defaultValue: 'AIzaSyCRmVBDcfYa1HgksJ7WWtWV-4IqyuGXygs',
  );

  static FirebaseOptions get currentPlatform {
    return FirebaseOptions(
      apiKey: _apiKey,
      appId: '1:1034705960183:ios:cfa0966770e0f50b0427f2',
      messagingSenderId: '1034705960183',
      projectId: 'orvion-unreel',
      storageBucket: 'orvion-unreel.firebasestorage.app',
      iosBundleId: 'com.orvion.unreel',
      iosClientId: iosClientId,
    );
  }

  // TODO(backend): CLIENT_ID from GoogleService-Info.plist once Google
  // sign-in is enabled, and its REVERSED_CLIENT_ID in Info.plist URL types.
  static const String? iosClientId = null;

  static const String functionsRegion = 'us-central1';
}
