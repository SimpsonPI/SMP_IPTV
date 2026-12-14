class FootballMatch {
  final String title;
  final String time;
  List<Map<String, dynamic>> channels;
  final String groupName;

  FootballMatch({
    required this.title,
    required this.time,
    required this.channels,
    required this.groupName,
  });
}
