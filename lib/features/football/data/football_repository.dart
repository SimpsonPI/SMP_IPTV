import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class FootballMatch {
  final String title;
  final String time;
  final String channelName;
  final String channelId;
  final String streamId;
  final String groupName;
  final bool isLive;

  FootballMatch({
    required this.title,
    required this.time,
    required this.channelName,
    required this.channelId,
    required this.streamId,
    required this.groupName,
    required this.isLive,
  });
}

class FootballRepository {
  final EpgXmlRepository _epgRepo = EpgXmlRepository();
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};

  Future<Map<String, List<FootballMatch>>> fetchMatches() async {
    final prefs = await SharedPreferences.getInstance();
    String server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (server.endsWith('/')) server = server.substring(0, server.length - 1);

    await _epgRepo.loadEpg();

    final catRes = await http.get(
        Uri.parse(
            '$server/player_api.php?username=$username&password=$password&action=get_live_categories'),
        headers: headers);
    final cats = json.decode(catRes.body) as List;
    Map<String, String> catMap = {};
    for (var c in cats) {
      catMap[c['category_id'].toString()] = c['category_name'].toString();
    }

    final chRes = await http.get(
        Uri.parse(
            '$server/player_api.php?username=$username&password=$password&action=get_live_streams'),
        headers: headers);
    final channels = json.decode(chRes.body) as List;

    Map<String, List<FootballMatch>> matchesByGroup = {};

    for (var ch in channels) {
      final channelName = ch['name']?.toString() ?? '';
      final categoryId = ch['category_id']?.toString() ?? '';

      // Ignora canais que obviamente não são de esporte
      if (channelName.toLowerCase().contains('adulto')) continue;

      final program = _epgRepo.getCurrentProgram(
        epgChannelId: ch['epg_channel_id']?.toString(),
        channelName: channelName,
      );

      if (program != null) {
        String title = program.title;
        final titleLower = title.toLowerCase();

        // Verifica se é jogo
        bool isMatch = titleLower.contains(' x ') ||
            titleLower.contains(' vs ') ||
            titleLower.contains(' x') ||
            titleLower.contains('futebol:');

        if (isMatch) {
          // Limpeza do título (ex: "Bologna x Roma - Campeonato Italiano : Bologna x Roma" -> "Bologna x Roma")
          if (title.contains(' - ')) {
            title = title.split(' - ').first.trim();
          } else if (title.contains(':')) {
            title = title.split(':').first.trim();
          }

          // Tenta descobrir o nome do Campeonato a partir do título original
          String groupName = catMap[categoryId] ?? 'Outros Esportes';

          // Se o título original tinha "Campeonato Italiano", usamos ele como agrupador
          final originalTitleLower = program.title.toLowerCase();
          if (originalTitleLower.contains('campeonato')) {
            // Extrai o texto depois da palavra campeonato
            final match = RegExp(r'campeonato[^:,-]*', caseSensitive: false)
                .firstMatch(program.title);
            if (match != null) {
              groupName = match.group(0)!.trim().toUpperCase();
            }
          }

          final match = FootballMatch(
            title: title,
            time: program.startFormatted,
            channelName: channelName,
            channelId: categoryId,
            streamId: ch['stream_id'].toString(),
            groupName: groupName,
            isLive: true,
          );

          if (!matchesByGroup.containsKey(groupName))
            matchesByGroup[groupName] = [];

          // Evita duplicar o mesmo jogo no mesmo canal (ex: [H265])
          if (!matchesByGroup[groupName]!.any((m) =>
              m.title == match.title && m.channelName == match.channelName)) {
            matchesByGroup[groupName]!.add(match);
          }
        }
      }
    }

    return matchesByGroup;
  }
}
