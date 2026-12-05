import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:iptv_player/features/football/data/models/match_model.dart';
import 'package:iptv_player/features/epg/data/epg_repository.dart';

class FootballRepository {
  final EpgRepository _epgRepo = EpgRepository();

  Future<List<MatchModel>> fetchTodayMatches() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final url = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=$today');
    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception('Falha ao carregar jogos da ESPN');
    }

    final data = json.decode(response.body);
    final events = data['events'] as List? ?? [];

    List<MatchModel> matches =
        events.map((e) => MatchModel.fromEspnJson(e)).toList();
    final sportsChannels = await _getSportsChannels();

    for (var match in matches) {
      if (match.status == 'post') continue;

      for (var channel in sportsChannels) {
        final epgList =
            await _epgRepo.getShortEpg(channel['stream_id'].toString());

        if (epgList.isNotEmpty) {
          final currentShow = epgList[0]['title'].toString().toLowerCase();

          if (currentShow.contains(match.homeTeam.toLowerCase()) ||
              currentShow.contains(match.awayTeam.toLowerCase())) {
            match.availableChannels.add({
              'name': channel['name'],
              'streamId': channel['stream_id'].toString(),
            });
          }
        }
      }
    }

    matches.sort((a, b) => a.startTime.compareTo(b.startTime));
    return matches;
  }

  Future<List<Map<String, dynamic>>> _getSportsChannels() async {
    final categories = await _epgRepo.getCategories();

    final sportsCategories = categories.where((c) {
      final name = c['category_name'].toString().toLowerCase();
      return name.contains('esporte') ||
          name.contains('sport') ||
          name.contains('futebol') ||
          name.contains('premiere') ||
          name.contains('espn') ||
          name.contains('tnt');
    }).toList();

    List<Map<String, dynamic>> allChannels = [];
    for (var cat in sportsCategories) {
      final channels =
          await _epgRepo.getChannelsByCategory(cat['category_id'].toString());
      allChannels.addAll(channels);
    }
    return allChannels;
  }
}
