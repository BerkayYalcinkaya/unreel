import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';


/// Uses only Apple's system review request. No custom stars, filtering, or
/// review gating is presented to the user.
class RatingService {
  RatingService._();

  static final RatingService instance = RatingService._();
  static const _lastRequestKey = 'rating_last_request_at_v1';

  // Genso read these from Remote Config; defaults were the same values.
  static const bool _ratingEnabled = true;
  static const Duration _ratingMinUsage = Duration(minutes: 2);
  static const Duration _ratingCooldown = Duration(days: 7);

  final DateTime _sessionStartedAt = DateTime.now();
  bool _requestInProgress = false;

  Future<bool> maybeRequestReview({required bool Function() canPresent}) async {
    if (_requestInProgress) return false;
    if (!_ratingEnabled ||
        DateTime.now().difference(_sessionStartedAt) < _ratingMinUsage ||
        !canPresent()) {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    final lastMillis = prefs.getInt(_lastRequestKey);
    if (lastMillis != null &&
        DateTime.now().difference(
              DateTime.fromMillisecondsSinceEpoch(lastMillis),
            ) <
            _ratingCooldown) {
      return false;
    }

    _requestInProgress = true;
    try {
      final review = InAppReview.instance;
      if (!await review.isAvailable() || !canPresent()) return false;
      await review.requestReview();
      await prefs.setInt(
        _lastRequestKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      return true;
    } finally {
      _requestInProgress = false;
    }
  }
}
