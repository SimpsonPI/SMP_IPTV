import 'dart:convert';
import 'package:http/http.dart' as http;

class TmdbService {
  static final Map<String, String?> _cache = {};

  static Future<String?> fetchPoster(String title) async {
    final key = '5d15298dea3becbd00d62f5dee9c142b';
    if (title.trim().isEmpty) return null;

    final cacheKey = title.trim().toLowerCase();
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey];

    try {
      final url = Uri.parse(
          'https://api.themoviedb.org/3/search/movie?api_key=$key&query=${Uri.encodeComponent(title)}&language=pt-BR');
      final res = await http.get(url);
      if (res.statusCode != 200) {
        _cache[cacheKey] = null;
        return null;
      }
      final data = json.decode(res.body) as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      if (results.isEmpty) {
        _cache[cacheKey] = null;
        return null;
      }
      final posterPath = results.first['poster_path']?.toString();
      if (posterPath == null || posterPath.isEmpty) {
        _cache[cacheKey] = null;
        return null;
      }
      final posterUrl = 'https://image.tmdb.org/t/p/w500$posterPath';
      _cache[cacheKey] = posterUrl;
      return posterUrl;
    } catch (_) {
      _cache[cacheKey] = null;
      return null;
    }
  }
}
