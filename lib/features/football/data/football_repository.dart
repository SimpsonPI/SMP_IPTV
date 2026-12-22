import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:iptv_player/features/football/data/espn_service.dart';
import 'package:iptv_player/features/football/data/football_models.dart';
import 'package:iptv_player/features/football/data/channel_matcher.dart';
import 'package:iptv_player/features/football/data/channel_ranker.dart';
import 'package:iptv_player/features/football/data/league_channel_table.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

class FootballRepository {
  final String server;
  final String username;
  final String password;
  final EpgXmlRepository _epgRepository = EpgXmlRepository();

  FootballRepository({
    this.server = '',
    this.username = '',
    this.password = '',
  });

  static const List<String> _priorityLeagues = [
    'Brasileirão Série A',
    'Premier League',
    'Champions League',
    'La Liga',
    'Serie A',
    'Bundesliga',
    'Ligue 1',
  ];

  Map<String, List<FootballMatch>> _sortGroups(
    Map<String, List<FootballMatch>> groups,
  ) {
    final keys = groups.keys.toList();
    keys.sort((a, b) {
      final pa = _priorityLeagues.indexWhere(
        (league) => a.toLowerCase().startsWith(league.toLowerCase()),
      );
      final pb = _priorityLeagues.indexWhere(
        (league) => b.toLowerCase().startsWith(league.toLowerCase()),
      );
      final ia = pa == -1 ? 999 : pa;
      final ib = pb == -1 ? 999 : pb;
      return ia.compareTo(ib);
    });
    final sorted = <String, List<FootballMatch>>{};
    for (final key in keys) {
      sorted[key] = groups[key]!;
    }
    return sorted;
  }

  Future<Map<String, List<FootballMatch>>> fetchMatches() async {
    await _epgRepository.loadEpg(forceRefresh: false);

    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));

    final results = await Future.wait([
      EspnService.fetchMatchesForDate(today),
      EspnService.fetchMatchesForDate(tomorrow),
    ]);

    final todayMatches = results[0];
    final tomorrowMatches = results[1];

    final iptvChannels = await _loadLiveChannels();

    final byGroup = <String, List<FootballMatch>>{};

    for (final espn in todayMatches) {
      final match = _toFootballMatch(espn, iptvChannels);
      byGroup.putIfAbsent(espn.league, () => []).add(match);
    }
    for (final espn in tomorrowMatches) {
      final match = _toFootballMatch(espn, iptvChannels);
      byGroup.putIfAbsent('${espn.league} (Amanhã)', () => []).add(match);
    }

    for (final list in byGroup.values) {
      list.sort((a, b) {
        final da = a.matchDate ?? DateTime.now();
        final db = b.matchDate ?? DateTime.now();
        return da.compareTo(db);
      });
    }

    return _sortGroups(byGroup);
  }

  Future<List<Map<String, dynamic>>> _loadLiveChannels() async {
    if (server.isEmpty) return [];
    final url =
        '$server/player_api.php?username=$username&password=$password&action=get_live_streams';
    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) return [];
    return List<Map<String, dynamic>>.from(json.decode(res.body) as List);
  }

  FootballMatch _toFootballMatch(
    EspnMatch espn,
    List<Map<String, dynamic>> iptvChannels,
  ) {
    // 1) Tenta por EPG (programa atual contém o nome do time)
    var channels = ChannelMatcher.matchByEpg(
      iptvChannels: iptvChannels,
      candidates: [espn.homeTeam, espn.awayTeam],
      epgRepository: _epgRepository,
    );

    // 2) Fallback: canais da tabela por liga/time
    if (channels.isEmpty) {
      final candidates = <String>[
        ...LeagueChannelTable.fallbackFor(
          league: espn.league,
          homeTeam: espn.homeTeam,
          awayTeam: espn.awayTeam,
        ),
      ];
      final match = ChannelMatcher.match(
        iptvChannels: iptvChannels,
        candidates: candidates,
        exactOnly: true,
      );
      channels = match.matched;
    }

    final ranked = ChannelRanker.rank(channels);

    return FootballMatch(
      title: '${espn.homeTeam} x ${espn.awayTeam}',
      time: _formatTime(espn.startTime),
      channels: ranked,
      groupName: espn.league,
      isLive: espn.isLive,
      score: (espn.homeScore != null && espn.awayScore != null)
          ? '${espn.homeScore} - ${espn.awayScore}'
          : null,
      homeTeam: espn.homeTeam,
      awayTeam: espn.awayTeam,
      homeLogo: espn.homeLogo,
      awayLogo: espn.awayLogo,
      broadcasterNames: const [],
      matchDate: espn.startTime,
      minute: espn.displayClock,
      round: espn.round,
      leagueSlug: espn.leagueSlug,
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
