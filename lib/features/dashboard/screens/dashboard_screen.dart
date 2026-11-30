import 'package:flutter/material.dart';

import 'package:iptv_player/features/football/screens/football_today_screen.dart';
import 'package:iptv_player/features/live_tv/screens/live_tv_screen.dart';
import 'package:iptv_player/features/settings/screens/settings_screen.dart';
import 'package:iptv_player/features/movies/screens/movies_screen.dart';
import 'package:iptv_player/features/series/screens/series_screen.dart';
import 'package:iptv_player/features/settings/screens/parental_control_screen.dart';
import 'package:iptv_player/features/epg/screens/epg_screen.dart';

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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          children: [
            // NOME DO APP GIGANTE
            const Text(
              'SMP IPTV',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: Colors.deepOrange,
                letterSpacing: 2.0,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sua programação em um só lugar',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.orange[800],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 40),

            // LISTA DE MENUS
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
                    password: password,
                  ),
                ),
              ),
            ),

            _MenuCard(
              icon: Icons.calendar_today_rounded,
              title: 'GUIA DE PROGRAMAÇÃO',
              color: Colors.orange,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EpgScreen()),
              ),
            ),

            _MenuCard(
              icon: Icons.movie_creation_rounded,
              title: 'FILMES',
              color: Colors.deepOrangeAccent,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MoviesScreen()),
              ),
            ),

            _MenuCard(
              icon: Icons.video_library_rounded,
              title: 'SÉRIES',
              color: Colors.orange[700]!,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SeriesScreen()),
              ),
            ),

            _MenuCard(
              icon: Icons.sports_soccer_rounded,
              title: 'FUTEBOL HOJE',
              color: Colors.green,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FutebolHojeScreen()),
              ),
            ),

            _MenuCard(
              icon: Icons.lock_person_rounded,
              title: 'CONTROLE DOS PAIS',
              color: Colors.amber[800]!,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ParentalControlScreen(),
                ),
              ),
            ),

            _MenuCard(
              icon: Icons.settings_rounded,
              title: 'CONFIGURAÇÕES',
              color: Colors.blueGrey,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// COMPONENTE PARA DEIXAR OS CARTÕES BONITOS E ANIMADOS
class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: color.withOpacity(0.1),
          highlightColor: color.withOpacity(0.05),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.2), width: 1.5),
            ),
            child: Row(
              children: [
                // Ícone dentro de uma bolinha colorida
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 20),
                // Texto do menu
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: color.withOpacity(0.5),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
