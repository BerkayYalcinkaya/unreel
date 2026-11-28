import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/user_repository.dart';
import '../../../core/models/user_model.dart';

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(),
);

final profileProvider =
    StreamProvider.family<UserModel?, String>((ref, uid) {
  return ref.watch(userRepositoryProvider).streamUser(uid);
});
