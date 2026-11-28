import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../backend/backend.dart';
import '../widgets/pro_paywall_page.dart';

enum PaywallResult { notPresented, cancelled, purchased, restored, error }

class PaywallOutcome {
  const PaywallOutcome(this.result);

  final PaywallResult result;

  bool get wasPresented => result != PaywallResult.notPresented;
  bool get acquiredPro =>
      result == PaywallResult.purchased || result == PaywallResult.restored;
}

/// Coins + Unreel+. Balances live in `wallets/{uid}` and only Cloud
/// Functions write them. Until the store (RevenueCat) is integrated, the
/// purchase methods call the server's `mockPurchase*` callables, which are
/// on while the `ALLOW_MOCK_PURCHASES` param is true.
class PurchasesService {
  PurchasesService._();

  static DocumentReference<Map<String, dynamic>>? _wallet() {
    final uid = Backend.uid;
    if (uid == null) return null;
    return Backend.db.collection('wallets').doc(uid);
  }

  static int _coinsOf(Map<String, dynamic>? data) =>
      (data?['coins'] as num?)?.toInt() ?? 0;

  static bool _plusOf(Map<String, dynamic>? data) {
    final until = data?['unreelPlusUntil'];
    return until is Timestamp && until.toDate().isAfter(DateTime.now());
  }

  /// Re-subscribes on sign-in/out so the stream always follows the user.
  static Stream<T> _watchWallet<T>(T Function(Map<String, dynamic>?) read) {
    return FirebaseAuth.instance.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream<T>.value(read(null));
      return Backend.db
          .collection('wallets')
          .doc(user.uid)
          .snapshots()
          .map((d) => read(d.data()))
          .handleError((_) {});
    });
  }

  static Future<void> initialize() async {}
  static Future<void> login(String uid) async {}
  static Future<void> logout() async {}

  // ── Unreel+ ─────────────────────────────────────────────────────────────
  static Future<bool> isPro() async {
    try {
      return _plusOf((await _wallet()?.get())?.data());
    } catch (_) {
      return false;
    }
  }

  static Stream<bool> watchPro() => _watchWallet(_plusOf).distinct();

  static Future<void> purchasePro() async {
    await Backend.call('mockPurchaseUnreelPlus');
  }

  static Future<bool> restorePurchases() => isPro();

  /// Test tool: ends Unreel+ immediately.
  static Future<void> cancelPro() async {
    await Backend.call('mockCancelUnreelPlus');
  }

  static Future<PaywallOutcome> presentPaywall(BuildContext context) async {
    final result = await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<PaywallResult>(
        fullscreenDialog: true,
        builder: (_) => const ProPaywallPage(),
      ),
    );
    return PaywallOutcome(result ?? PaywallResult.cancelled);
  }

  // ── Coins ───────────────────────────────────────────────────────────────
  static Future<int> coinBalance() async {
    try {
      return _coinsOf((await _wallet()?.get())?.data());
    } catch (_) {
      return 0;
    }
  }

  static Stream<int> watchCoins() => _watchWallet(_coinsOf).distinct();

  static Future<void> purchaseCoins(int amount) async {
    await Backend.call('mockPurchaseCoins', {'coins': amount});
  }
}
