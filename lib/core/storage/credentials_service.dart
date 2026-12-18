import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/features/live_tv/screens/live_tv_screen.dart';
import 'package:iptv_player/features/movies/screens/movies_screen.dart';
import 'package:iptv_player/features/series/screens/series_screen.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

class CredentialsService {
  static const _keys = [
    'server',
    'url',
    'username',
    'password',
    'login_type',
    'm3u_url'
  ];

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _keys) {
      await prefs.remove(key);
    }
    LiveTvScreen.clearCache();
    MoviesScreen.clearCache();
    SeriesScreen.clearCache();
    EpgXmlRepository.clearCache();
  }
}
