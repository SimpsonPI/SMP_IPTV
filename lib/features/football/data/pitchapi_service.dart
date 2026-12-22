import 'dart:convert';
import 'package:http/http.dart' as http;

class PitchApiService {
  static Future<List<Map<String, dynamic>>> fetchMatchesForDate(
      String apiKey, DateTime date) async {
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final url = Uri.parse('https://api.pitchapi.dev/v1/date/$dateStr');
    final res = await http.get(url, headers: {'X-API-KEY': apiKey});
    if (res.statusCode != 200) return [];
    final data = json.decode(res.body) as Map<String, dynamic>;
    final matches = data['data']?['matches'] as List? ?? [];
    return List<Map<String, dynamic>>.from(matches);
  }

  static Future<Map<String, dynamic>> fetchMatchStats(
      String apiKey, String matchId) async {
    final url = Uri.parse('https://api.pitchapi.dev/v1/matches/$matchId/stats');
    final res = await http.get(url, headers: {'X-API-KEY': apiKey});
    if (res.statusCode != 200) return {};
    final data = json.decode(res.body) as Map<String, dynamic>;
    final periods = data['data']?['periods'] as List? ?? [];
    final all = periods.firstWhere(
      (p) => p['period'] == 'All',
      orElse: () => null,
    );
    if (all == null) return {};

    final groups = all['groups'] as List? ?? [];
    final result = <String, dynamic>{};
    for (final g in groups) {
      final items = g['items'] as List? ?? [];
      for (final it in items) {
        result[it['key']?.toString() ?? ''] = {
          'title': it['title']?.toString() ?? '',
          'home': it['home']?.toString() ?? '0',
          'away': it['away']?.toString() ?? '0',
        };
      }
    }
    return result;
  }
}
