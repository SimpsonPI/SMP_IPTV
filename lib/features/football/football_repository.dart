import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/features/football/data/models/match_model.dart';

class FootballRepository {
  String _normalize(String text) {
    var str = text.toLowerCase();
    const withDia = 'ÀÁÂÃÄÅàáâãäåÒÓÔÕÖØòóôõöøÈÉÊËèéêëÇçÌÍÎÏìíîïÙÚÛÜùúûüÿÑñ';
    const withoutDia = 'AAAAAAaaaaaaOOOOOOooooooEEEEeeeeCcIIIIiiiiUUUUuuuuyNn';
    for (int i = 0; i < withDia.length; i++) {
      str = str.replaceAll(withDia[i], withoutDia[i]);
    }
    return str.replaceAll(RegExp(r'[^a-z0-9 ]'), '');
  }

  final List<String> adultKeywords = [
    'adulto',
    'xxx',
    'porn',
    'sex',
    'sexy',
    '18+',
    '18 ',
    'erotic',
    'brazzers',
    'playboy',
    'hot',
    'for man',
    'redtraffic',
    'anal',
    'ass',
    'blowjob',
    'blonde',
    'brunette',
    'milf',
    'hentai',
    'gay'
  ];

  bool _isAdultContent(String text) {
    final lower = text.toLowerCase();
    return adultKeywords.any((keyword) => lower.contains(keyword));
  }

  Future<Map<String, String>> _getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    String url = prefs.getString('url') ?? prefs.getString('server') ?? '';
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return {
      'url': url,
      'username': prefs.getString('username') ?? '',
      'password': prefs.getString('password') ?? '',
    };
  }

  Future<List<MatchModel>> fetchMatchesFromEpg() async {
    try {
      final creds = await _getCredentials();
      if (creds['url']!.isEmpty) return [];

      // 1. Busca as categorias
      final catRes = await http.get(Uri.parse(
          '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_live_categories'));
      if (catRes.statusCode != 200) return [];

      final categories = json.decode(catRes.body) as List;

      final sportCategories = categories.where((c) {
        final name = _normalize(c['category_name'].toString());
        return name.contains('sport') ||
            name.contains('esporte') ||
            name.contains('futebol') ||
            name.contains('premiere') ||
            name.contains('espn') ||
            name.contains('caze') ||
            name.contains('combate');
      }).toList();

      if (sportCategories.isEmpty) return [];

      // 2. Pega os canais dessas categorias
      final List<dynamic> sportChannels = [];
      for (var cat in sportCategories) {
        final chRes = await http.get(Uri.parse(
            '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_live_streams&category_id=${cat['category_id']}'));
        if (chRes.statusCode == 200) {
          sportChannels.addAll(json.decode(chRes.body));
        }
      }

      if (sportChannels.isEmpty) return [];

      final Map<String, MatchModel> matchMap = {};

      // 3. Busca o EPG de cada canal (em lotes)
      for (var i = 0; i < sportChannels.length; i += 15) {
        final batch = sportChannels.skip(i).take(15).toList();

        await Future.wait(batch.map((channel) async {
          if (_isAdultContent(channel['name'].toString())) return;

          final epgRes = await http.get(
              Uri.parse(
                  '${creds['url']}/player_api.php?username=${creds['username']}&password=${creds['password']}&action=get_short_epg&stream_id=${channel['stream_id']}&limit=2'),
              headers: {'User-Agent': 'Mozilla/5.0'});

          if (epgRes.statusCode == 200) {
            final data = json.decode(epgRes.body);
            List listings = data['epg_listings'] ?? [];

            if (listings.isNotEmpty) {
              String title = listings[0]['title'] ?? '';
              try {
                title = utf8.decode(base64.decode(title));
              } catch (_) {}

              final titleLower = title.toLowerCase();

              bool isMatch = titleLower.contains(' x ') ||
                  titleLower.contains(' vs ') ||
                  titleLower.contains(' x') ||
                  titleLower.contains('x ') ||
                  titleLower.contains('futebol:') ||
                  titleLower.contains('futebol ');

              if (isMatch &&
                  !titleLower.contains('jornal') &&
                  !titleLower.contains('debate')) {
                String time = '00:00';
                if (listings[0]['start'].toString().contains(' ')) {
                  time = listings[0]['start']
                      .toString()
                      .split(' ')[1]
                      .substring(0, 5);
                }

                if (matchMap.containsKey(title)) {
                  matchMap[title]!.channels.add(channel);
                } else {
                  matchMap[title] = MatchModel(
                    title: title,
                    time: time,
                    channels: [channel],
                  );
                }
              }
            }
          }
        }));
      }

      final matches = matchMap.values.toList();
      matches.sort((a, b) => a.time.compareTo(b.time));
      return matches;
    } catch (e) {
      return [];
    }
  }
}
