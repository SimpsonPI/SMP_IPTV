import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class EpgXmlRepository {
  static Map<String, List<EpgProgramItem>>? _cacheEpg;
  static Map<String, String> _channelMap = {};

  // NOVO: Adicionado o forceRefresh para limpar o cache quando o usuário clicar em atualizar
  Future<bool> loadEpg({bool forceRefresh = false}) async {
    if (!forceRefresh && _cacheEpg != null && _cacheEpg!.isNotEmpty)
      return true;

    final prefs = await SharedPreferences.getInstance();
    String server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (server.endsWith('/')) server = server.substring(0, server.length - 1);
    final url =
        Uri.parse('$server/xmltv.php?username=$username&password=$password');

    try {
      final response =
          await http.get(url, headers: {'User-Agent': 'Mozilla/5.0'});
      if (response.statusCode == 200) {
        final document = XmlDocument.parse(response.body);
        final Map<String, List<EpgProgramItem>> epgMap = {};

        // Mapeia IDs dos canais
        for (var channel in document.findAllElements('channel')) {
          final id = channel.getAttribute('id') ?? '';
          final displayName =
              channel.findElements('display-name').firstOrNull?.innerText ?? '';
          _channelMap[id.toLowerCase()] = displayName.toLowerCase();
        }

        // Lê a programação
        for (var programme in document.findAllElements('programme')) {
          final channelId = programme.getAttribute('channel') ?? '';
          final startStr = programme.getAttribute('start') ?? '';
          final stopStr = programme.getAttribute('stop') ?? '';
          final title =
              programme.findElements('title').firstOrNull?.innerText ??
                  'Sem título';

          if (_channelMap.containsKey(channelId.toLowerCase())) {
            final channelName = _channelMap[channelId.toLowerCase()]!;
            if (!epgMap.containsKey(channelName)) epgMap[channelName] = [];

            // AQUI ESTÁ A CORREÇÃO DO FUSO HORÁRIO: Converter de UTC para Local
            DateTime startDt =
                DateTime.tryParse(startStr)?.toLocal() ?? DateTime.now();
            DateTime stopDt =
                DateTime.tryParse(stopStr)?.toLocal() ?? DateTime.now();

            String horaInicio =
                '${startDt.hour.toString().padLeft(2, '0')}:${startDt.minute.toString().padLeft(2, '0')}';

            epgMap[channelName]!.add(EpgProgramItem(
              title: title,
              startFormatted: horaInicio,
              start: startDt,
              stop: stopDt,
            ));
          }
        }

        _cacheEpg = epgMap;
        return true;
      }
    } catch (e) {
      print('Erro XMLTV: $e');
    }
    return false;
  }

  List<EpgProgramItem> getProgramsForChannel(
      {String? epgChannelId, String? channelName}) {
    if (_cacheEpg == null) return [];
    if (epgChannelId != null && epgChannelId.isNotEmpty) {
      final key = _channelMap[epgChannelId.toLowerCase()];
      if (key != null && _cacheEpg!.containsKey(key)) return _cacheEpg![key]!;
    }
    if (channelName != null) {
      final key = channelName.toLowerCase();
      if (_cacheEpg!.containsKey(key)) return _cacheEpg![key]!;
    }
    return [];
  }

  EpgProgramItem? getCurrentProgram(
      {String? epgChannelId, String? channelName}) {
    final programs = getProgramsForChannel(
        epgChannelId: epgChannelId, channelName: channelName);
    if (programs.isEmpty) return null;

    final now = DateTime.now();
    for (var p in programs) {
      if (now.isAfter(p.start) && now.isBefore(p.stop)) {
        return p;
      }
    }
    return programs.first; // Fallback
  }
}
