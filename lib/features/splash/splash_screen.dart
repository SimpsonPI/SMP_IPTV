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

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const Duration _totalDuration = Duration(milliseconds: 3500);
  // ▲▲ AJUSTE: instante em que o logo SMP (imagem 2) começa a aparecer.
  // 0.34 = 1.19s no total. Sincronize com o "hit" do áudio.
  static const double _smpStartAt = 0.34;
  static const double _smpSettleAt = 0.52;
  static const double _flashPeakAt = 0.34;
  static const double _exitStartAt = 0.88;

  late final AnimationController _controller;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _canNavigate = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration)..forward();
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
          builder: (_) => MainLayoutScreen(server: server, username: username, password: password),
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

  double _clamp01(double v) => v < 0 ? 0.0 : (v > 1 ? 1.0 : v);
  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final sSize = size.width < 700 ? size.width * 0.55 : 280.0;
    final smpSize = size.width < 700 ? size.width * 0.88 : 460.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0700),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;

          // Fase 1: logo "S"
          double sOpacity = 0;
          double sScale = 0.85;
          double sSlideY = 0.45;
          if (t < 0.10) {
            final l = _clamp01(t / 0.10);
            sOpacity = Curves.easeOut.transform(l);
            final eased = Curves.easeOutCubic.transform(l);
            sScale = _lerp(0.85, 1.0, eased);
            sSlideY = _lerp(0.45, 0.0, eased);
          } else if (t < _smpStartAt) {
            final l = _clamp01((t - 0.10) / (_smpStartAt - 0.10));
            sOpacity = 1.0;
            sScale = _lerp(1.0, 1.05, Curves.easeOut.transform(l));
            sSlideY = 0;
          } else if (t < _smpStartAt + 0.08) {
            final l = _clamp01((t - _smpStartAt) / 0.08);
            sOpacity = 1.0 - l;
            sScale = _lerp(1.05, 0.45, Curves.easeInCubic.transform(l));
            sSlideY = 0;
          } else {
            sScale = 0.45;
            sSlideY = 0;
          }

          // Fase 2: logo "SMP"
          double smpOpacity = 0;
          double smpScale = 0.55;
          if (t >= _smpStartAt) {
            if (t < _smpStartAt + 0.08) {
              final l = _clamp01((t - _smpStartAt) / 0.08);
              smpOpacity = _lerp(0.0, 0.6, Curves.easeOut.transform(l));
              smpScale =
                  _lerp(0.55, 1.15, Curves.easeOutCubic.transform(l));
            } else if (t < _smpSettleAt) {
              final l = _clamp01(
                  (t - (_smpStartAt + 0.08)) /
                      (_smpSettleAt - (_smpStartAt + 0.08)));
              final eased = Curves.easeOutBack.transform(l);
              smpOpacity =
                  _lerp(0.6, 1.0, eased).clamp(0.0, 1.0).toDouble();
              smpScale = _lerp(1.15, 1.0, eased);
            } else {
              smpOpacity = 1.0;
              smpScale = 1.0;
            }
          }

          // Glow pulsante no SMP
          double glow = 0;
          if (t >= _smpSettleAt) {
            final ramp = _clamp01((t - _smpSettleAt) / 0.08);
            final wave = 0.65 + 0.35 * math.sin((t - _smpSettleAt) * 14);
            glow = ramp * wave.clamp(0.0, 1.0);
          }
          if (t >= _smpStartAt) {
            var transitionGlow = 0.0;
            if (t < _smpSettleAt) {
              final ramp = _clamp01((t - _smpStartAt) / 0.08);
              final fade = 1.0 -
                  _clamp01((t - (_smpStartAt + 0.08)) /
                      (_smpSettleAt - (_smpStartAt + 0.08)));
              transitionGlow = ramp * fade;
            }
            glow = math.max(glow, transitionGlow);
            glow *=
                1 + 0.6 * (1 - _clamp01((t - _smpStartAt) / 0.10));
            glow = _clamp01(glow);
          }

          double flashOpacity = 0;
          if (t >= _flashPeakAt - 0.02 && t <= _flashPeakAt) {
            final l = _clamp01((t - (_flashPeakAt - 0.02)) / 0.02);
            flashOpacity = 0.35 * Curves.easeIn.transform(l);
          } else if (t > _flashPeakAt && t <= _flashPeakAt + 0.08) {
            final l = _clamp01((t - _flashPeakAt) / 0.08);
            flashOpacity = 0.35 * (1 - Curves.easeOut.transform(l));
          }

          // Fade-out final
          double globalOpacity = 1.0;
          if (t > _exitStartAt) {
            globalOpacity = 1.0 - Curves.easeIn.transform(_clamp01((t - _exitStartAt) / (1 - _exitStartAt)));
          }

          return Opacity(
            opacity: globalOpacity,
            child: Stack(
              children: [
                Positioned.fill(child: Container(color: const Color(0xFF0A0700))),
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
                            const Color(0xFF4A2800).withValues(alpha: 0.55 + 0.25 * glow),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.75],
                        ),
                      ),
                    ),
                  ),
                ),

                // Imagem 1: S (branco removido via ColorFilter)
                if (sOpacity > 0)
                  Transform.translate(
                    offset: Offset(0, size.height * sSlideY),
                    child: Center(
                      child: Opacity(
                        opacity: sOpacity,
                        child: Transform.scale(
                          scale: sScale,
                          child: ColorFiltered(
                            colorFilter: const ColorFilter.matrix([
                              1, 0, 0, 0, 0,
                              0, 1, 0, 0, 0,
                              0, 0, 1, 0, 0,
                              3, 0, -3, 0, 0, // alpha = 3*R - 3*B → branco = 0, dourado = 255
                            ]),
                            child: Image.asset(
                              'assets/images/logo_s.png',
                              width: sSize,
                              height: sSize,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Imagem 2: SMP com glow
                if (smpOpacity > 0)
                  Center(
                    child: Opacity(
                      opacity: smpOpacity,
                      child: Transform.scale(
                        scale: smpScale,
                        child: Container(
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFC107).withValues(alpha: 0.55 * glow),
                                blurRadius: 70 * glow,
                                spreadRadius: 10 * glow,
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/images/logo_smp.png',
                            width: smpSize,
                            height: smpSize,
                            fit: BoxFit.contain,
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