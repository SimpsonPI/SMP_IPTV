import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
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
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _blurAnimation;

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _canNavigate = false; // Controle de segurança

  @override
  void initState() {
    super.initState();

    // 1. INICIA A ANIMAÇÃO
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3000));
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _scaleAnimation = Tween<double>(begin: 1.15, end: 1.0).animate(
        CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic)));
    _blurAnimation = Tween<double>(begin: 10.0, end: 0.0).animate(
        CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _controller.forward();

    // 2. TOCA O ÁUDIO E ESPERA ELE TERMINAR
    _tocarAudioControlado();
  }

  Future<void> _tocarAudioControlado() async {
    try {
      // Prepara o player para minimizar o delay
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
      await _audioPlayer.play(AssetSource('audio/abertura.mp3'));

      // Fica ouvindo até o áudio terminar
      _audioPlayer.onPlayerComplete.listen((event) {
        _podeNavegar();
      });
    } catch (e) {
      // Se der erro no áudio, não trava a abertura
      _podeNavegar();
    }
  }

  // Função que garante que o app não vai travar se o áudio falhar ou for longo demais
  void _podeNavegar() async {
    if (_canNavigate) return;
    _canNavigate = true;

    // Aguarda o tempo da animação (3 segundos) antes de navegar
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;
    _navegar();
  }

  @override
  void dispose() {
    _controller.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _navegar() async {
    final prefs = await SharedPreferences.getInstance();
    final server = prefs.getString('server') ?? prefs.getString('url') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';
    final loginType = prefs.getString('login_type') ?? 'xtream';

    if (!mounted) return;

    bool isLoggedIn = loginType == 'm3u'
        ? (prefs.getString('m3u_url') ?? '').isNotEmpty
        : (server.isNotEmpty && username.isNotEmpty && password.isNotEmpty);

    if (isLoggedIn) {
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
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Opacity(
              opacity: _opacityAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                      sigmaX: _blurAnimation.value,
                      sigmaY: _blurAnimation.value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'SMP IPTV',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 80,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 4,
                          shadows: [
                            Shadow(
                                color: Colors.deepOrange
                                    .withOpacity(0.5 * _opacityAnimation.value),
                                blurRadius: 30),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
