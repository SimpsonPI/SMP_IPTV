import 'dart:async';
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

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _revealAnimation;
  late Animation<double> _shineAnimation;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _canNavigate = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    // fade rápido do "container" (0 → 0.45s)
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.15, curve: Curves.easeOut)),
    );

    // leve zoom-out (0 → 1.05s)
    _scaleAnimation = Tween<double>(begin: 1.05, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.35, curve: Curves.easeOutCubic)),
    );

    // revelação da esquerda para a direita (0 → 1.05s)
    _revealAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.35, curve: Curves.easeOutCubic)),
    );

    // brilho varrendo da primeira à última letra (1.05 → 2.25s)
    _shineAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.35, 0.75, curve: Curves.easeInOut)),
    );

    _controller.forward();
    _tocarAudioControlado();
  }

  Future<void> _tocarAudioControlado() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
      await _audioPlayer.play(AssetSource('audio/abertura.mp3'));
      _audioPlayer.onPlayerComplete.listen((_) => _podeNavegar());
    } catch (_) {
      _podeNavegar();
    }
  }

  void _podeNavegar() async {
    if (_canNavigate) return;
    _canNavigate = true;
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
            server: server,
            username: username,
            password: password,
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const SettingsScreen(server: '', username: '', password: ''),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3F1D00),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [
              Color(0xFF5A2A00),
              Color(0xFF3F1D00),
            ],
          ),
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Opacity(
                opacity: _opacityAnimation.value,
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ClipRect(
                        clipper: _RevealClipper(progress: _revealAnimation.value),
                        child: ShaderMask(
                          blendMode: BlendMode.srcATop,
                          shaderCallback: (bounds) {
                            final ax = -3 + 4 * _shineAnimation.value;
                            return LinearGradient(
                              begin: Alignment(ax, 0),
                              end: Alignment(ax + 2, 0),
                              colors: const [
                                Colors.transparent,
                                Colors.white,
                                Colors.transparent,
                              ],
                              stops: const [0.42, 0.5, 0.58],
                            ).createShader(bounds);
                          },
                          child: const Text(
                            'SMP IPTV',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 80,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFCC80),
                              letterSpacing: 4,
                              shadows: [
                                Shadow(
                                  color: Color(0x88FF6D00),
                                  blurRadius: 30,
                                ),
                              ],
                            ),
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
      ),
    );
  }
}

class _RevealClipper extends CustomClipper<Rect> {
  final double progress;
  _RevealClipper({required this.progress});

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * progress, size.height);
  }

  @override
  bool shouldReclip(_RevealClipper oldClipper) => oldClipper.progress != progress;
}