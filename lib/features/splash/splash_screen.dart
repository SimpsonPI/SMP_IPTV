import 'dart:async';
import 'dart:math' as math;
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
  static const Duration _totalDuration = Duration(milliseconds: 3500);
  static const double _impactAt = 0.34;
  static const double _smpSettleAt = 0.52;
  static const double _exitStartAt = 0.88;

  late final AnimationController _controller;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _canNavigate = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration)
      ..forward();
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
    await Future.delayed(_totalDuration);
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

    final isLoggedIn = loginType == 'm3u'
        ? (prefs.getString('m3u_url') ?? '').isNotEmpty
        : (server.isNotEmpty && username.isNotEmpty && password.isNotEmpty);

    if (isLoggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainLayoutScreen(
              server: server, username: username, password: password),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const SettingsScreen(server: '', username: '', password: ''),
        ),
      );
    }
  }

  double _clamp01(double v) => v < 0 ? 0.0 : (v > 1 ? 1.0 : v);
  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final smpSize = size.width < 700 ? size.width * 0.88 : 460.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0700),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;

          double imgOpacity = 0;
          if (t >= _impactAt) {
            if (t < _impactAt + 0.06) {
              final l = _clamp01((t - _impactAt) / 0.06);
              imgOpacity = Curves.easeOut.transform(l);
            } else {
              imgOpacity = 1;
            }
          }

          double imgScale = 0.6;
          if (t >= _impactAt) {
            if (t < _impactAt + 0.08) {
              final l = _clamp01((t - _impactAt) / 0.08);
              imgScale = _lerp(0.6, 1.12, Curves.easeOutCubic.transform(l));
            } else if (t < _smpSettleAt) {
              final l = _clamp01(
                (t - (_impactAt + 0.08)) / (_smpSettleAt - (_impactAt + 0.08)),
              );
              imgScale = _lerp(1.12, 1.0, Curves.easeOutBack.transform(l));
            } else {
              imgScale = 1.0;
            }
          }

          var burst = 0.0;
          if (t >= _impactAt && t <= _impactAt + 0.10) {
            burst = 1 - _clamp01((t - _impactAt) / 0.10);
          }

          final baseGlow = t >= _smpSettleAt
              ? 0.65 + 0.35 * math.sin((t - _smpSettleAt) * 14)
              : 0.0;
          final glow = (baseGlow + 0.6 * burst).clamp(0.0, 1.5).toDouble();

          double flashOpacity = 0;
          if (t >= _impactAt - 0.02 && t <= _impactAt) {
            final l = _clamp01((t - (_impactAt - 0.02)) / 0.02);
            flashOpacity = 0.35 * Curves.easeIn.transform(l);
          } else if (t > _impactAt && t <= _impactAt + 0.08) {
            final l = _clamp01((t - _impactAt) / 0.08);
            flashOpacity = 0.35 * (1 - Curves.easeOut.transform(l));
          }

          // Fade-out final
          double globalOpacity = 1.0;
          if (t > _exitStartAt) {
            globalOpacity = 1.0 -
                Curves.easeIn.transform(
                    _clamp01((t - _exitStartAt) / (1 - _exitStartAt)));
          }

          return Opacity(
            opacity: globalOpacity,
            child: Stack(
              children: [
                Positioned.fill(
                    child: Container(color: const Color(0xFF0A0700))),
                // Halo central dourado (cresce com glow)
                Positioned.fill(
                  child: Center(
                    child: Container(
                      width: size.width * 1.1,
                      height: size.width * 1.1,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF4A2800)
                                .withValues(alpha: 0.55 + 0.25 * glow),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.75],
                        ),
                      ),
                    ),
                  ),
                ),

                if (imgOpacity > 0)
                  Center(
                    child: Opacity(
                      opacity: imgOpacity,
                      child: Transform.scale(
                        scale: imgScale,
                        child: Container(
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFC107)
                                    .withValues(alpha: 0.55 * glow),
                                blurRadius: 70 * glow,
                                spreadRadius: 10 * glow,
                              ),
                            ],
                          ),
                          child: ClipPath(
                            clipper: _HexagonClipper(),
                            child: Image.asset(
                              'assets/images/logo_smp.png',
                              width: smpSize,
                              height: smpSize,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                if (flashOpacity > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        color: const Color(0xFFFFE0A0)
                            .withValues(alpha: flashOpacity),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HexagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    path.moveTo(w * 0.5, 0);
    path.lineTo(w, h * 0.25);
    path.lineTo(w, h * 0.75);
    path.lineTo(w * 0.5, h);
    path.lineTo(0, h * 0.75);
    path.lineTo(0, h * 0.25);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
