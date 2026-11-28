import 'package:flutter_test/flutter_test.dart';
import 'package:unreel/core/config/app_constants.dart';

/// The app mirrors functions/src/pricing.ts; these must match the server
/// (functions/test/unit.test.ts "full price list" and "reel durations").
void main() {
  test('default-length price equals the listed coins', () {
    for (final m in AppConstants.reelModels) {
      expect(m.coinsFor(m.defaultSeconds), m.coins, reason: m.id);
    }
  });

  test('longer reels match the server', () {
    expect(AppConstants.reelModelById('h3-max').coinsFor(10), 191);
    expect(AppConstants.reelModelById('kling-3-pro').coinsFor(10), 401);
    expect(AppConstants.reelModelById('veo-3.1').durations, [4, 6, 8]);
    expect(AppConstants.reelModelById('veo-3.1').defaultSeconds, 6);
  });
}
