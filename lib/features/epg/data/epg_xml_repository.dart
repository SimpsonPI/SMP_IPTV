import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'epg_models.dart';
import 'epg_xml_parser.dart';

export 'epg_models.dart';

class EpgXmlRepository {
  static Map<String, List<EpgProgramItem>>? _cacheEpg;
  static Map<String, String> _channelMap = {};

  Future<bool> loadEpg({bool forceRefresh = false}) async {
    if (!forceRefresh && _cacheEpg != null && _cacheEpg!.isNotEmpty) {
      return true;
    }

    final prefs = await SharedPreferences.getInstance();
    final server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    final baseServer = server.endsWith('/')
        ? server.substring(0, server.length - 1)
        : server;
    final url =
        Uri.parse('$baseServer/xmltv.php?username=$username&password=$password');

    try {
      final response =
          await http.get(url, headers: {'User-Agent': 'Mozilla/5.0'});
      if (response.statusCode == 200) {
        final parsed = EpgXmlParser.parse(response.body);
        _cacheEpg = parsed.epgByChannelName;
        _channelMap = parsed.channelNameById;
        return true;
      }
    } catch (_) {
      // falha silenciosa — chamadores caem no fallback
    }
    return false;
  }

  List<EpgProgramItem> getProgramsForChannel({
    String? epgChannelId,
    String? channelName,
  }) {
    if (_cacheEpg == null) return [];

    if (epgChannelId != null && epgChannelId.isNotEmpty) {
      final key = _channelMap[epgChannelId.toLowerCase()];
      if (key != null && _cacheEpg!.containsKey(key)) {
        return _cacheEpg![key]!;
      }
    }

    if (channelName != null) {
      final key = channelName.toLowerCase();
      if (_cacheEpg!.containsKey(key)) return _cacheEpg![key]!;
    }

    return [];
  }

  EpgProgramItem? getCurrentProgram({
    String? epgChannelId,
    String? channelName,
  }) {
    final programs = getProgramsForChannel(
      epgChannelId: epgChannelId,
      channelName: channelName,
    );
    if (programs.isEmpty) return null;

    final now = DateTime.now();
    for (final p in programs) {
      if (now.isAfter(p.start) && now.isBefore(p.stop)) {
        return p;
      }
    }
    return programs.first;
  }
}