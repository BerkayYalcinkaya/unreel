// Firebase client config for project `orvion-unreel` (iOS app
// com.orvion.unreel).
//
// The iOS API key is NOT in source control. Pass it at build time from the
// git-ignored env.json:
//   flutter run --dart-define-from-file=env.json
// env.json: {"FIREBASE_IOS_API_KEY": "...", "DEV_LOGIN": "email:password"}
// (the key is restricted to the com.orvion.unreel bundle in Google Cloud).
// Emulator builds (--dart-define=USE_FIREBASE_EMULATOR=true) run without it.
//
// `iosClientId` is filled in after Google sign-in is enabled (it appears as
// CLIENT_ID in GoogleService-Info.plist). Until then Google sign-in is
// unavailable; email and Apple still work.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static const String _apiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const bool _emulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');

  static FirebaseOptions get currentPlatform {
    if (_apiKey.isEmpty && !_emulator) {
      throw StateError(
        'Missing FIREBASE_IOS_API_KEY. Build with '
        '--dart-define-from-file=env.json (see README).',
      );
    }
    return FirebaseOptions(
      // The emulators accept any non-empty key.
      apiKey: _apiKey.isEmpty ? 'emulator-placeholder' : _apiKey,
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
