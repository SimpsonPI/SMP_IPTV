import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EpgRepository {
  Future<Map<String, String>> _getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'url': prefs.getString('url') ?? '',
      'username': prefs.getString('username') ?? '',
      'password': prefs.getString('password') ?? '',
    };
  }

  // Busca as categorias de TV ao vivo
  Future<List<Map<String, dynamic>>> getCategories() async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_live_categories',
    );
    final res = await http.get(url);
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(json.decode(res.body));
    }
    return [];
  }

  // Busca os canais de uma categoria específica
  Future<List<Map<String, dynamic>>> getChannelsByCategory(
    String categoryId,
  ) async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_live_streams&category_id=$categoryId',
    );
    final res = await http.get(url);
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(json.decode(res.body));
    }
    return [];
  }

  // Busca o EPG atual e o próximo para um canal específico (limit=2)
  Future<List<Map<String, dynamic>>> getShortEpg(String streamId) async {
    final creds = await _getCredentials();
    final url = Uri.parse(
      '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_short_epg&stream_id=$streamId&limit=2',
    );
    final res = await http.get(url);

    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      final listings = data['epg_listings'] as List? ?? [];

      // Decodifica o Base64 do título e da descrição que a Xtream envia
      return listings.map((item) {
        String title = item['title'] ?? '';
        String description = item['description'] ?? '';

        try {
          title = utf8.decode(base64.decode(title));
          description = utf8.decode(base64.decode(description));
        } catch (e) {
          // Se não for base64 válido, mantém o texto original
        }

        return {
          'title': title,
          'description': description,
          'start': item['start'] ?? '',
          'end': item['end'] ?? '',
        };
      }).toList();
    }
    return [];
  }
}
