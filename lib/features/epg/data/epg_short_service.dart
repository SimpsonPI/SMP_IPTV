import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:iptv_player/features/epg/data/epg_models.dart';
import 'package:iptv_player/features/epg/data/epg_time_parser.dart';

Future<List<EpgProgramItem>> fetchShortEpg({
  required String server,
  required String username,
  required String password,
  required String streamId,
  int limit = 3,
}) async {
  try {
    final serverUri = Uri.parse(server);
    final apiPath = serverUri.path.endsWith('/')
        ? '${serverUri.path}player_api.php'
        : '${serverUri.path}/player_api.php';
    final url = serverUri.replace(
      path: apiPath,
      queryParameters: {
        ...serverUri.queryParameters,
        'username': username,
        'password': password,
        'action': 'get_short_epg',
        'stream_id': streamId,
        'limit': limit.toString(),
      },
    );
    final res = await http.get(
      url,
      headers: const {'User-Agent': 'Mozilla/5.0'},
    );
    if (res.statusCode != 200) {
      debugPrint(
          'Short EPG request failed for stream $streamId: ${res.statusCode}');
      return [];
    }

    final data = json.decode(res.body);
    if (data is! Map || data['epg_listings'] is! List) {
      debugPrint('Short EPG response has no listings for stream $streamId');
      return [];
    }

    final result = <EpgProgramItem>[];
    for (final item in data['epg_listings'] as List) {
      if (item is! Map) continue;
      var title = item['title']?.toString() ?? '';
      try {
        title = utf8.decode(base64.decode(title));
      } on FormatException catch (error) {
        debugPrint('Short EPG title is not valid base64: $error');
      }

      final start = EpgTimeParser.parse(item['start']?.toString() ?? '');
      final stop = EpgTimeParser.parse(item['stop']?.toString() ?? '');
      result.add(
        EpgProgramItem(
          title: title,
          startFormatted: EpgTimeParser.formatHour(start),
          start: start,
          stop: stop,
        ),
      );
    }
    return result;
  } on FormatException catch (error) {
    debugPrint(
        'Invalid short EPG response for stream $streamId (${error.runtimeType})');
    return [];
  } on http.ClientException catch (error) {
    debugPrint(
        'Failed to fetch short EPG for stream $streamId (${error.runtimeType})');
    return [];
  }
}
