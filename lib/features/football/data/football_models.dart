class FootballMatch {
  final String title;
  final String time;
  List<Map<String, dynamic>> channels;
  final String groupName;
  final bool isLive;
  final String? score;

  FootballMatch({
    required this.title,
    required this.time,
    required this.channels,
    required this.groupName,
    this.isLive = false,
    this.score,
  });
}