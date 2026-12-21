import 'dart:convert';
import 'package:http/http.dart' as http;

class XtreamService {
  static const Map<String, String> _headers = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
  };

  static Future<String> getFullXmltv({
    required String server,
    required String username,
    required String password,
  }) async {
    final baseServer =
        server.endsWith('/') ? server.substring(0, server.length - 1) : server;
    final uri = Uri.parse('$baseServer/xmltv.php').replace(
      queryParameters: {
        'username': username,
        'password': password,
      },
    );
    final response = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(minutes: 5));
    if (response.statusCode != 200) {
      throw Exception(
          'XMLTV request failed with status ${response.statusCode}');
    }
    if (response.body.trim().isEmpty) {
      throw const FormatException('XMLTV response is empty');
    }
    return response.body;
  }

  static Future<Map<String, dynamic>> getVodInfo({
    required String server,
    required String username,
    required String password,
    required String vodId,
  }) async {
    final url =
        '$server/player_api.php?username=$username&password=$password&action=get_vod_info&vod_id=$vodId';
    final response = await http.get(Uri.parse(url), headers: _headers);
    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    }
    return {};
  }

  static Future<Map<String, dynamic>> getSeriesInfo({
    required String server,
    required String username,
    required String password,
    required String seriesId,
  }) async {
    final url =
        '$server/player_api.php?username=$username&password=$password&action=get_series_info&series_id=$seriesId';
    final response = await http.get(Uri.parse(url), headers: _headers);
    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    }
    return {};
  }

  // 1. LOGIN
  static Future<bool> login({
    required String server,
    required String username,
    required String password,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$server/player_api.php?username=$username&password=$password'),
        headers: _headers,
      );
      if (response.statusCode != 200) return false;
      final data = jsonDecode(response.body);
      return data['user_info'] != null;
    } catch (_) {
      return false;
    }
  }

  // 2. CATEGORIAS
  static Future<List<Map<String, dynamic>>> getVodStreams({
    required String server,
    required String username,
    required String password,
  }) async {
    final response = await http.get(
      Uri.parse('$server/player_api.php').replace(
        queryParameters: {
          'username': username,
          'password': password,
          'action': 'get_vod_streams',
        },
      ),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('VOD request failed with status ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    if (data is! List) {
      throw const FormatException('VOD response is not a list');
    }
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  static Future<List<dynamic>> getLiveCategories({
    required String server,
    required String username,
    required String password,
  }) async {
    final response = await http.get(
      Uri.parse(
          '$server/player_api.php?username=$username&password=$password&action=get_live_categories'),
      headers: _headers,
    );
    return jsonDecode(response.body);
  }

  // 3. CANAIS
  static Future<List<dynamic>> getLiveStreams({
    required String server,
    required String username,
    required String password,
    required String categoryId,
  }) async {
    final baseUrl =
        '$server/player_api.php?username=$username&password=$password&action=get_live_streams';
    final url =
        categoryId.isEmpty ? baseUrl : '$baseUrl&category_id=$categoryId';
    final response = await http.get(Uri.parse(url), headers: _headers);
    return jsonDecode(response.body);
  }

  // 4. EPG (Grade de Programação)
  static Future<List<dynamic>> getEpg({
    required String server,
    required String username,
    required String password,
    required String streamId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$server/player_api.php?username=$username&password=$password&action=get_simple_data_table&stream_id=$streamId'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data['epg_listings'] is List) {
          return data['epg_listings'];
        }
      }
    } catch (e) {
      print('Erro no get_simple_data_table ($streamId): $e');
    }
    return [];
  }

  // 5. DECODIFICAR BASE64
  static String decodeEpgTitle(String title) {
    if (title.isEmpty) return title;
    try {
      return utf8.decode(base64.decode(base64.normalize(title)));
    } catch (_) {
      return title;
    }
  }

  // 6. FUTEBOL HOJE (Busca os jogos nos canais de esporte)
  static Future<List<Map<String, dynamic>>> getFootballMatches({
    required String server,
    required String username,
    required String password,
  }) async {
    final List<Map<String, dynamic>> matches = [];
    // IDs das categorias de esporte do seu provedor (SporTV, ESPN, Premiere, etc.)
    const List<String> sportCategoryIds = [
      '5',
      '96',
      '199',
      '200',
      '212',
      '179',
      '226',
      '195',
      '154'
    ];

    for (var catId in sportCategoryIds) {
      try {
        final channels = await getLiveStreams(
          server: server,
          username: username,
          password: password,
          categoryId: catId,
        );

        for (var channel in channels) {
          final streamId = channel['stream_id'].toString();
          final channelName = (channel['name'] ?? '').toString();

          if (channelName.toLowerCase().contains('adult') ||
              channelName.toLowerCase().contains('xxx')) continue;

          final epg = await getEpg(
            server: server,
            username: username,
            password: password,
            streamId: streamId,
          );

          for (var program in epg) {
            final rawTitle = program['title']?.toString() ?? '';
            final title = decodeEpgTitle(rawTitle);
            final start = program['start']?.toString() ?? '';
            final end = program['end']?.toString() ?? '';

            String time = '--:--';
            if (start.contains(' ')) {
              final parts = start.split(' ');
              if (parts.length > 1 && parts[1].length >= 5)
                time = parts[1].substring(0, 5);
            }

            matches.add({
              'channel_name': channelName,
              'stream_id': streamId,
              'title': title,
              'start': start,
              'end': end,
              'time': time,
            });
          }
        }
      } catch (e) {
        print('Erro na categoria $catId: $e');
      }
    }

    matches.sort((a, b) =>
        (a['start'] ?? '').toString().compareTo((b['start'] ?? '').toString()));
    return matches;
  }
}
