import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _keyLive = 'fav_live';
  static const String _keyMovies = 'fav_movies';
  static const String _keySeries = 'fav_series';

  static Future<List<String>> getFavorites(String type) async {
    final prefs = await SharedPreferences.getInstance();
    String key = type == 'live'
        ? _keyLive
        : (type == 'movies' ? _keyMovies : _keySeries);
    return prefs.getStringList(key) ?? [];
  }

  static Future<void> toggleFavorite(String type, String id) async {
    final prefs = await SharedPreferences.getInstance();
    String key = type == 'live'
        ? _keyLive
        : (type == 'movies' ? _keyMovies : _keySeries);
    List<String> favs = prefs.getStringList(key) ?? [];

    if (favs.contains(id)) {
      favs.remove(id);
    } else {
      favs.add(id);
    }
    await prefs.setStringList(key, favs);
  }
}
