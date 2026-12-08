import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The form's text fields and category, kept on the phone until the application is sent. Photos are not kept.
class ApplicationDraft {
  static const _key = 'store_application_draft_v1';

  Future<Map<String, String>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map).cast<String, String>();
    } catch (_) {
      return {}; // a draft we cannot read is as good as none
    }
  }

  Future<void> save(Map<String, String> fields) async =>
      (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode(fields),
      );

  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(_key);
}
