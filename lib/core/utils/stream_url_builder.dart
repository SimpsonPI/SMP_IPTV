import 'package:shared_preferences/shared_preferences.dart';

class StreamUrlBuilder {
  static Future<String> buildLiveUrl(String streamId,
      {bool forceHls = false}) async {
    final prefs = await SharedPreferences.getInstance();
    String server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (server.endsWith('/')) {
      server = server.substring(0, server.length - 1);
    }

    final extension = forceHls ? 'm3u8' : 'ts';
    return '$server/live/$username/$password/$streamId.$extension';
  }
}
