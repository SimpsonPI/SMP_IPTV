import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/football/data/channel_ranker.dart';
import 'package:iptv_player/features/football/data/bzzoiro_service.dart';
import 'package:iptv_player/features/football/data/espn_service.dart';
import 'package:iptv_player/features/football/data/football_models.dart';
import 'package:iptv_player/features/football/data/match_detector.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:iptv_player/features/football/data/football_models.dart';

class _EpgMatch {
  final String homeTeam;
  final String awayTeam;
  final String cleanTitle;
  final DateTime startTime;
  final List<Map<String, dynamic>> channels;
  _EpgMatch({
    required this.homeTeam,
    required this.awayTeam,
    required this.cleanTitle,
    required this.startTime,
    required this.channels,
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

    await _epgRepo.loadEpg(forceRefresh: false);
    final espnMatches = await EspnService.fetchTodayMatches();
    final bzzoiroList = await BzzoiroService.fetchBrazilBroadcasts();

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
    final channelsByNormalizedName = <String, Map<String, dynamic>>{};

    // Index EPG: lista de jogos detectados no EPG com seus canais
    final List<_EpgMatch> epgMatches = [];
    final Map<String, _EpgMatch> epgByCleanTitle = {};
    final now = DateTime.now().toLocal();

    for (final ch in channels) {
      final channelName = ch['name']?.toString() ?? '';
      final categoryId = ch['category_id']?.toString() ?? '';
      final categoryName = catMap[categoryId] ?? '';
      if (ch['is_adult']?.toString() == '1' ||
          AdultFilter.isAdult(channelName) ||
          AdultFilter.isAdult(categoryName)) continue;

      final channelNameKey = _channelNameKey(channelName);
      if (channelNameKey.isNotEmpty) {
        channelsByNormalizedName.putIfAbsent(
          channelNameKey,
          () => Map<String, dynamic>.from(ch),
        );
      }

      final programs = _epgRepo.getProgramsForChannel(
        epgChannelId: ch['epg_channel_id']?.toString(),
        channelName: channelName,
      );

      for (final program in programs) {
        final programStart = program.start.toLocal();
        final programStop = program.stop.toLocal();
        final sameDay = _sameLocalDay(programStart, now);
        if (!sameDay) continue;
        if (!now.isBefore(programStop)) continue;
        if (!MatchDetector.isMatch(program.title)) continue;

        final clean = MatchDetector.cleanTitle(program.title);
        if (clean == null) continue;

        final parts = _splitTeamPair(clean);
        if (parts == null) continue;

        if (epgByCleanTitle.containsKey(clean)) {
          final existing = epgByCleanTitle[clean]!;
          if (!existing.channels.any((c) => c['stream_id'].toString() == ch['stream_id'].toString())) {
            existing.channels.add(ch);
          }
        } else {
          final entry = _EpgMatch(
            homeTeam: parts.$1,
            awayTeam: parts.$2,
            cleanTitle: clean,
            startTime: programStart,
            channels: [ch],
          );
          epgByCleanTitle[clean] = entry;
          epgMatches.add(entry);
        }
      }
    }

    // Resultado
    final Map<String, FootballMatch> result = {};
    final Set<String> usedEpgTitles = {};

    for (final espn in espnMatches) {
      final espnTitle = '${espn.homeTeam} x ${espn.awayTeam}';
      final espnParts = _splitTeamPair(espnTitle);
      if (espnParts == null) continue;
      final espnStartLocal = espn.startTime.toLocal();

      final matchedEpg = epgMatches
          .where((e) =>
              _sameLocalDay(e.startTime, espnStartLocal) &&
              _teamPairsMatch(
                espnParts.$1,
                espnParts.$2,
                e.homeTeam,
                e.awayTeam,
              ))
          .toList();
      for (final m in matchedEpg) {
        usedEpgTitles.add(m.cleanTitle);
      }

      final bzzoiroMatch = _bzzoiroChannelsForMatch(
        match: espn,
        matchDate: espnStartLocal,
        broadcasts: bzzoiroList,
        channelsByNormalizedName: channelsByNormalizedName,
      );
      final epgChannels = matchedEpg.expand((match) => match.channels).toList();
      final foundChannels = _deduplicateChannelsByName(
        bzzoiroMatch.channels.isNotEmpty
            ? bzzoiroMatch.channels
            : epgChannels,
      );

      final isLive = espn.status == 'in';
      final scoreText = isLive && espn.homeScore != null && espn.awayScore != null
          ? '${espn.homeScore} - ${espn.awayScore}'
          : null;

      result[espnTitle] = FootballMatch(
        title: espnTitle,
        time: _formatTime(espnStartLocal),
        channels: foundChannels,
        groupName: espn.league,
        isLive: isLive,
        score: scoreText,
        homeTeam: espn.homeTeam,
        awayTeam: espn.awayTeam,
        homeLogo: espn.homeLogo,
        awayLogo: espn.awayLogo,
        broadcasterNames: bzzoiroMatch.broadcasterNames,
      );
    }

    // Fallback: EPG-only (jogos válidos que a ESPN não listou)
    for (final e in epgMatches) {
      if (usedEpgTitles.contains(e.cleanTitle)) continue;
      if (result.containsKey(e.cleanTitle)) continue;
      result[e.cleanTitle] = FootballMatch(
        title: e.cleanTitle,
        time: _formatTime(e.channels.isEmpty ? DateTime.now() : DateTime.now()),
        channels: e.channels,
        groupName: 'OUTROS JOGOS',
        isLive: true,
        homeTeam: e.homeTeam,
        awayTeam: e.awayTeam,
        homeLogo: null,
        awayLogo: null,
      );
    }

    // Rankeia canais e agrupa por campeonato
    final Map<String, List<FootballMatch>> grouped = {};
    for (final m in result.values) {
      m.channels = ChannelRanker.rank(m.channels);
      grouped.putIfAbsent(m.groupName, () => []).add(m);
    }

    for (final list in grouped.values) {
      list.sort((a, b) {
        if (a.isLive && !b.isLive) return -1;
        if (!a.isLive && b.isLive) return 1;
        return a.time.compareTo(b.time);
      });
    }

    return grouped;
  }

  ({
    List<Map<String, dynamic>> channels,
    List<String> broadcasterNames,
  }) _bzzoiroChannelsForMatch({
    required EspnMatch match,
    required DateTime matchDate,
    required List<BzzoiroBroadcast> broadcasts,
    required Map<String, Map<String, dynamic>> channelsByNormalizedName,
  }) {
    final namesByKey = <String, String>{};

    for (final broadcast in broadcasts) {
      if (!_sameLocalDay(broadcast.eventDate, matchDate) ||
          !_teamPairsMatch(
            match.homeTeam,
            match.awayTeam,
            broadcast.homeTeam,
            broadcast.awayTeam,
          )) {
        continue;
      }

      final channelNameKey = _channelNameKey(broadcast.channelName);
      if (channelNameKey.isEmpty) continue;
      namesByKey.putIfAbsent(channelNameKey, () => broadcast.channelName);
    }

    final channels = <String, Map<String, dynamic>>{};
    final broadcasterNames = <String>[];
    for (final entry in namesByKey.entries) {
      final channel = channelsByNormalizedName[entry.key];
      if (channel == null) {
        broadcasterNames.add(entry.value);
        continue;
      }

      channels.putIfAbsent(
        entry.key,
        () => Map<String, dynamic>.from(channel)..['source'] = 'bzzoiro',
      );
    }

    return (
      channels: channels.values.toList(),
      broadcasterNames: broadcasterNames,
    );
  }

  List<Map<String, dynamic>> _deduplicateChannelsByName(
    List<Map<String, dynamic>> channels,
  ) {
    final uniqueChannels = <String, Map<String, dynamic>>{};
    final unnamedChannels = <Map<String, dynamic>>[];

    for (final channel in channels) {
      final channelNameKey = _channelNameKey(
        channel['name']?.toString() ?? '',
      );
      if (channelNameKey.isEmpty) {
        unnamedChannels.add(channel);
      } else {
        uniqueChannels.putIfAbsent(channelNameKey, () => channel);
      }
    }

    return [...uniqueChannels.values, ...unnamedChannels];
  }

  String _channelNameKey(String name) => _normalize(name).replaceAll(' ', '');

  String _normalize(String text) {
    var str = text.toLowerCase();
    const withDia = 'àáâãäåòóôõöøèéêëçìíîïùúûüÿñ';
    const withoutDia = 'aaaaaaooooooeeeeciiiiuuuuyn';
    for (int i = 0; i < withDia.length; i++) {
      str = str.replaceAll(withDia[i], withoutDia[i]);
    }
    return str.replaceAll(RegExp(r'[^a-z0-9 ]'), '').trim();
  }

  (String, String)? _splitTeamPair(String title) {
    final lower = title.toLowerCase();
    final xIdx = lower.indexOf(' x ');
    final vsIdx = lower.indexOf(' vs ');
    final idx = xIdx >= 0 ? xIdx : (vsIdx >= 0 ? vsIdx : -1);
    if (idx < 0) return null;
    String a, b;
    if (xIdx >= 0) {
      a = title.substring(0, xIdx).trim();
      b = title.substring(xIdx + 3).trim();
    } else {
      a = title.substring(0, vsIdx).trim();
      b = title.substring(vsIdx + 4).trim();
    }
    if (a.isEmpty || b.isEmpty) return null;
    return (a, b);
  }

  bool _teamNamesMatch(String a, String b) {
    final na = _normalize(a).replaceAll(' ', '');
    final nb = _normalize(b).replaceAll(' ', '');
    if (na.isEmpty || nb.isEmpty) return false;
    if (na == nb) return true;
    if (na.contains(nb) || nb.contains(na)) return true;
    final a5 = na.length >= 5 ? na.substring(0, 5) : na;
    final b5 = nb.length >= 5 ? nb.substring(0, 5) : nb;
    return a5 == b5;
  }

  bool _teamPairsMatch(String h1, String a1, String h2, String a2) {
    return (_teamNamesMatch(h1, h2) && _teamNamesMatch(a1, a2)) ||
           (_teamNamesMatch(h1, a2) && _teamNamesMatch(a1, h2));
  }

  bool _sameLocalDay(DateTime first, DateTime second) {
    final firstLocal = first.toLocal();
    final secondLocal = second.toLocal();
    return firstLocal.year == secondLocal.year &&
        firstLocal.month == secondLocal.month &&
        firstLocal.day == secondLocal.day;
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}