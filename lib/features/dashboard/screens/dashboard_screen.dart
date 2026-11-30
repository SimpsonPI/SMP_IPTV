import 'package:flutter/material.dart';

import 'package:iptv_player/features/football/screens/football_today_screen.dart';
import 'package:iptv_player/features/live_tv/screens/live_tv_screen.dart';
import 'package:iptv_player/features/settings/screens/settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  final String server;
  final String username;
  final String password;

  const DashboardScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('IPTV Player')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.live_tv),
              title: const Text('TV AO VIVO'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LiveTvScreen(
                      server: server,
                      username: username,
                      password: password,
                    ),
                  ),
                );
              },
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.movie),
              title: const Text('FILMES'),
              onTap: () {},
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.tv),
              title: const Text('SÉRIES'),
              onTap: () {},
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.sports_soccer, color: Colors.green),
              title: const Text('FUTEBOL HOJE'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FutebolHojeScreen()),
                );
              },
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.settings, color: Colors.blue),
              title: const Text('CONFIGURAÇÕES'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
