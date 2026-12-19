class ChannelGroup {
  final String baseKey;
  final String displayName;
  final String? icon;
  final List<Map<String, dynamic>> versions;
  String selectedStreamId;

  ChannelGroup({
    required this.baseKey,
    required this.displayName,
    this.icon,
    required this.versions,
    required this.selectedStreamId,
  });

  Map<String, dynamic> get selectedVersion => versions.firstWhere(
        (version) => version['stream_id'].toString() == selectedStreamId,
        orElse: () => versions.first,
      );
}

class ChannelGrouper {
  static String _normalize(String text) {
    var value = text.toLowerCase();
    const withDia = 'àáâãäåòóôõöøèéêëçìíîïùúûüÿñ';
    const withoutDia = 'aaaaaaooooooeeeeciiiiuuuuyn';
    for (var i = 0; i < withDia.length; i++) {
      value = value.replaceAll(withDia[i], withoutDia[i]);
    }
    return value;
  }

  static String baseKeyOf(String name) {
    return _normalize(name)
        .replaceAll(RegExp(r'\[[^\]]*\]'), '')
        .replaceAll(
          RegExp(
            r'\b(4k|uhd|fhd|hd|sd|h265|h264|alt)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _qualityOf(String name) {
    final normalized = _normalize(name);
    if (RegExp(r'\b(4k|uhd)\b').hasMatch(normalized)) return '4k';
    if (RegExp(r'\bfhd\b').hasMatch(normalized)) return 'fhd';
    if (RegExp(r'\bhd\b').hasMatch(normalized)) return 'hd';
    if (RegExp(r'\bsd\b').hasMatch(normalized)) return 'sd';
    return 'sd';
  }

  static int _qualityRank(String quality) {
    switch (quality) {
      case '4k':
        return 4;
      case 'fhd':
        return 3;
      case 'hd':
        return 2;
      case 'sd':
        return 1;
      default:
        return 0;
    }
  }

  static List<ChannelGroup> group(
    List<dynamic> channels,
    Map<String, String> savedChoices,
  ) {
    final groupsByKey = <String, ChannelGroup>{};
    for (final channel in channels) {
      final name = channel['name']?.toString() ?? '';
      final key = baseKeyOf(name);
      if (key.isEmpty) continue;

      final streamId = channel['stream_id']?.toString() ?? '';
      if (streamId.isEmpty) continue;
      final lowerName = name.toLowerCase();
      final version = <String, dynamic>{
        'stream_id': streamId,
        'name': name,
        'quality': _qualityOf(name),
        'isAlt': lowerName.contains('alt'),
        'isH265': lowerName.contains('h265'),
        'raw': channel,
      };

      final group = groupsByKey.putIfAbsent(
        key,
        () => ChannelGroup(
          baseKey: key,
          displayName: _displayNameOf(name),
          icon: channel['stream_icon']?.toString(),
          versions: [],
          selectedStreamId: streamId,
        ),
      );
      group.versions.add(version);
    }

    for (final group in groupsByKey.values) {
      group.versions.sort((a, b) {
        final qualityComparison = _qualityRank(
          b['quality'] as String,
        ).compareTo(_qualityRank(a['quality'] as String));
        if (qualityComparison != 0) return qualityComparison;

        final altComparison =
            (a['isAlt'] as bool ? 1 : 0).compareTo(b['isAlt'] as bool ? 1 : 0);
        if (altComparison != 0) return altComparison;

        return (a['isH265'] as bool ? 1 : 0)
            .compareTo(b['isH265'] as bool ? 1 : 0);
      });

      final savedStreamId = savedChoices[group.baseKey];
      group.selectedStreamId = savedStreamId != null &&
              group.versions
                  .any((version) => version['stream_id'] == savedStreamId)
          ? savedStreamId
          : group.versions.first['stream_id'] as String;
    }

    return groupsByKey.values.toList();
  }

  static String _displayNameOf(String name) {
    return name
        .replaceAll(
          RegExp(
            r'\b(4k|uhd|fhd|hd|sd|h265|h264|alt)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\[[^\]]*\]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
