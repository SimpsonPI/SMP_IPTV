class MatchModel {
  final String id;
  final String league;
  final String homeTeam;
  final String awayTeam;
  final DateTime startTime;
  final String status; // scheduled, live, finished
  final String? homeScore;
  final String? awayScore;
  final String? broadcastChannel; // Preenchido após cruzar com o EPG

  MatchModel({
    required this.id,
    required this.league,
    required this.homeTeam,
    required this.awayTeam,
    required this.startTime,
    required this.status,
    this.homeScore,
    this.awayScore,
    this.broadcastChannel,
  });

  factory MatchModel.fromEspnJson(Map<String, dynamic> json) {
    final competition = json['competitions'][0];
    final competitors = competition['competitors'] as List;

    // Identifica mandante e visitante
    final home = competitors.firstWhere((c) => c['homeAway'] == 'home');
    final away = competitors.firstWhere((c) => c['homeAway'] == 'away');

    return MatchModel(
      id: json['id'],
      league: json['season']['slug'] ?? 'Desconhecido',
      homeTeam: home['team']['displayName'],
      awayTeam: away['team']['displayName'],
      startTime: DateTime.parse(competition['date']),
      status: competition['status']['type']['state'], // 'pre', 'in', 'post'
      homeScore: home['score'],
      awayScore: away['score'],
    );
  }
}
