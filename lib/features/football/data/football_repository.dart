import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/football/data/channel_ranker.dart';
import 'package:iptv_player/features/football/data/espn_service.dart';
import 'package:iptv_player/features/football/data/football_models.dart';
import 'package:iptv_player/features/football/data/match_detector.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:iptv_player/features/football/data/football_models.dart';

class FootballRepository {
  final EpgXmlRepository _epgRepo = EpgXmlRepository();
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};

  Future<Map<String, List<FootballMatch>>> fetchMatches() async {
    final prefs = await SharedPreferences.getInstance();
    String server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (server.endsWith('/')) server = server.substring(0, server.length - 1);

    await _epgRepo.loadEpg(forceRefresh: false);

    // 1. ESPN: lista real dos jogos de hoje
    final espnMatches = await EspnService.fetchTodayMatches();

    // 2. Canais do IPTV
    final catRes = await http.get(
      Uri.parse('$server/player_api.php?username=$username&password=$password&action=get_live_categories'),
      headers: headers,
    );
    final cats = json.decode(catRes.body) as List;
    final Map<String, String> catMap = {};
    for (var c in cats) {
      catMap[c['category_id'].toString()] = c['category_name'].toString();
    }

    final chRes = await http.get(
      Uri.parse('$server/player_api.php?username=$username&password=$password&action=get_live_streams'),
      headers: headers,
    );
    final channels = json.decode(chRes.body) as List;

    // 3. Index EPG: par de times -> canais que transmitem
    final Map<String, List<Map<String, dynamic>>> epgIndex = {};
    final Map<String, FootballMatch> epgOnlyMatches = {};
    final now = DateTime.now();

    for (final ch in channels) {
      final channelName = ch['name']?.toString() ?? '';
      final categoryId = ch['category_id']?.toString() ?? '';
      final categoryName = catMap[categoryId] ?? '';

      if (ch['is_adult']?.toString() == '1' ||
          AdultFilter.isAdult(channelName) ||
          AdultFilter.isAdult(categoryName)) {
        continue;
      }

      final programs = _epgRepo.getProgramsForChannel(
        epgChannelId: ch['epg_channel_id']?.toString(),
        channelName: channelName,
      );

      for (final program in programs) {
        final sameDay = program.start.year == now.year &&
            program.start.month == now.month &&
            program.start.day == now.day;
        if (!sameDay) continue;
        if (program.stop.isBefore(now)) continue;
        if (!MatchDetector.isMatch(program.title)) continue;

        final cleanTitle = MatchDetector.cleanTitle(program.title);
        final key = _normalizeTeamPair(cleanTitle);
        if (key == null) continue;

        epgIndex.putIfAbsent(key, () => []).add(ch);

        if (!epgOnlyMatches.containsKey(cleanTitle)) {
          epgOnlyMatches[cleanTitle] = FootballMatch(
            title: cleanTitle,
            time: program.startFormatted,
            channels: [ch],
            groupName: categoryName,
            isLive: program.start.isBefore(now),
          );
        }
      }
    }

    // 4. Monta resultado a partir da ESPN, ligando canais do IPTV
    final Map<String, FootballMatch> result = {};
    final Set<String> espnKeys = {};

    for (final espn in espnMatches) {
      final espnTitle = '${espn.homeTeam} x ${espn.awayTeam}';
      final key = _normalizeTeamPair(espnTitle);
      if (key != null) espnKeys.add(key);

      final channelsForMatch =
          key != null ? (epgIndex[key] ?? <Map<String, dynamic>>[]) : <Map<String, dynamic>>[];

      final isLive = espn.status == 'in';
      final scoreText = isLive && espn.homeScore != null && espn.awayScore != null
          ? '${espn.homeScore} - ${espn.awayScore}'
          : null;

      result[espnTitle] = FootballMatch(
        title: espnTitle,
        time: _formatTime(espn.startTime),
        channels: List.from(channelsForMatch),
        groupName: espn.league,
        isLive: isLive,
        score: scoreText,
      );
    }

    // 5. Fallback: jogos do EPG que não estão na ESPN (sem duplicar)
    for (final entry in epgOnlyMatches.entries) {
      final key = _normalizeTeamPair(entry.key);
      if (key != null && espnKeys.contains(key)) continue;
      result[entry.key] = entry.value;
    }

    // 6. Rankeia canais e agrupa por competição
    final Map<String, List<FootballMatch>> grouped = {};
    for (final match in result.values) {
      match.channels = ChannelRanker.rank(match.channels);
      grouped.putIfAbsent(match.groupName, () => []).add(match);
    }

    // 7. Ordena: ao vivo primeiro, depois por horário
    for (final list in grouped.values) {
      list.sort((a, b) {
        if (a.isLive && !b.isLive) return -1;
        if (!a.isLive && b.isLive) return 1;
        return a.time.compareTo(b.time);
      });
    }

    return grouped;
  }

  String _normalize(String text) {
    var str = text.toLowerCase();
    const withDia = 'àáâãäåòóôõöøèéêëçìíîïùúûüÿñ';
    const withoutDia = 'aaaaaaooooooeeeeciiiiuuuuyn';
    for (int i = 0; i < withDia.length; i++) {
      str = str.replaceAll(withDia[i], withoutDia[i]);
    }
    return str.replaceAll(RegExp(r'[^a-z0-9 ]'), '').trim();
  }

  String? _normalizeTeamPair(String title) {
    final parts = title.split(RegExp(r'\s+[xXvV][sS]?\s+'));
    if (parts.length != 2) return null;
    final a = _normalize(parts[0]).replaceAll(' ', '');
    final b = _normalize(parts[1]).replaceAll(' ', '');
    if (a.isEmpty || b.isEmpty) return null;
    return a.compareTo(b) < 0 ? '${a}_${b}' : '${b}_${a}';
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}