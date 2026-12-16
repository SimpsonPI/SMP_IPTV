import 'package:xml/xml.dart';

import 'epg_models.dart';
import 'epg_time_parser.dart';

/// Resultado do parse de um XMLTV.
class EpgXmlParseResult {
  /// Programas agrupados por nome de canal (lowercase).
  final Map<String, List<EpgProgramItem>> epgByChannelName;

  /// Mapa id-do-canal (lowercase) -> nome-do-canal (lowercase).
  final Map<String, String> channelNameById;

  EpgXmlParseResult({
    required this.epgByChannelName,
    required this.channelNameById,
  });
}

/// Transforma o corpo XMLTV em um mapa de programação.
/// Não faz download nem cache — só parse.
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
