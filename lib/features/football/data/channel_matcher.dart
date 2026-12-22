import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

class ChannelMatcher {
  static ({
    List<Map<String, dynamic>> matched,
    List<String> unmatched,
  }) match({
    required List<Map<String, dynamic>> iptvChannels,
    required List<String> candidates,
    bool exactOnly = false,
  }) {
    final matchedByStreamId = <String, Map<String, dynamic>>{};
    final unmatchedByName = <String, String>{};

    for (final candidate in candidates) {
      final normalizedCandidate = _normalize(candidate);
      if (normalizedCandidate.isEmpty) continue;

      var foundMatch = false;
      for (final channel in iptvChannels) {
        final streamId = channel['stream_id']?.toString().trim() ?? '';
        if (streamId.isEmpty) continue;
        final channelName = _normalize(channel['name']?.toString() ?? '');
        if (!_matches(normalizedCandidate, channelName, exactOnly)) continue;
        foundMatch = true;
        matchedByStreamId.putIfAbsent(streamId, () => channel);
      }

      if (!foundMatch) {
        unmatchedByName.putIfAbsent(
            normalizedCandidate, () => candidate.trim());
      }
    }

    return (
      matched: matchedByStreamId.values.toList(),
      unmatched: unmatchedByName.values.toList(),
    );
  }

  /// Cruza o EPG atual de cada canal com os times do jogo.
  /// Só retorna canais cujo programa atual contém um dos times.
  static List<Map<String, dynamic>> matchByEpg({
    required List<Map<String, dynamic>> iptvChannels,
    required List<String> candidates,
    required EpgXmlRepository epgRepository,
  }) {
    final result = <String, Map<String, dynamic>>{};
    final normalizedCandidates =
        candidates.map(_normalize).where((c) => c.isNotEmpty).toList();

    for (final channel in iptvChannels) {
      final streamId = channel['stream_id']?.toString().trim() ?? '';
      if (streamId.isEmpty) continue;

      final program = epgRepository.getCurrentProgram(
        epgChannelId: channel['epg_channel_id']?.toString(),
        channelName: channel['name']?.toString(),
      );
      if (program == null) continue;

      final programTitle = _normalize(program.title);
      if (programTitle.isEmpty) continue;

      for (final candidate in normalizedCandidates) {
        if (programTitle.contains(candidate) ||
            candidate.contains(programTitle)) {
          result.putIfAbsent(streamId, () => channel);
          break;
        }
      }
    }
    return result.values.toList();
  }

  static String _normalize(String value) {
    var normalized = value.toLowerCase();
    const withDia = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const withoutDia = 'aaaaaeeeeiiiiooooouuuucn';
    for (var i = 0; i < withDia.length; i++) {
      normalized = normalized.replaceAll(withDia[i], withoutDia[i]);
    }
    return normalized
        .replaceAll(RegExp(r'\b(fhd|hd|sd|4k|h265)\b'), '')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  static bool _matches(String candidate, String channel, bool exactOnly) {
    if (candidate.isEmpty || channel.isEmpty) return false;
    if (candidate == channel) return true;
    if (exactOnly) {
      return channel.contains(candidate) || candidate.contains(channel);
    }
    if (candidate.contains(channel) || channel.contains(candidate)) return true;
    if (candidate.startsWith(channel) || channel.startsWith(candidate))
      return true;
    if ((candidate.length - channel.length).abs() > 2) return false;
    return _levenshteinDistance(candidate, channel) <= 2;
  }

  static int _levenshteinDistance(String first, String second) {
    var previous = List<int>.generate(second.length + 1, (index) => index);
    for (var i = 1; i <= first.length; i++) {
      final current = List<int>.filled(second.length + 1, 0);
      current[0] = i;
      for (var j = 1; j <= second.length; j++) {
        final substitutionCost =
            first.codeUnitAt(i - 1) == second.codeUnitAt(j - 1) ? 0 : 1;
        current[j] = [
          current[j - 1] + 1,
          previous[j] + 1,
          previous[j - 1] + substitutionCost,
        ].reduce((a, b) => a < b ? a : b);
      }
      previous = current;
    }
    return previous.last;
  }
}
