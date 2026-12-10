import 'package:flutter/material.dart';
import 'package:iptv_player/features/live_tv/screens/live_tv_screen.dart';
import 'package:iptv_player/features/movies/screens/movies_screen.dart';
import 'package:iptv_player/features/series/screens/series_screen.dart';
import 'package:iptv_player/features/epg/screens/epg_screen.dart';
import 'package:iptv_player/features/settings/screens/settings_screen.dart';
import 'package:iptv_player/features/football/screens/football_today_screen.dart';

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
      backgroundColor: const Color(0xFF121212),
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
              password: widget.password), // <-- FUTEBOL AQUI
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
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E1E),
          border: Border(top: BorderSide(color: Colors.black, width: 1)),
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          selectedItemColor: Colors.deepOrange,
          unselectedItemColor: Colors.grey,
          selectedFontSize: 11,
          unselectedFontSize: 11,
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
                icon: Icon(Icons.sports_soccer),
                label: 'Futebol'), // <-- NOVO ITEM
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
