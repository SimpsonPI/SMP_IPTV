class FootballMatch {
  final String title;
  final String time;
  List<Map<String, dynamic>> channels;
  final String groupName;
  final bool isLive;
  final String? score;
  final String? homeTeam;
  final String? awayTeam;
  final String? homeLogo;
  final String? awayLogo;
  final List<String> broadcasterNames;

  FootballMatch({
    required this.title,
    required this.time,
    required this.channels,
    required this.groupName,
    this.isLive = false,
    this.score,
    this.homeTeam,
    this.awayTeam,
    this.homeLogo,
    this.awayLogo,
    this.broadcasterNames = const [],
  });
}