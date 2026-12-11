import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/features/dashboard/screens/main_layout_screen.dart';
import 'package:iptv_player/features/settings/screens/settings_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 10.0, end: 40.0)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _navegar();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _navegar() async {
    await Future.delayed(const Duration(seconds: 3));
    final prefs = await SharedPreferences.getInstance();
    final server = prefs.getString('server') ?? prefs.getString('url') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (!mounted) return;

    if (server.isNotEmpty && username.isNotEmpty && password.isNotEmpty) {
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => MainLayoutScreen(
                  server: server, username: username, password: password)));
    } else {
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => const SettingsScreen(
                  server: '', username: '', password: '')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // PEGA O TAMANHO DA TELA DO CELULAR
    final screenWidth = MediaQuery.of(context).size.width;
    // CALCULA O TAMANHO DO TEXTO (15% DA LARGURA DA TELA)
    final fontSize = screenWidth > 600 ? 64.0 : screenWidth * 0.16;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _glowAnimation,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepOrange.withOpacity(0.8),
                        blurRadius: _glowAnimation.value,
                        spreadRadius: _glowAnimation.value / 3,
                      ),
                    ],
                  ),
                  child: Text(
                    'SMP IPTV',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: fontSize, // TAMANHO RESPONSIVO
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(seconds: 2),
              builder: (context, opacity, child) {
                return Opacity(
                  opacity: opacity,
                  child: Text(
                    'Sua programação em um só lugar',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: screenWidth * 0.045, // TAMBÉM RESPONSIVO
                      color: Colors.deepOrange,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.5,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
