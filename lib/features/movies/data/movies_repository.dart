import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MoviesRepository {
  Future<Map<String, String>> _getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'url': prefs.getString('url') ?? '', // Ajuste se necessário
      'username': prefs.getString('username') ?? '',
      'password': prefs.getString('passwordS') ?? '',
    };
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_vod_categories',
    );
    final res = await http.get(url);
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(json.decode(res.body));
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getMoviesByCategory(
    String categoryId,
  ) async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_vod_streams&category_id=$categoryId',
    );
    final res = await http.get(url);
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(json.decode(res.body));
    }
    return [];
  }

  Future<String> buildMovieUrl(String streamId, String extension) async {
    final creds = await _getCredentials();
    return '${creds['url']}/movie/${creds['username']}/${creds['password']}/$streamId.$extension';
  }
}
