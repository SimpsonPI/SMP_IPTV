import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenFootballService {
  static const Map<String, String> leagueFiles = {
    'Premier League': 'en.1.json',
    'La Liga': 'es.1.json',
    'Serie A': 'it.1.json',
    'Bundesliga': 'de.1.json',
    'Ligue 1': 'fr.1.json',
    'Champions League': 'uefa.champions.json',
  };

  static Future<List<Map<String, dynamic>>> fetchStandings(
      String league) async {
    final file = leagueFiles[league];
    if (file == null) return [];
    final url = Uri.parse(
        'https://raw.githubusercontent.com/openfootball/football.json/master/2026-27/$file');
    final res = await http.get(url);
    if (res.statusCode != 200) return [];

    final data = json.decode(res.body) as Map<String, dynamic>;
    final matches = data['matches'] as List? ?? [];

    final stats = <String, Map<String, int>>{};
    for (final m in matches) {
      final t1 = m['team1']?.toString() ?? '';
      final t2 = m['team2']?.toString() ?? '';
      final score = m['score'] as Map<String, dynamic>? ?? {};
      final ft = score['ft'] as List? ?? [];
      if (t1.isEmpty || t2.isEmpty || ft.length < 2) continue;
      final g1 = (ft[0] as num?)?.toInt() ?? 0;
      final g2 = (ft[1] as num?)?.toInt() ?? 0;

      stats.putIfAbsent(t1,
          () => {'pts': 0, 'p': 0, 'w': 0, 'd': 0, 'l': 0, 'gf': 0, 'ga': 0});
      stats.putIfAbsent(t2,
          () => {'pts': 0, 'p': 0, 'w': 0, 'd': 0, 'l': 0, 'gf': 0, 'ga': 0});

      stats[t1]!['p'] = stats[t1]!['p']! + 1;
      stats[t2]!['p'] = stats[t2]!['p']! + 1;
      stats[t1]!['gf'] = stats[t1]!['gf']! + g1;
      stats[t1]!['ga'] = stats[t1]!['ga']! + g2;
      stats[t2]!['gf'] = stats[t2]!['gf']! + g2;
      stats[t2]!['ga'] = stats[t2]!['ga']! + g1;
      if (g1 > g2) {
        stats[t1]!['pts'] = stats[t1]!['pts']! + 3;
        stats[t1]!['w'] = stats[t1]!['w']! + 1;
        stats[t2]!['l'] = stats[t2]!['l']! + 1;
      } else if (g1 < g2) {
        stats[t2]!['pts'] = stats[t2]!['pts']! + 3;
        stats[t2]!['w'] = stats[t2]!['w']! + 1;
        stats[t1]!['l'] = stats[t1]!['l']! + 1;
      } else {
        stats[t1]!['pts'] = stats[t1]!['pts']! + 1;
        stats[t2]!['pts'] = stats[t2]!['pts']! + 1;
        stats[t1]!['d'] = stats[t1]!['d']! + 1;
        stats[t2]!['d'] = stats[t2]!['d']! + 1;
      }
    }

    final list = stats.entries.map((e) {
      final s = e.value;
      return {
        'team': e.key,
        'points': s['pts'] ?? 0,
        'played': s['p'] ?? 0,
        'wins': s['w'] ?? 0,
        'draws': s['d'] ?? 0,
        'losses': s['l'] ?? 0,
        'gd': (s['gf'] ?? 0) - (s['ga'] ?? 0),
      };
    }).toList();

    list.sort((a, b) {
      final p = (b['points'] as int).compareTo(a['points'] as int);
      if (p != 0) return p;
      return (b['gd'] as int).compareTo(a['gd'] as int);
    });

    for (var i = 0; i < list.length; i++) {
      list[i]['position'] = i + 1;
      list[i]['logo'] = '';
    }
    return list;
  }
}
