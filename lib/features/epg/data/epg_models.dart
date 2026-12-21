import 'epg_time_parser.dart';

class EpgProgramItem {
  final String title;
  final String startFormatted;
  final DateTime start;
  final DateTime stop;
  final String? description;
  final String? imageUrl;

  EpgProgramItem({
    required this.title,
    required this.startFormatted,
    required this.start,
    required this.stop,
    this.description,
    this.imageUrl,
  });

  DateTime get localStart => start.toLocal();

  DateTime get localStop => stop.toLocal();

  String get endFormatted => EpgTimeParser.formatHour(localStop);

  Duration get duration {
    final value = localStop.difference(localStart);
    return value.isNegative ? Duration.zero : value;
  }

  bool get isCurrent {
    final now = DateTime.now().toLocal();
    return !now.isBefore(localStart) && now.isBefore(localStop);
  }
}
