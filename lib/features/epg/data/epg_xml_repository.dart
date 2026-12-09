import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EpgXmlRepository {
  static Map<String, List<Map<String, dynamic>>>? _cacheEpg;

  Future<Map<String, List<Map<String, dynamic>>>> fetchEpgXml() async {
    if (_cacheEpg != null && _cacheEpg!.isNotEmpty) return _cacheEpg!;

    final prefs = await SharedPreferences.getInstance();
    String server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (server.endsWith('/')) server = server.substring(0, server.length - 1);
    final url = Uri.parse('$server/xmltv.php?username=$username&password=$password');
    
    try {
      final response = await http.get(url, headers: {'User-Agent': 'Mozilla/5.0'});
      if (response.statusCode == 200) {
        final document = XmlDocument.parse(response.body);
        final Map<String, List<Map<String, dynamic>>> epgMap = {};
        Map<String, String> channelNames = {};

        for (var channel in document.findAllElements('channel')) {
          final id = channel.getAttribute('id') ?? '';
          final displayName = channel.findElements('display-name').firstOrNull?.innerText ?? '';
          channelNames[id] = displayName;
        }

        for (var programme in document.findAllElements('programme')) {
          final channelId = programme.getAttribute('channel') ?? '';
          final start = programme.getAttribute('start') ?? '';
          final title = programme.findElements('title').firstOrNull?.innerText ?? 'Sem título';

          if (channelNames.containsKey(channelId)) {
            final channelName = channelNames[channelId]!;
            if (!epgMap.containsKey(channelName)) epgMap[channelName] = [];
            
            String horaInicio = '00:00';
            if (start.length >= 12) horaInicio = '${start.substring(8, 10)}:${start.substring(10, 12)}';

            epgMap[channelName]!.add({'title': title, 'start': horaInicio});
          }
        }
        _cacheEpg = epgMap;
        return epgMap;
      }
    } catch (e) {
      print('Erro XMLTV: $e');
    }
    return {};
  }
}
