import 'package:shared_preferences/shared_preferences.dart';

/// AI data disclosure consent (photo/prompt sent to the AI provider).
/// Genso's ATT request lived here too; it was ads-only and is not included.
class ConsentService {
  static const _aiConsentKey = 'ai_data_consent_v1';

  static Future<bool> hasAiConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_aiConsentKey) ?? false;
  }

  static Future<void> setAiConsent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_aiConsentKey, true);
  }
}
