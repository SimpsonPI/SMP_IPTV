import 'package:flutter/material.dart';
import 'package:iptv_player/features/live_tv/screens/live_tv_screen.dart';
import 'package:iptv_player/features/movies/screens/movies_screen.dart';
import 'package:iptv_player/features/series/screens/series_screen.dart';
import 'package:iptv_player/features/epg/screens/epg_screen.dart';
import 'package:iptv_player/features/settings/screens/settings_screen.dart';
import 'package:iptv_player/features/football/screens/football_today_screen.dart';
import 'package:iptv_player/features/home/screens/home_screen.dart';
import 'package:iptv_player/features/ai/ai_assistant_screen.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/utils/tv_detector.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

class MainLayoutScreen extends StatefulWidget {
  static final ValueNotifier<int> tabIndex = ValueNotifier<int>(0);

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
  int _currentIndex = MainLayoutScreen.tabIndex.value;

  @override
  void initState() {
    super.initState();
    MainLayoutScreen.tabIndex.addListener(_onExternalTabChange);
  }

  @override
  void dispose() {
    MainLayoutScreen.tabIndex.removeListener(_onExternalTabChange);
    super.dispose();
  }

  void _onExternalTabChange() {
    if (!mounted) return;
    final idx = MainLayoutScreen.tabIndex.value;
    if (idx >= 0 && idx < 7 && idx != _currentIndex) {
      FocusManager.instance.primaryFocus?.unfocus();
      FocusScope.of(context).unfocus(); FocusManager.instance.primaryFocus?.unfocus();
      FocusScope.of(context).unfocus(); setState(() => _currentIndex = idx);
    }
  }

  Widget _buildTvSidebar() {
    const items = <({IconData icon, String label})>[
      (icon: Icons.home, label: 'Início'),
      (icon: Icons.live_tv, label: 'Ao Vivo'),
      (icon: Icons.movie, label: 'Filmes'),
      (icon: Icons.video_library, label: 'Séries'),
      (icon: Icons.sports_soccer, label: 'Futebol'),
      (icon: Icons.calendar_today, label: 'Guia'),
      (icon: Icons.settings, label: 'Ajustes'),
    ];

    return Container(
      width: 112,
      color: const Color(0xFF16110D),
      child: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final isSelected = _currentIndex == index;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TvFocusable(
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
      FocusScope.of(context).unfocus(); FocusManager.instance.primaryFocus?.unfocus();
      FocusScope.of(context).unfocus(); setState(() => _currentIndex = index);
                  MainLayoutScreen.tabIndex.value = index;
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFFF6D1A)
                          : Colors.transparent,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        color: isSelected
                            ? const Color(0xFFFF6D1A)
                            : const Color(0xFF7C6E61),
                        size: 22,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: isSelected
                              ? const Color(0xFFFF6D1A)
                              : const Color(0xFF7C6E61),
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(
      index: _currentIndex,
      children: [
        HomeScreen(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        LiveTvScreen(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        MoviesScreen(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        SeriesScreen(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        FutebolHojeScreen(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        EpgScreen(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        SettingsScreen(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
      ],
    );

    final content = TvDetector.isTv ? OverscanPadding(child: stack) : stack;

    return Scaffold(
      backgroundColor: const Color(0xFF070503),
      body: TvDetector.isTv
          ? Row(
              children: [
                _buildTvSidebar(),
                Expanded(child: content),
              ],
            )
          : content,
      floatingActionButton: TvDetector.isTv
          ? null
          : FloatingActionButton(
              backgroundColor: const Color(0xFFFF6D1A),
              onPressed: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AiAssistantScreen()));
              },
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
      bottomNavigationBar: TvDetector.isTv
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: Color(0xFF16110D),
                border:
                    Border(top: BorderSide(color: Color(0xFF2A211C), width: 1)),
              ),
              child: BottomNavigationBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                type: BottomNavigationBarType.fixed,
                currentIndex: _currentIndex,
                selectedItemColor: const Color(0xFFFF6D1A),
                unselectedItemColor: const Color(0xFF7C6E61),
                selectedFontSize: 10,
                unselectedFontSize: 10,
                iconSize: 22,
                onTap: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                  MainLayoutScreen.tabIndex.value = index;
                },
                items: const [
                  BottomNavigationBarItem(
                      icon: Icon(Icons.home), label: 'Início'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.live_tv), label: 'Ao Vivo'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.movie), label: 'Filmes'),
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
