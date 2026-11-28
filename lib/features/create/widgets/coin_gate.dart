import 'package:flutter/material.dart';

import '../../../core/services/purchases_service.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/unreel_format.dart';
import '../pages/coin_shop_page.dart';

/// Opens the coin shop full screen (product owner: no bottom sheet). Use
/// this everywhere instead of pushing [CoinShopPage] yourself.
Future<void> openCoinShop(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const CoinShopPage(),
    ),
  );
}

/// Where a tap on the CoinBalance pill goes: Unreel+ members get the coin
/// shop, everyone else gets the Unreel+ paywall.
Future<void> openCoinsOrPaywall(BuildContext context, {required bool isPlus}) {
  if (isPlus) return openCoinShop(context);
  return PurchasesService.presentPaywall(context);
}

/// Not enough coins: says so plainly ("Short on coins: 40 to go."), then
/// opens the coin shop (Unreel+ members) or the Unreel+ paywall (others).
Future<void> handleShortOnCoins(
  BuildContext context, {
  required bool isPlus,
  required int cost,
  required int balance,
}) async {
  final missing = (cost - balance).clamp(1, cost);
  showToast(
    context,
    'Short on coins: ${UnreelFormat.number(missing)} to go.',
    tone: ToastTone.warning,
    icon: null,
  );
  await openCoinsOrPaywall(context, isPlus: isPlus);
}
