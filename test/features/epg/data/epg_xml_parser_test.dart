import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/features/epg/data/epg_xml_parser.dart';

String _xmlTime(DateTime dateTime) {
  final utc = dateTime.toUtc();
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${utc.year}${twoDigits(utc.month)}${twoDigits(utc.day)}'
      '${twoDigits(utc.hour)}${twoDigits(utc.minute)}'
      '${twoDigits(utc.second)} +0000';
}

void main() {
  test('groups programs by channel in local chronological order', () {
    final now = DateTime.now().toLocal();
    final currentStart = now.subtract(const Duration(minutes: 15));
    final currentStop = now.add(const Duration(minutes: 45));
    final earlierStart = now.subtract(const Duration(hours: 2));
    final earlierStop = now.subtract(const Duration(hours: 1));
    final upcomingStart = now.add(const Duration(hours: 2));
    final upcomingStop = now.add(const Duration(hours: 3));

    final xml = '''
<tv>
  <channel id="one"><display-name>Channel One</display-name></channel>
  <channel id="two"><display-name>Channel Two</display-name></channel>
  <programme channel="one" start="${_xmlTime(upcomingStart)}" stop="${_xmlTime(upcomingStop)}"><title>Upcoming</title></programme>
  <programme channel="one" start="${_xmlTime(currentStart)}" stop="${_xmlTime(currentStop)}"><title>Current</title></programme>
  <programme channel="one" start="${_xmlTime(earlierStart)}" stop="${_xmlTime(earlierStop)}"><title>Earlier</title></programme>
  <programme channel="two" start="${_xmlTime(currentStart)}" stop="${_xmlTime(currentStop)}"><title>Other channel</title></programme>
</tv>
''';

    final result = EpgXmlParser.parse(xml);
    final programs = result.epgByChannelName['channel one']!;
    final current = programs[1];

    expect(
      programs.map((program) => program.title),
      ['Earlier', 'Current', 'Upcoming'],
    );
    expect(result.epgByChannelName.keys, contains('channel two'));
    expect(current.isCurrent, isTrue);
    expect(current.localStart.isUtc, isFalse);
    expect(current.localStop.isUtc, isFalse);
    expect(current.duration, const Duration(minutes: 60));
    expect(current.endFormatted, isNotEmpty);
  });
}
