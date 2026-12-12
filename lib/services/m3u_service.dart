import 'package:http/http.dart' as http;

class M3uService {
  static Future<List<Map<String, dynamic>>> parseM3u(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return [];

      final lines = response.body.split('\n');
      List<Map<String, dynamic>> channels = [];

      String currentName = '';
      String currentLogo = '';
      String currentGroup = '';
      String currentId = '';

      for (int i = 0; i < lines.length; i++) {
        final line = lines[i].trim();

        if (line.startsWith('#EXTINF:')) {
          final nameMatch = RegExp(r',(.*)$').firstMatch(line);
          if (nameMatch != null)
            currentName = nameMatch.group(1)?.trim() ?? 'Sem Nome';

          final logoMatch = RegExp(r'tvg-logo="([^"]*)"').firstMatch(line);
          if (logoMatch != null) currentLogo = logoMatch.group(1) ?? '';

          final groupMatch = RegExp(r'group-title="([^"]*)"').firstMatch(line);
          if (groupMatch != null) currentGroup = groupMatch.group(1) ?? 'Geral';

          final idMatch = RegExp(r'tvg-id="([^"]*)"').firstMatch(line);
          if (idMatch != null) currentId = idMatch.group(1) ?? '';
        } else if (line.startsWith('http') && currentName.isNotEmpty) {
          channels.add({
            'num': channels.length + 1,
            'name': currentName,
            'stream_type': 'live',
            'stream_id': line,
            'stream_icon': currentLogo,
            'epg_channel_id': currentId,
            'category_name': currentGroup,
            'is_adult': '0',
          });
          currentName = '';
          currentLogo = '';
          currentId = '';
        }
      }
      return channels;
    } catch (e) {
      return [];
    }
  }
}
