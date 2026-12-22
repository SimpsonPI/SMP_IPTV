import 'dart:convert';
import 'package:http/http.dart' as http;

class EspnMatch {
  final String homeTeam;
  final String awayTeam;
  final String league;
  final String? leagueSlug;
  final DateTime startTime;
  final String status; // 'pre' | 'in' | 'post'
  final String? homeScore;
  final String? awayScore;
  final String? homeLogo;
  final String? awayLogo;
  final String? displayClock;
  final String? round;

  EspnMatch({
    required this.homeTeam,
    required this.awayTeam,
    required this.league,
    this.leagueSlug,
    required this.startTime,
    required this.status,
    this.homeScore,
    this.awayScore,
    this.homeLogo,
    this.awayLogo,
    this.displayClock,
    this.round,
  });

  bool get isLive => status == 'in';

  static const Map<String, String> leagueSlugs = {
    'Brasileirão Série A': 'bra.1',
    'Premier League': 'eng.1',
    'La Liga': 'esp.1',
    'Champions League': 'uefa.champions',
    'Ligue 1': 'fra.1',
    'Bundesliga': 'ger.1',
    'Serie A': 'ita.1',
  };
}

class EspnService {
  static Future<List<EspnMatch>> fetchMatchesForDate(DateTime date) async {
    final dateStr =
        '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
    final url = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=$dateStr');
    final response = await http.get(url);
    if (response.statusCode != 200) return [];

    final data = json.decode(response.body) as Map<String, dynamic>;
    final events = data['events'] as List? ?? [];
    final matches = <EspnMatch>[];

    for (final e in events) {
      final competitions = e['competitions'] as List? ?? [];
      for (final competition in competitions) {
        final competitors = competition['competitors'] as List? ?? [];
        if (competitors.length < 2) continue;

        final home = competitors.firstWhere(
          (c) => c['homeAway'] == 'home',
          orElse: () => competitors[0],
        );
        final away = competitors.firstWhere(
          (c) => c['homeAway'] == 'away',
          orElse: () => competitors[1],
        );

        final status =
            competition['status']['type']['state']?.toString() ?? 'pre';
        final dateStr = competition['date']?.toString() ?? '';
        final date = DateTime.tryParse(dateStr);
        if (date == null) continue;
        final localDate = date.toLocal();

        String league = competition['altGameNote']?.toString() ?? '';
        if (league.isEmpty) {
          league = _prettifyLeague(e['season']?['slug']?.toString() ?? '');
        }
        if (league.isEmpty) league = 'FUTEBOL';

        final slug = _slugForLeague(league);
        final round = competition['notes']?.toString() ?? '';
        // Ignora jogos encerrados
        if (status == 'post') continue;
        matches.add(EspnMatch(
          homeTeam: home['team']['displayName']?.toString() ?? '',
          awayTeam: away['team']['displayName']?.toString() ?? '',
          league: league,
          leagueSlug: slug,
          startTime: localDate,
          status: status,
          homeScore: home['score']?.toString(),
          awayScore: away['score']?.toString(),
          homeLogo: home['team']['logo']?.toString(),
          awayLogo: away['team']['logo']?.toString(),
          displayClock: competition['status']?['displayClock']?.toString(),
          round: round.isEmpty ? null : round,
        ));
      }
    }
    return matches;
  }

  static String _prettifyLeague(String slug) {
    final lower = slug.toLowerCase();
    if (lower.contains('bra')) return 'Brasileirão Série A';
    if (lower.contains('premier')) return 'Premier League';
    if (lower.contains('champions')) return 'Champions League';
    if (lower.contains('europa-league')) return 'Europa League';
    if (lower.contains('esp')) return 'La Liga';
    if (lower.contains('fra')) return 'Ligue 1';
    if (lower.contains('ger')) return 'Bundesliga';
    if (lower.contains('ita')) return 'Serie A';
    return '';
  }

  static String? _slugForLeague(String league) {
    for (final entry in EspnMatch.leagueSlugs.entries) {
      if (entry.key.toLowerCase() == league.toLowerCase()) return entry.value;
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> fetchStandings(
      String leagueSlug) async {
    final url = Uri.parse(
        'https://site.api.espn.com/apis/v2/sports/soccer/$leagueSlug/standings');
    final response = await http.get(url);
    if (response.statusCode != 200) return [];

    final data = json.decode(response.body) as Map<String, dynamic>;
    final children = data['children'] as List? ?? [];
    if (children.isEmpty) return [];

    final standings = children[0]['standings'] as Map<String, dynamic>? ?? {};
    final entries = standings['entries'] as List? ?? [];

    final result = <Map<String, dynamic>>[];
    for (final entry in entries) {
      final team = entry['team'] as Map<String, dynamic>? ?? {};
      final stats = entry['stats'] as List? ?? [];
      int points = 0, played = 0, wins = 0, draws = 0, losses = 0, gd = 0;
      for (final s in stats) {
        final name = s['name']?.toString() ?? '';
        final value = (s['value'] as num?)?.toInt() ?? 0;
        switch (name) {
          case 'points':
            points = value;
            break;
          case 'gamesPlayed':
            played = value;
            break;
          case 'wins':
            wins = value;
            break;
          case 'ties':
            draws = value;
            break;
          case 'losses':
            losses = value;
            break;
          case 'pointDifferential':
            gd = value;
            break;
        }
      }
      result.add({
        'position': entry['stats']?.firstWhere(
              (s) => s['name'] == 'rank',
              orElse: () => {'value': 0},
            )['value'] ??
            0,
        'team': team['displayName']?.toString() ?? '',
        'logo': team['logo']?.toString() ?? '',
        'points': points,
        'played': played,
        'wins': wins,
        'draws': draws,
        'losses': losses,
        'gd': gd,
      });
    }
    return result;
  }
}
