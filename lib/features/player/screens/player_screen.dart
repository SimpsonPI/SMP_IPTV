import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class PlayerScreen extends StatefulWidget {
  final String channelName;
  final String server;
  final String username;
  final String password;
  final String streamId;
  final String? directUrl;
  final bool isLive;

  const PlayerScreen({
    super.key,
    required this.channelName,
    required this.server,
    required this.username,
    required this.password,
    required this.streamId,
    this.directUrl,
    this.isLive = false,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player player = Player();
  late final VideoController controller = VideoController(player);

  bool _controlsVisible = true;
  double _currentPosition = 0.0;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    final url = widget.directUrl ??
        '${widget.server}/live/${widget.username}/${widget.password}/${widget.streamId}.ts';
    player.open(Media(url));

    player.stream.position.listen((pos) {
      if (mounted)
        setState(() => _currentPosition = pos.inMilliseconds.toDouble());
    });
    player.stream.duration.listen((dur) {
      if (mounted) setState(() => _duration = dur);
    });
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }

  void _showQualityMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Velocidade / Qualidade',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold))),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [0.5, 1.0, 1.5, 2.0].map((speed) {
                return ChoiceChip(
                  label: Text('${speed}x',
                      style: const TextStyle(color: Colors.white)),
                  selected: player.state.rate == speed,
                  selectedColor: Colors.deepOrange,
                  onSelected: (val) {
                    if (val) player.setRate(speed);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showSubtitleMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Legendas',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold))),
            ListTile(
                leading: const Icon(Icons.closed_caption, color: Colors.grey),
                title: const Text('Desativado',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  player.setSubtitleTrack(SubtitleTrack.no());
                  Navigator.pop(ctx);
                }),
            ListTile(
                leading: const Icon(Icons.closed_caption, color: Colors.white),
                title: const Text('Automático',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  player.setSubtitleTrack(SubtitleTrack.auto());
                  Navigator.pop(ctx);
                }),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _controlsVisible = !_controlsVisible),
        child: Stack(
          children: [
            // 1. O VÍDEO
            Center(child: Video(controller: controller)),

            // 2. CONTROLES VISÍVEIS
            if (_controlsVisible) ...[
              // GRADIENTE DE FUNDO (TOPO)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 100,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black87, Colors.transparent]),
                  ),
                ),
              ),
              // GRADIENTE DE FUNDO (BASE)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 180,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black87, Colors.transparent]),
                  ),
                ),
              ),

              // BOTÃO VOLTAR E NOME
              Positioned(
                top: 20,
                left: 20,
                right: 20,
                child: Row(
                  children: [
                    // BOTÃO VOLTAR COM EFEITO DE VIDRO CORRIGIDO
                    ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                        child: Container(
                          color: Colors.white24,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back,
                                color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.channelName,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          if (widget.isLive)
                            const Row(
                              children: [
                                Icon(Icons.circle, color: Colors.red, size: 10),
                                SizedBox(width: 4),
                                Text('AO VIVO',
                                    style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1)),
                              ],
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      style: IconButton.styleFrom(
                          backgroundColor: Colors.deepOrange,
                          foregroundColor: Colors.white),
                      icon: const Icon(Icons.cast),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),

              // CONTROLES INFERIORES
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // BARRA DE PROGRESSO
                      if (!widget.isLive)
                        Row(
                          children: [
                            Text(
                                _formatDuration(Duration(
                                    milliseconds: _currentPosition.toInt())),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12)),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: Colors.deepOrange,
                                  inactiveTrackColor: Colors.white24,
                                  thumbColor: Colors.deepOrange,
                                  trackHeight: 3,
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 6),
                                ),
                                child: Slider(
                                  value: _currentPosition.clamp(
                                      0.0,
                                      _duration.inMilliseconds > 0
                                          ? _duration.inMilliseconds.toDouble()
                                          : 1.0),
                                  min: 0.0,
                                  max: _duration.inMilliseconds > 0
                                      ? _duration.inMilliseconds.toDouble()
                                      : 1.0,
                                  onChanged: (val) {
                                    setState(() => _currentPosition = val);
                                    player.seek(
                                        Duration(milliseconds: val.toInt()));
                                  },
                                ),
                              ),
                            ),
                            Text(_formatDuration(_duration),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),

                      const SizedBox(height: 10),

                      // BOTÕES DE CONTROLE
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          if (!widget.isLive) ...[
                            _buildControlButton(
                                Icons.replay_10,
                                () => player.seek(Duration(
                                    milliseconds:
                                        (_currentPosition - 10000).toInt()))),
                          ] else ...[
                            _buildControlButton(
                                Icons.refresh,
                                () => player.open(Media(widget.directUrl ??
                                    '${widget.server}/live/${widget.username}/${widget.password}/${widget.streamId}.ts'))),
                          ],

                          // BOTÃO PLAY/PAUSE CENTRAL
                          GestureDetector(
                            onTap: () => player.playOrPause(),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.deepOrange,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.deepOrange.withOpacity(0.5),
                                      blurRadius: 20,
                                      spreadRadius: 2)
                                ],
                              ),
                              child: Icon(
                                  player.state.playing
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                  color: Colors.white,
                                  size: 40),
                            ),
                          ),

                          if (!widget.isLive) ...[
                            _buildControlButton(
                                Icons.forward_10,
                                () => player.seek(Duration(
                                    milliseconds:
                                        (_currentPosition + 10000).toInt()))),
                          ] else ...[
                            _buildControlButton(Icons.volume_up, () {}),
                          ],

                          _buildControlButton(Icons.speed, _showQualityMenu),
                          _buildControlButton(
                              Icons.subtitles, _showSubtitleMenu),
                          _buildControlButton(Icons.fullscreen, () {}),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onPressed) {
    return IconButton(
      style: IconButton.styleFrom(
          backgroundColor: Colors.white12,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.all(12)),
      icon: Icon(icon, color: Colors.white, size: 24),
      onPressed: onPressed,
    );
  }
}
