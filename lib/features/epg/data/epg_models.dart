class EpgProgramItem {
  final String title;
  final String startFormatted;
  final DateTime start;
  final DateTime stop;

  EpgProgramItem({
    required this.title,
    required this.startFormatted,
    required this.start,
    required this.stop,
  });
}