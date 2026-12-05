import 'package:shared_preferences/shared_preferences.dart';

class ParentalControlService {
  static const String _keyPin = 'parental_pin';
  static const String _keyEnabled = 'parental_enabled';
  static const String _keyBlockedMovies = 'blocked_movies';
  static const String _keyBlockedSeries = 'blocked_series';
  static const String _keyBlockedLive = 'blocked_live';
  static const String _keyAdultCategoryIds = 'adult_live_category_ids';

  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyEnabled) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, value);
  }

  Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPin) != null;
  }

  Future<bool> checkPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPin) == pin;
  }

  Future<void> setPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPin, pin);
  }

  Future<bool> canOpenAdultCategory(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final savedPin = prefs.getString(_keyPin);
    return savedPin != null && savedPin.isNotEmpty && savedPin == pin;
  }

  Future<List<String>> getAdultLiveCategoryIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyAdultCategoryIds) ?? <String>[];
  }

  Future<void> setAdultLiveCategoryIds(Iterable<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyAdultCategoryIds, ids.toSet().toList());
  }

  Future<List<String>> getBlockedCategories(String type) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_getKey(type)) ?? [];
  }

  Future<void> toggleBlockedCategory(String type, String categoryId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getBlockedCategories(type);
    if (list.contains(categoryId)) {
      list.remove(categoryId);
    } else {
      list.add(categoryId);
    }
    await prefs.setStringList(_getKey(type), list);
  }

  String _getKey(String type) {
    if (type == 'movies') return _keyBlockedMovies;
    if (type == 'series') return _keyBlockedSeries;
    return _keyBlockedLive;
  }
}
