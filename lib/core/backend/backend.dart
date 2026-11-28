import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../firebase_options.dart';

/// Entry point to Firebase for the data layer. Repositories use these
/// instances; pages never import Firebase directly.
///
/// Run against the local emulator suite with
/// `--dart-define=USE_FIREBASE_EMULATOR=true` (see functions/README.md).
class Backend {
  Backend._();

  static const bool useEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');

  /// Emulator-only convenience for automated runs: "email:password" of a
  /// seeded emulator account, signed in on launch. Ignored unless
  /// [useEmulator] is on.
  static const String emulatorTestLogin = String.fromEnvironment(
    'EMULATOR_TEST_LOGIN',
  );

  static const String emulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: 'localhost',
  );

  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static FirebaseStorage get storage => FirebaseStorage.instance;
  static FirebaseFunctions get functions => FirebaseFunctions.instanceFor(
    region: DefaultFirebaseOptions.functionsRegion,
  );

  static String? get uid => FirebaseAuth.instance.currentUser?.uid;

  /// Seeded emulator account (functions/scripts/seed.ts). Emulator only:
  /// it does not exist in the real project.
  static const String devEmail = 'tester@unreel.test';
  static const String _devPassword = 'unreel-emulator-only';

  /// Real-project dev account, "email:password", passed at build time with
  /// `--dart-define-from-file=env.json` (git-ignored, never committed).
  static const String _devLogin = String.fromEnvironment('DEV_LOGIN');

  /// Whether the sign-in page shows "Dev sign in".
  static bool get devSignInAvailable =>
      useEmulator || _devLogin.indexOf(':') > 0;

  /// "Dev sign in" on the sign-in page: the seeded tester on the emulator,
  /// the DEV_LOGIN account against the real project.
  static Future<void> devSignIn() async {
    String email;
    String password;
    if (useEmulator) {
      email = devEmail;
      password = _devPassword;
    } else {
      final i = _devLogin.indexOf(':');
      if (i <= 0) {
        throw const BackendException(
          'unavailable',
          'No dev account in this build.',
        );
      }
      email = _devLogin.substring(0, i);
      password = _devLogin.substring(i + 1);
    }
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> init() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (useEmulator) {
      await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
      functions.useFunctionsEmulator(emulatorHost, 5001);
      await FirebaseStorage.instance.useStorageEmulator(emulatorHost, 9199);
      final i = emulatorTestLogin.indexOf(':');
      if (i > 0) {
        try {
          await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: emulatorTestLogin.substring(0, i),
            password: emulatorTestLogin.substring(i + 1),
          );
        } catch (_) {}
      }
    }
  }

  /// Calls a callable Cloud Function and returns its data as a map.
  static Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic>? data,
  ]) async {
    try {
      final result = await functions
          .httpsCallable(
            name,
            options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
          )
          .call<dynamic>(data ?? const <String, dynamic>{});
      final value = result.data;
      if (value is Map) return value.cast<String, dynamic>();
      return const <String, dynamic>{};
    } on FirebaseFunctionsException catch (e) {
      throw BackendException(e.code, e.message ?? e.code);
    }
  }

  /// Firestore data → the millisecond-based maps the models parse.
  static Map<String, dynamic> plain(Map<String, dynamic> data) =>
      data.map((k, v) => MapEntry(k, _plainValue(v)));

  static dynamic _plainValue(dynamic v) {
    if (v is Timestamp) return v.millisecondsSinceEpoch;
    if (v is Map) {
      return v.map((k, val) => MapEntry(k.toString(), _plainValue(val)));
    }
    if (v is List) return v.map(_plainValue).toList();
    return v;
  }
}

/// Error from a Cloud Function, with a message that is safe to show.
class BackendException implements Exception {
  final String code;
  final String message;
  const BackendException(this.code, this.message);

  @override
  String toString() => message;
}
