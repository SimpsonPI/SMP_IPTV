import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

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

    final matches = <EspnMatch>[];
    final seenIds = <String>{};

    for (final entry in EspnMatch.leagueSlugs.entries) {
      final leagueName = entry.key;
      final leagueSlug = entry.value;

      try {
        final url = Uri.parse(
          'https://site.api.espn.com/apis/site/v2/sports/soccer/$leagueSlug/scoreboard?dates=$dateStr',
        );

        final response = await http.get(url).timeout(
              const Duration(seconds: 15),
            );

        if (response.statusCode != 200) {
          continue;
        }

        final data = json.decode(
          utf8.decode(response.bodyBytes),
        ) as Map<String, dynamic>;

        final events = data['events'] as List? ?? [];
        debugPrint(
          '[ESPN] Liga: $leagueName | Data: $dateStr | Eventos: ${events.length}',
        );

        for (final event in events) {
          if (event is! Map) continue;

          final eventId = event['id']?.toString() ?? '';

          if (eventId.isNotEmpty && !seenIds.add(eventId)) {
            continue;
          }

          final competitions = event['competitions'] as List? ?? [];

          for (final competition in competitions) {
            if (competition is! Map) continue;

            final competitors = competition['competitors'] as List? ?? [];
            if (competitors.length < 2) continue;

            final home = competitors.firstWhere(
              (c) => c['homeAway'] == 'home',
              orElse: () => competitors.first,
            );

            final away = competitors.firstWhere(
              (c) => c['homeAway'] == 'away',
              orElse: () => competitors.last,
            );

            final dateValue = competition['date']?.toString() ??
                event['date']?.toString() ??
                '';

            final matchDate = DateTime.tryParse(dateValue);
            if (matchDate == null) continue;

            final status =
                competition['status']?['type']?['state']?.toString() ?? 'pre';

            matches.add(
              EspnMatch(
                homeTeam: home['team']?['displayName']?.toString() ?? '',
                awayTeam: away['team']?['displayName']?.toString() ?? '',
                league: leagueName,
                leagueSlug: leagueSlug,
                startTime: matchDate.toLocal(),
                status: status,
                homeScore: home['score']?.toString(),
                awayScore: away['score']?.toString(),
                homeLogo: home['team']?['logo']?.toString(),
                awayLogo: away['team']?['logo']?.toString(),
                displayClock:
                    competition['status']?['displayClock']?.toString(),
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('[ESPN] Erro em $leagueSlug: $e');
      }
    }

    debugPrint('[ESPN] Data $dateStr: ${matches.length} jogos');

    return matches;
  }

  static Future<List<Map<String, dynamic>>> fetchStandings(
      String leagueSlug) async {
    final url = Uri.parse(
        'https://site.api.espn.com/apis/v2/sports/soccer/$leagueSlug/standings');
    final response = await http.get(url);
    if (response.statusCode != 200) return [];

    final data =
        json.decode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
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
