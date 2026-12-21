import 'package:xml/xml.dart';

import 'epg_models.dart';
import 'epg_time_parser.dart';

class EpgXmlParseResult {
  final Map<String, List<EpgProgramItem>> epgByChannelName;
  final Map<String, String> channelNameById;

  EpgXmlParseResult({
    required this.epgByChannelName,
    required this.channelNameById,
  });
}

class EpgXmlParser {
  static EpgXmlParseResult parse(String xmlBody) {
    final document = XmlDocument.parse(xmlBody);
    final Map<String, String> channelMap = {};
    final Map<String, List<EpgProgramItem>> epgMap = {};

    for (var channel in document.findAllElements('channel')) {
      final id = channel.getAttribute('id') ?? '';
      final displayName =
          channel.findElements('display-name').firstOrNull?.innerText ?? '';
      channelMap[id.toLowerCase()] = displayName.toLowerCase();
    }

    for (var programme in document.findAllElements('programme')) {
      final channelId = programme.getAttribute('channel') ?? '';
      final startStr = programme.getAttribute('start') ?? '';
      final stopStr = programme.getAttribute('stop') ?? '';
      final title = programme.findElements('title').firstOrNull?.innerText ??
          'Sem título';
      final desc = programme.findElements('desc').firstOrNull?.innerText.trim();
      final icon = programme
          .findElements('icon')
          .firstOrNull
          ?.getAttribute('src')
          ?.trim();

      final key = channelId.toLowerCase();
      if (!channelMap.containsKey(key)) continue;

      final channelName = channelMap[key]!;
      epgMap.putIfAbsent(channelName, () => []);

      final startDt = EpgTimeParser.parse(startStr).toLocal();
      final stopDt = EpgTimeParser.parse(stopStr).toLocal();
      final horaInicio = EpgTimeParser.formatHour(startDt);

      epgMap[channelName]!.add(EpgProgramItem(
        title: title,
        startFormatted: horaInicio,
        start: startDt,
        stop: stopDt,
        description: (desc == null || desc.isEmpty) ? null : desc,
        imageUrl: (icon == null || icon.isEmpty) ? null : icon,
      ));
    }

    for (final programs in epgMap.values) {
      programs.sort((a, b) => a.localStart.compareTo(b.localStart));
    }

    return EpgXmlParseResult(
      epgByChannelName: epgMap,
      channelNameById: channelMap,
    );
  }
}
