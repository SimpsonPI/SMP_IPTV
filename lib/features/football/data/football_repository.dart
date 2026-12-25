import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:iptv_player/features/football/data/espn_service.dart';
import 'package:iptv_player/features/football/data/football_models.dart';
import 'package:iptv_player/features/football/data/channel_matcher.dart';
import 'package:iptv_player/features/football/data/channel_ranker.dart';
import 'package:iptv_player/features/football/data/league_channel_table.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:flutter/foundation.dart';
import 'bzzoiro_service.dart';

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
    try {
      await _epgRepository.loadEpg(forceRefresh: false);
    } catch (e) {
      debugPrint('EPG indisponível: $e');
    }

    final today = DateTime.now();

    // Consulta hoje e os próximos 7 dias.
    final dates = List.generate(
      8,
      (index) => DateTime(
        today.year,
        today.month,
        today.day + index,
      ),
    );

    final results = await Future.wait(
      dates.map(EspnService.fetchMatchesForDate),
    );

    List<Map<String, dynamic>> iptvChannels = [];

    try {
      iptvChannels = await _loadLiveChannels();
    } catch (e) {
      debugPrint('Canais IPTV indisponíveis: $e');
    }

    final byGroup = <String, List<FootballMatch>>{};
    // Complementa os jogos da ESPN com transmissões do Bzzoiro.
    try {
      final broadcasts = await BzzoiroService.fetchBrazilBroadcasts();

      String normalize(String text) =>
          text.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');

      for (final broadcast in broadcasts) {
        final duplicate = byGroup.values.expand((list) => list).any((match) {
          if (match.matchDate == null) return false;

          final sameTeams = normalize(match.homeTeam ?? '') ==
                  normalize(broadcast.homeTeam) &&
              normalize(match.awayTeam ?? '') == normalize(broadcast.awayTeam);

          final difference =
              match.matchDate!.difference(broadcast.eventDate).inMinutes.abs();

          return sameTeams && difference <= 120;
        });

        if (duplicate) continue;

        final date = broadcast.eventDate;

        final time = '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}';

        final match = FootballMatch(
          title: '${broadcast.homeTeam} x ${broadcast.awayTeam}',
          time: time,
          channels: [],
          groupName: broadcast.leagueName,
          homeTeam: broadcast.homeTeam,
          awayTeam: broadcast.awayTeam,
          matchDate: date,
          status: 'pre',
          isLive: false,
          broadcasterNames: [broadcast.channelName],
        );

        byGroup.putIfAbsent(broadcast.leagueName, () => []).add(match);
      }

      debugPrint('[BZZOIRO] Integração concluída.');
    } catch (e) {
      debugPrint('[BZZOIRO] Erro: $e');
    }

    for (var i = 0; i < results.length; i++) {
      final date = dates[i];

      final dateLabel = '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}';

      for (final espn in results[i]) {
        final match = _toFootballMatch(espn, iptvChannels);

        final groupName = i == 0 ? espn.league : '${espn.league} ($dateLabel)';

        byGroup.putIfAbsent(groupName, () => []).add(match);
      }
    }

    final broadcasts = await BzzoiroService.fetchBrazilBroadcasts();
    for (final broadcast in broadcasts) {
      final exists = byGroup.values.expand((list) => list).any((match) {
        final sameTeams = match.homeTeam?.toLowerCase() ==
                broadcast.homeTeam.toLowerCase() &&
            match.awayTeam?.toLowerCase() == broadcast.awayTeam.toLowerCase();
        final sameDate = match.matchDate != null &&
            match.matchDate!.year == broadcast.eventDate.year &&
            match.matchDate!.month == broadcast.eventDate.month &&
            match.matchDate!.day == broadcast.eventDate.day;

        return sameTeams && sameDate;
      });
      if (exists) continue;

      final channels = ChannelMatcher.match(
        iptvChannels: iptvChannels,
        candidates: [broadcast.channelName],
      ).matched;
      final match = FootballMatch(
        title: '${broadcast.homeTeam} x ${broadcast.awayTeam}',
        time: _formatTime(broadcast.eventDate),
        channels: ChannelRanker.rank(channels),
        groupName: broadcast.leagueName,
        homeTeam: broadcast.homeTeam,
        awayTeam: broadcast.awayTeam,
        broadcasterNames: [broadcast.channelName],
        matchDate: broadcast.eventDate,
      );

      byGroup.putIfAbsent(broadcast.leagueName, () => []).add(match);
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
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) return [];
    return List<Map<String, dynamic>>.from(json.decode(response.body) as List);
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
