import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/home/models/home_item.dart';

class HistoryService {
  static const _keyContinue = 'home_continue_watching';
  static const _keyFavorites = 'home_my_list';

  Future<List<HomeItem>> getContinueWatching() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyContinue) ?? [];
    return raw.map((e) => _fromJson(jsonDecode(e))).toList();
  }

  Future<void> addContinueWatching(HomeItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyContinue) ?? [];
    final list = raw.map((e) => _fromJson(jsonDecode(e))).toList();
    list.removeWhere((e) => e.id == item.id && e.type == item.type);
    list.insert(0, item);
    final trimmed = list.take(15).toList();
    await prefs.setStringList(
      _keyContinue,
      trimmed.map((e) => jsonEncode(_toJson(e))).toList(),
    );
  }

  Future<List<HomeItem>> getMyList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyFavorites) ?? [];
    return raw.map((e) => _fromJson(jsonDecode(e))).toList();
  }

  Future<void> toggleMyList(HomeItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_keyFavorites) ?? [];
    final list = raw.map((e) => _fromJson(jsonDecode(e))).toList();
    final idx = list.indexWhere((e) => e.id == item.id && e.type == item.type);
    if (idx >= 0) {
      list.removeAt(idx);
    } else {
      list.insert(0, item);
    }
    await prefs.setStringList(
      _keyFavorites,
      list.map((e) => jsonEncode(_toJson(e))).toList(),
    );
  }

  Map<String, dynamic> _toJson(HomeItem i) => {
        'id': i.id,
        'title': i.title,
        'subtitle': i.subtitle,
        'imageUrl': i.imageUrl,
        'type': i.type,
        'streamUrl': i.streamUrl,
      };

  HomeItem _fromJson(Map<String, dynamic> m) => HomeItem(
        id: m['id'] ?? '',
        title: m['title'] ?? '',
        subtitle: m['subtitle'],
        imageUrl: m['imageUrl'],
        type: m['type'] ?? 'live',
        streamUrl: m['streamUrl'],
      );
}
