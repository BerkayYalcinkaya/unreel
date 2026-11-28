import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/purchases_service.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../profile/data/user_repository.dart';

/// Current user's coin balance (mock; RevenueCat `GCN` in Genso).
final coinBalanceProvider = StreamProvider<int>((ref) {
  ref.watch(authStateProvider);
  return PurchasesService.watchCoins();
});

/// Pro subscription state (mock; RevenueCat entitlement in Genso).
final revenueCatProProvider = StreamProvider<bool>((ref) {
  ref.watch(authStateProvider);
  return PurchasesService.watchPro();
});

/// Whether the current user has an active Pro subscription.
final isProProvider = Provider<bool>((ref) {
  return ref.watch(revenueCatProProvider).valueOrNull ?? false;
});

/// Whether the coin badge should be shown.
final showCoinBadgeProvider = Provider<bool>((ref) {
  final isPro = ref.watch(isProProvider);
  final coins = ref.watch(coinBalanceProvider).valueOrNull ?? 0;
  return isPro || coins > 0;
});

/// Repository reference for coin operations.
final coinUserRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(),
);
