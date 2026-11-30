import 'dart:convert';
import 'package:http/http.dart' as http;

class XtreamService {
  static Future<bool> login({
    required String server,
    required String username,
    required String password,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$server/player_api.php?username=$username&password=$password',
        ),
      );

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      return data['user_info'] != null;
    } catch (_) {
      return false;
    }
  }

  static Future<List<dynamic>> getLiveCategories({
    required String server,
    required String username,
    required String password,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$server/player_api.php?username=$username&password=$password&action=get_live_categories',
      ),
    );

    return jsonDecode(response.body);
  }

  static Future<List<dynamic>> getLiveStreams({
    required String server,
    required String username,
    required String password,
    required String categoryId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$server/player_api.php?username=$username&password=$password&action=get_live_streams&category_id=$categoryId',
      ),
    );

    return jsonDecode(response.body);
  }

  static Future<dynamic> getShortEpg({
    required String server,
    required String username,
    required String password,
    required String streamId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$server/player_api.php?username=$username&password=$password&action=get_short_epg&stream_id=$streamId',
      ),
    );

    print(response.body);

    return response.body;
  }
}
