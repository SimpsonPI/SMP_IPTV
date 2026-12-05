import 'package:flutter/material.dart';
import 'package:iptv_player/features/football/screens/football_today_screen.dart';
import 'package:iptv_player/features/live_tv/screens/live_tv_screen.dart';
import 'package:iptv_player/features/settings/screens/settings_screen.dart';
import 'package:iptv_player/features/movies/screens/movies_screen.dart';
import 'package:iptv_player/features/series/screens/series_screen.dart';
import 'package:iptv_player/features/epg/screens/epg_screen.dart';

class DashboardScreen extends StatelessWidget {
  final String server;
  final String username;
  final String password;

  const DashboardScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text('SMP IPTV',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    color: Colors.deepOrange,
                    letterSpacing: 2)),
            const SizedBox(height: 40),
            _MenuCard(
                icon: Icons.live_tv_rounded,
                title: 'TV AO VIVO',
                color: Colors.deepOrange,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => LiveTvScreen(
                            server: server,
                            username: username,
                            password: password)))),
            _MenuCard(
                icon: Icons.calendar_month_rounded,
                title: 'GUIA DE PROGRAMAÇÃO',
                color: Colors.orange,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EpgScreen(
                            server: server,
                            username: username,
                            password: password)))),
            _MenuCard(
                icon: Icons.movie_filter_rounded,
                title: 'FILMES',
                color: Colors.deepOrangeAccent,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => MoviesScreen(
                            server: server,
                            username: username,
                            password: password)))),
            _MenuCard(
                icon: Icons.video_library_rounded,
                title: 'SÉRIES',
                color: Colors.amber,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SeriesScreen(
                            server: server,
                            username: username,
                            password: password)))),
            _MenuCard(
                icon: Icons.sports_soccer_rounded,
                title: 'FUTEBOL HOJE',
                color: Colors.green,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const FutebolHojeScreen()))),
            _MenuCard(
                icon: Icons.settings_suggest_rounded,
                title: 'CONFIGURAÇÕES',
                color: Colors.blueGrey,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SettingsScreen(
                            server: server,
                            username: username,
                            password: password)))),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;
  const _MenuCard(
      {required this.icon,
      required this.title,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [const Color(0xFF1E1E1E), color.withOpacity(0.05)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.3), width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: color.withOpacity(0.2),
                                blurRadius: 8,
                                spreadRadius: 2)
                          ]),
                      child: Icon(icon, color: color, size: 28)),
                  const SizedBox(width: 20),
                  Expanded(
                      child: Text(title,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white))),
                  Icon(Icons.arrow_forward_ios_rounded,
                      color: color.withOpacity(0.5), size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
