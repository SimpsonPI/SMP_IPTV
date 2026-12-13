import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class FootballMatch {
  final String title;
  final String time;
  List<Map<String, dynamic>> channels; // REMOVIDO O FINAL AQUI
  final String groupName;

  FootballMatch({
    required this.title,
    required this.time,
    required this.channels,
    required this.groupName,
  });
}

class FootballRepository {
  final EpgXmlRepository _epgRepo = EpgXmlRepository();
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};

  final List<String> _adultKeywords = [
    'adulto',
    'xxx',
    'porn',
    'sex',
    'sexy',
    '18+',
    'erotic',
    'brazzers',
    'playboy',
    'for man',
    'redtraffic',
    'blowjob',
    'milf',
    'hentai',
    'shemale',
    'fetish',
    'bdsm',
    'hardcore',
    'onlyfans'
  ];

  bool _isAdultContent(String text) {
    final lower = text.toLowerCase();
    return _adultKeywords.any((k) => lower.contains(k));
  }

  Future<Map<String, List<FootballMatch>>> fetchMatches() async {
    final prefs = await SharedPreferences.getInstance();
    String server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (server.endsWith('/')) server = server.substring(0, server.length - 1);

    await _epgRepo.loadEpg(forceRefresh: false);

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

    Map<String, FootballMatch> matchMap = {};

    for (var ch in channels) {
      final channelName = ch['name']?.toString() ?? '';
      final categoryId = ch['category_id']?.toString() ?? '';
      final categoryName = catMap[categoryId] ?? '';

      if (ch['is_adult']?.toString() == '1' ||
          _isAdultContent(channelName) ||
          _isAdultContent(categoryName)) continue;

      final program = _epgRepo.getCurrentProgram(
        epgChannelId: ch['epg_channel_id']?.toString(),
        channelName: channelName,
      );

      if (program != null) {
        String title = program.title;
        final titleLower = title.toLowerCase();

        bool isMatch =
            (titleLower.contains(' x ') || titleLower.contains(' vs ')) &&
                !_isAdultContent(title);

        if (isMatch) {
          if (title.contains(' - '))
            title = title.split(' - ').first.trim();
          else if (title.contains(':')) title = title.split(':').first.trim();

          String groupName = categoryName;

          if (matchMap.containsKey(title)) {
            matchMap[title]!.channels.add(ch);
          } else {
            matchMap[title] = FootballMatch(
              title: title,
              time: program.startFormatted,
              channels: [ch],
              groupName: groupName,
            );
          }
        }
      }
    }

    final List<FootballMatch> finalMatches = [];

    for (var match in matchMap.values) {
      // Ordena: FHD primeiro, depois HD, depois SD
      match.channels.sort((a, b) {
        String nameA = a['name'].toString().toUpperCase();
        String nameB = b['name'].toString().toUpperCase();

        int scoreA = nameA.contains('FHD')
            ? 3
            : (nameA.contains('HD') ? 2 : (nameA.contains('SD') ? 1 : 0));
        int scoreB = nameB.contains('FHD')
            ? 3
            : (nameB.contains('HD') ? 2 : (nameB.contains('SD') ? 1 : 0));

        return scoreB.compareTo(scoreA);
      });

      // Pega apenas os 3 primeiros
      match.channels = match.channels.take(3).toList();
      finalMatches.add(match);
    }

    Map<String, List<FootballMatch>> matchesByGroup = {};
    for (var match in finalMatches) {
      if (!matchesByGroup.containsKey(match.groupName))
        matchesByGroup[match.groupName] = [];
      matchesByGroup[match.groupName]!.add(match);
    }

    return matchesByGroup;
  }
}
