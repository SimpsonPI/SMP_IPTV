import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ChannelResolutionService {
  static const _key = 'channel_resolution_choice_v1';

  static Future<Map<String, String>> loadChoices() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};

    final Object? decoded;
    try {
      decoded = json.decode(raw);
    } on FormatException {
      return {};
    }
    if (decoded is! Map<String, dynamic>) return {};
    return decoded.map((key, value) => MapEntry(key, value.toString()));
  }

  static Future<void> saveChoice(String baseKey, String streamId) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await loadChoices();
    all[baseKey] = streamId;
    await prefs.setString(_key, json.encode(all));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
