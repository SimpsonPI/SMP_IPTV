import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SeriesRepository {
  Future<Map<String, String>> _getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'url': prefs.getString('url') ?? '',
      'username': prefs.getString('username') ?? '',
      'password': prefs.getString('password') ?? '',
    };
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_series_categories',
    );
    final res = await http.get(url);
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(json.decode(res.body));
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getSeriesByCategory(
    String categoryId,
  ) async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_series&category_id=$categoryId',
    );
    final res = await http.get(url);
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(json.decode(res.body));
    }
    return [];
  }

  Future<Map<String, dynamic>> getSeriesInfo(String seriesId) async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_series_info&series_id=$seriesId',
    );
    final res = await http.get(url);
    if (res.statusCode == 200) {
      return json.decode(res.body);
    }
    return {};
  }
}
