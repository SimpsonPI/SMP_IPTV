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
    var requestUrl = baseUrl.replace(queryParameters: {'limit': '200'});
    var offset = 0;
    final list = <BzzoiroBroadcast>[];
    final now = DateTime.now();

    while (true) {
      final res = await http.get(
        requestUrl,
        headers: {'Authorization': 'Token $apiKey'},
      );
      if (res.statusCode != 200) return list;

      final data = json.decode(res.body);
      final results = data['results'] as List? ?? [];
      if (results.isEmpty) break;

      var foundBrazil = false;
      for (final r in results) {
        if (r['country_code']?.toString() != 'BR') continue;
        foundBrazil = true;

        final dt = DateTime.tryParse(
          r['event_date']?.toString() ?? '',
        )?.toLocal();
        if (dt == null ||
            dt.year != now.year ||
            dt.month != now.month ||
            dt.day != now.day) {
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

      if (foundBrazil) break;

      final next = data['next']?.toString();
      if (next != null && next.isNotEmpty) {
        final nextUrl = baseUrl.resolve(next);
        if (nextUrl.origin != baseUrl.origin ||
            nextUrl.path != baseUrl.path ||
            nextUrl == requestUrl) {
          break;
        }
        requestUrl = nextUrl;
      } else {
        if (results.length < 200) break;
        offset += 200;
        requestUrl = baseUrl.replace(
          queryParameters: {'limit': '200', 'offset': '$offset'},
        );
      }
    }

    return list;
  }
}
