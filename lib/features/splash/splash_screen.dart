import 'dart:async';
import 'dart:math' as math;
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

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const Duration _totalDuration = Duration(milliseconds: 3000);
  // ▲▲▲ AJUSTE AQUI ▲▲▲
  // Impacto em fração do tempo total. 0.17 * 3000ms ≈ 500ms.
  // Se o áudio "estoura" em outro instante, mude este valor.
  static const double _impactAt = 0.17;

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

  double _lerp(double a, double b, double t) => a + (b - a) * t;
  double _clamp01(double v) => v < 0 ? 0.0 : (v > 1 ? 1.0 : v);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        const impact = _impactAt;
        const settleEnd = impact + 0.28;
        const exitStart = 0.88;

        final double opacity;
        if (t < 0.05) {
          opacity = Curves.easeOut.transform(_clamp01(t / 0.05));
        } else if (t > exitStart) {
          opacity = 1 - Curves.easeIn.transform(_clamp01((t - exitStart) / (1 - exitStart)));
        } else {
          opacity = 1.0;
        }

        double spread = 0;
        if (t < impact) {
          spread = 16 * Curves.easeInCubic.transform(_clamp01(t / impact));
        } else if (t < impact + 0.15) {
          spread = 16 * (1 - Curves.easeOutCubic.transform(_clamp01((t - impact) / 0.15)));
        }

        double blurX = 0;
        if (t < impact) {
          blurX = 8 * Curves.easeInCubic.transform(_clamp01(t / impact));
        } else if (t < impact + 0.18) {
          blurX = 8 * (1 - Curves.easeOutCubic.transform(_clamp01((t - impact) / 0.18)));
        }

        double scale;
        if (t < impact) {
          scale = _lerp(0.94, 1.06, Curves.easeInCubic.transform(_clamp01(t / impact)));
        } else if (t < impact + 0.20) {
          scale = _lerp(1.06, 1.0, Curves.easeOutCubic.transform(_clamp01((t - impact) / 0.20)));
        } else {
          scale = 1.0;
        }

        double glow;
        if (t < impact) {
          glow = 30 * Curves.easeIn.transform(_clamp01(t / impact));
        } else if (t < settleEnd) {
          glow = _lerp(30, 18, Curves.easeOut.transform(_clamp01((t - impact) / (settleEnd - impact))));
        } else {
          glow = 18;
        }

        double streakProgress = 0;
        double streakOpacity = 0;
        if (t >= impact && t <= impact + 0.20) {
          final local = _clamp01((t - impact) / 0.20);
          streakProgress = Curves.easeOutCubic.transform(local);
          streakOpacity = local < 0.25 ? (local / 0.25) : (1 - (local - 0.25) / 0.75);
        }

        double scanProgress = 0;
        if (t >= impact && t <= impact + 0.22) {
          scanProgress = Curves.easeOut.transform(_clamp01((t - impact) / 0.22));
        }

        double flashOpacity = 0;
        if (t >= impact && t <= impact + 0.10) {
          final local = _clamp01((t - impact) / 0.10);
          flashOpacity = local < 0.3 ? (local / 0.3) * 0.18 : (1 - (local - 0.3) / 0.7) * 0.18;
        }

        double shakeX = 0;
        if (t >= impact && t <= impact + 0.08) {
          final local = (t - impact) / 0.08;
          shakeX = 3.0 * (1 - local) * math.sin(local * 8 * math.pi);
        }

        final double loadingProgress = t < exitStart
            ? Curves.easeInOut.transform(_clamp01(t / exitStart))
            : 1.0;

        final underlineOpacity = Curves.easeOut.transform(_clamp01((t - impact) / 0.25));
        final rgbOpacity = (spread / 16).clamp(0.0, 0.85);

        final screenW = MediaQuery.sizeOf(context).width;
        final stackW = (screenW - 32).clamp(280.0, 600.0);
        final fontSize = ((stackW - 24) / 9).clamp(28.0, 68.0);

        return Scaffold(
          backgroundColor: const Color(0xFF2A1400),
          body: Opacity(
            opacity: opacity,
            child: Stack(
              children: [
                Center(
                  child: Container(
                    width: 640,
                    height: 640,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF5A2A00).withValues(alpha: 0.9),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.85],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [_bracket(top: true, left: true), _bracket(top: true, left: false)],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [_bracket(top: false, left: true), _bracket(top: false, left: false)],
                        ),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: Offset(shakeX, 0),
                        child: Transform.scale(
                          scale: scale,
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: blurX, sigmaY: 0),
                            child: SizedBox(
                              width: stackW,
                              height: 160,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.hardEdge,
                                children: [
                                  Opacity(
                                    opacity: rgbOpacity,
                                    child: Transform.translate(
                                      offset: Offset(-spread, 0),
                                      child: _buildText(const Color(0xFFFF3B3B), fontSize, 0),
                                    ),
                                  ),
                                  Opacity(
                                    opacity: rgbOpacity,
                                    child: Transform.translate(
                                      offset: Offset(spread, 0),
                                      child: _buildText(const Color(0xFF00E5FF), fontSize, 0),
                                    ),
                                  ),
                                  _buildText(Colors.white, fontSize, glow),
                                  if (scanProgress > 0)
                                    Positioned(
                                      top: 160 * scanProgress - 1,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        height: 2,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Colors.transparent,
                                              Colors.white,
                                              Color(0xFFFF8C00),
                                              Colors.transparent,
                                            ],
                                            stops: [0.0, 0.4, 0.6, 1.0],
                                          ),
                                          boxShadow: [
                                            BoxShadow(color: const Color(0xFFFF8C00), blurRadius: 10, spreadRadius: 1),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 320,
                        height: 3,
                        child: Opacity(
                          opacity: streakOpacity,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: streakProgress,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.white,
                                      Color(0xFFFF8C00),
                                      Colors.transparent,
                                    ],
                                    stops: [0.0, 0.4, 0.6, 1.0],
                                  ),
                                  boxShadow: [
                                    BoxShadow(color: const Color(0xFFFF8C00), blurRadius: 8),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Opacity(
                        opacity: underlineOpacity * 0.8,
                        child: Container(
                          width: 80,
                          height: 1,
                          color: Colors.deepOrangeAccent,
                        ),
                      ),
                    ],
                  ),
                ),
                if (flashOpacity > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(color: Colors.white.withValues(alpha: flashOpacity)),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 2,
                    color: const Color(0xFF3F1D00),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: loadingProgress,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFF8C00), Color(0xFFFFB74D)]),
                          boxShadow: [
                            BoxShadow(color: const Color(0xFFFF8C00), blurRadius: 6),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildText(Color color, double fontSize, double glow) {
    return Text(
      'SMP IPTV',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        color: color,
        letterSpacing: 5,
        height: 1.0,
        shadows: glow > 0
            ? [
                Shadow(color: Colors.deepOrangeAccent.withValues(alpha: 0.85), blurRadius: glow),
                Shadow(color: Colors.deepOrange.withValues(alpha: 0.55), blurRadius: glow * 1.8),
              ]
            : null,
      ),
    );
  }

  Widget _bracket({required bool top, required bool left}) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        border: Border(
          top: top ? BorderSide(color: Colors.deepOrangeAccent.withValues(alpha: 0.55), width: 2) : BorderSide.none,
          bottom: !top ? BorderSide(color: Colors.deepOrangeAccent.withValues(alpha: 0.55), width: 2) : BorderSide.none,
          left: left ? BorderSide(color: Colors.deepOrangeAccent.withValues(alpha: 0.55), width: 2) : BorderSide.none,
          right: !left ? BorderSide(color: Colors.deepOrangeAccent.withValues(alpha: 0.55), width: 2) : BorderSide.none,
        ),
      ),
    );
  }
}