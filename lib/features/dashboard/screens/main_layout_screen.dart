import 'package:flutter/material.dart';
import 'package:iptv_player/features/live_tv/screens/live_tv_screen.dart';
import 'package:iptv_player/features/movies/screens/movies_screen.dart';
import 'package:iptv_player/features/series/screens/series_screen.dart';
import 'package:iptv_player/features/epg/screens/epg_screen.dart';
import 'package:iptv_player/features/settings/screens/settings_screen.dart';
import 'package:iptv_player/features/football/screens/football_today_screen.dart';
import 'package:iptv_player/features/ai/ai_assistant_screen.dart';

class MainLayoutScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const MainLayoutScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});

  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070503),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          LiveTvScreen(
              server: widget.server,
              username: widget.username,
              password: widget.password),
          MoviesScreen(
              server: widget.server,
              username: widget.username,
              password: widget.password),
          SeriesScreen(
              server: widget.server,
              username: widget.username,
              password: widget.password),
          FutebolHojeScreen(
              server: widget.server,
              username: widget.username,
              password: widget.password),
          EpgScreen(
              server: widget.server,
              username: widget.username,
              password: widget.password),
          SettingsScreen(
              server: widget.server,
              username: widget.username,
              password: widget.password),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFFF6D1A),
        onPressed: () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const AiAssistantScreen()));
        },
        child: const Icon(Icons.auto_awesome, color: Colors.white),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF16110D),
          border: Border(top: BorderSide(color: Color(0xFF2A211C), width: 1)),
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          selectedItemColor: Color(0xFFFF6D1A),
          unselectedItemColor: Color(0xFF7C6E61),
          selectedFontSize: 10, // FONTE MENOR PARA CABER NO CELULAR
          unselectedFontSize: 10,
          iconSize: 22, // ÍCONES LEVEMENTE MENORES
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.live_tv), label: 'Ao Vivo'),
            BottomNavigationBarItem(icon: Icon(Icons.movie), label: 'Filmes'),
            BottomNavigationBarItem(
                icon: Icon(Icons.video_library), label: 'Séries'),
            BottomNavigationBarItem(
                icon: Icon(Icons.sports_soccer), label: 'Futebol'),
            BottomNavigationBarItem(
                icon: Icon(Icons.calendar_today), label: 'Guia'),
            BottomNavigationBarItem(
                icon: Icon(Icons.settings), label: 'Ajustes'),
          ],
        ),
      ),
    );
  }
}

