import 'package:shared_preferences/shared_preferences.dart';

/// Whether this install has already shown the first-launch guide.
class OnboardingSeen {
  OnboardingSeen(this._prefs);
  final SharedPreferences _prefs;

  static const _key = 'onboarding_seen_v1';

  bool get seen => _prefs.getBool(_key) ?? false;

  Future<void> markSeen() => _prefs.setBool(_key, true);
}
