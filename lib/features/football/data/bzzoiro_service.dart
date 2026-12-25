import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class BzzoiroBroadcast {
  final String homeTeam;
  final String awayTeam;
  final String leagueName;
  final String channelName;
  final String countryCode;
  final DateTime eventDate;

  BzzoiroBroadcast({
    required this.homeTeam,
    required this.awayTeam,
    required this.leagueName,
    required this.channelName,
    required this.countryCode,
    required this.eventDate,
  });
}

class BzzoiroService {
  static Future<List<BzzoiroBroadcast>> fetchBrazilBroadcasts() async {
    final apiKey = dotenv.env['BZZOIRO_API_KEY'] ?? '';
    if (apiKey.isEmpty) return [];

    final baseUrl = Uri.parse(
      'https://sports.bzzoiro.com/api/v2/broadcasts/',
    );
    const pageSize = 200;
    const maxItems = 500;
    var offset = 0;
    var fetchedItems = 0;
    final list = <BzzoiroBroadcast>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDay = today.add(const Duration(days: 15));

    while (fetchedItems < maxItems) {
      final requestUrl = baseUrl.replace(
        queryParameters: {
          'country_code': 'BR',
          'limit': '$pageSize',
          'offset': '$offset',
        },
      );
      final res = await http.get(
        requestUrl,
        headers: {'Authorization': 'Token $apiKey'},
      );
      if (res.statusCode != 200) return list;

      final data = json.decode(res.body);
      final results = data['results'] as List? ?? [];
      if (results.isEmpty) break;

      final count = int.tryParse(data['count']?.toString() ?? '') ??
          offset + results.length;
      final remainingItems = maxItems - fetchedItems;
      for (final r in results.take(remainingItems)) {
        if (r['country_code']?.toString() != 'BR') continue;

        final dt = DateTime.tryParse(
          r['event_date']?.toString() ?? '',
        )?.toLocal();
        if (dt == null || dt.isBefore(today) || !dt.isBefore(lastDay)) {
          continue;
        }

        list.add(
          BzzoiroBroadcast(
            homeTeam: r['home_team']?.toString() ?? '',
            awayTeam: r['away_team']?.toString() ?? '',
            leagueName: r['league_name']?.toString() ?? '',
            channelName: r['channel_name']?.toString() ?? '',
            countryCode: 'BR',
            eventDate: dt,
          ),
        );
      }

      final processedItems =
          results.length < remainingItems ? results.length : remainingItems;
      fetchedItems += processedItems;
      offset += results.length;
      if (fetchedItems >= maxItems || offset >= count) break;
    }

    return list;
  }
}
