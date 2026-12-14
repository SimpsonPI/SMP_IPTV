import 'dart:convert';
import 'package:http/http.dart' as http;

class EspnMatch {
  final String homeTeam;
  final String awayTeam;
  final String league;
  final DateTime startTime;
  final String status; // 'pre' | 'in' | 'post'
  final String? homeScore;
  final String? awayScore;

  EspnMatch({
    required this.homeTeam,
    required this.awayTeam,
    required this.league,
    required this.startTime,
    required this.status,
    this.homeScore,
    this.awayScore,
  });

  bool get isLive => status == 'in';
}

class EspnService {
  static Future<List<EspnMatch>> fetchTodayMatches() async {
    final today = DateTime.now();
    final dateStr = '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';

    try {
      final url = Uri.parse(
          'https://site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=$dateStr');
      final response = await http.get(url);
      if (response.statusCode != 200) return [];

      final data = json.decode(response.body);
      final events = data['events'] as List? ?? [];
      final List<EspnMatch> matches = [];

      for (final e in events) {
        try {
          final competitions = e['competitions'] as List?;
          if (competitions == null || competitions.isEmpty) continue;

          final competition = competitions[0];
          final competitors = competition['competitors'] as List?;
          if (competitors == null || competitors.length < 2) continue;

          final home = competitors.firstWhere(
              (c) => c['homeAway'] == 'home',
              orElse: () => competitors[0]);
          final away = competitors.firstWhere(
              (c) => c['homeAway'] == 'away',
              orElse: () => competitors[1]);

          final status = competition['status']['type']['state']?.toString() ?? 'pre';
          final date = DateTime.tryParse(competition['date']?.toString() ?? '');
          if (date == null) continue;

          final localDate = date.toLocal();
          if (localDate.year != today.year ||
              localDate.month != today.month ||
              localDate.day != today.day) continue;
          if (status == 'post') continue;

          String league = e['season']?['slug']?.toString() ?? 'FUTEBOL';
          if (league.contains('-')) league = league.split('-').last;
          league = league.toUpperCase();

          matches.add(EspnMatch(
            homeTeam: home['team']['displayName']?.toString() ?? '',
            awayTeam: away['team']['displayName']?.toString() ?? '',
            league: league,
            startTime: localDate,
            status: status,
            homeScore: home['score']?.toString(),
            awayScore: away['score']?.toString(),
          ));
        } catch (_) {}
      }
      return matches;
    } catch (_) {
      return [];
    }
  }
}