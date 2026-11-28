import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../../profile/data/user_repository.dart';
import '../../../core/backend/app_auth.dart';
import '../../../core/models/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(),
);

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => AppAuth.instance.authStateChanges(),
);

final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).streamUser(user.uid);
});
