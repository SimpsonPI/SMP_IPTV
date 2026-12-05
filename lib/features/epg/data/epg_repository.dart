import 'dart:convert';
import 'package:http/http.dart' as http;

class EpgRepository {
  static const _headers = {
    'User-Agent': 'Mozilla/5.0',
    'Accept': 'application/json'
  };
  Uri _api(String server, String username, String password,
      Map<String, String> query) {
    final base = server.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base/player_api.php').replace(queryParameters: {
      'username': username,
      'password': password,
      ...query
    });
  }

  dynamic _decode(http.Response r) {
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    return jsonDecode(r.body);
  }

  String _text(dynamic v) {
    if (v == null) return '';
    final s = v.toString();
    try {
      return utf8.decode(base64.decode(base64.normalize(s)));
    } catch (_) {
      return s;
    }
  }

  Future<List<Map<String, dynamic>>> getAllChannels(
      String server, String username, String password) async {
    final d = _decode(await http.get(
        _api(server, username, password, {'action': 'get_live_streams'}),
        headers: _headers));
    return (d as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getEpg(
      String server, String username, String password, String streamId,
      {int limit = 48}) async {
    dynamic d;
    try {
      d = _decode(await http.get(
          _api(server, username, password,
              {'action': 'get_simple_data_table', 'stream_id': streamId}),
          headers: _headers));
    } catch (_) {
      d = _decode(await http.get(
          _api(server, username, password, {
            'action': 'get_short_epg',
            'stream_id': streamId,
            'limit': '$limit'
          }),
          headers: _headers));
    }
    final listings = d is Map
        ? (d['epg_listings'] as List? ?? const [])
        : (d as List? ?? const []);
    return listings.whereType<Map>().map((raw) {
      final e = Map<String, dynamic>.from(raw);
      return <String, dynamic>{
        'title': _text(e['title']),
        'description': _text(e['description']),
        'start': e['start'] ?? e['start_timestamp'] ?? '',
        'end': e['end'] ?? e['stop_timestamp'] ?? ''
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getShortEpg(
          String server, String username, String password, String streamId,
          {int limit = 48}) =>
      getEpg(server, username, password, streamId, limit: limit);
}
