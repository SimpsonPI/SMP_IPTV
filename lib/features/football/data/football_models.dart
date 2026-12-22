class FootballMatch {
  final String title;
  final String time;
  List<Map<String, dynamic>> channels;
  final String groupName;
  final bool isLive;
  final String status; // 'pre' | 'in' | 'post'
  final String? score;
  final String? homeTeam;
  final String? awayTeam;
  final String? homeLogo;
  final String? awayLogo;
  final List<String> broadcasterNames;
  final DateTime? matchDate;
  final String? minute;
  final String? round;
  final String? leagueSlug;

  FootballMatch({
    required this.title,
    required this.time,
    required this.channels,
    required this.groupName,
    this.isLive = false,
    this.status = 'pre',
    this.score,
    this.homeTeam,
    this.awayTeam,
    this.homeLogo,
    this.awayLogo,
    this.broadcasterNames = const [],
    this.matchDate,
    this.minute,
    this.round,
    this.leagueSlug,
  });
}
