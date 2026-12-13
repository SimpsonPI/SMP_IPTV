import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';

class PlayerScreen extends StatefulWidget {
  final String channelName;
  final String server;
  final String username;
  final String password;
  final String streamId;
  final String? directUrl;
  final bool isLive;
  final List<dynamic>? playlist;
  final int? initialIndex;

  const PlayerScreen({
    super.key,
    required this.channelName,
    required this.server,
    required this.username,
    required this.password,
    required this.streamId,
    this.directUrl,
    this.isLive = false,
    this.playlist,
    this.initialIndex,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player player = Player();
  late final VideoController controller = VideoController(player);

  late String _currentStreamId;
  String? _currentDirectUrl;
  int _currentIndex = 0;

  bool _controlsVisible = true;
  double _currentPosition = 0.0;
  Duration _duration = Duration.zero;

  double _brightness = 0.5;
  double _volume = 1.0;
  bool _showVolumeIndicator = false;
  bool _showBrightnessIndicator = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex ?? 0;
    _currentStreamId = widget.streamId;
    _currentDirectUrl = widget.directUrl;
    _initBrightness();

    // LÓGICA SIMPLES QUE FUNCIONAVA
    final url = _currentDirectUrl ??
        '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts';
    player.open(Media(url));

    player.stream.position.listen((pos) {
      if (mounted)
        setState(() => _currentPosition = pos.inMilliseconds.toDouble());
    });
    player.stream.duration.listen((dur) {
      if (mounted) setState(() => _duration = dur);
    });
  }

  Future<void> _initBrightness() async {
    try {
      _brightness = await ScreenBrightness().application;
    } catch (e) {}
  }

  void _proximoCanal() {
    if (widget.playlist == null || widget.playlist!.isEmpty) return;
    if (_currentIndex < widget.playlist!.length - 1) {
      setState(() => _currentIndex++);
      final next = widget.playlist![_currentIndex];
      _currentStreamId = next['stream_id'].toString();
      _currentDirectUrl = null;
      player.open(Media(
          '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
    }
  }

  void _canalAnterior() {
    if (widget.playlist == null || widget.playlist!.isEmpty) return;
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      final prev = widget.playlist![_currentIndex];
      _currentStreamId = prev['stream_id'].toString();
      _currentDirectUrl = null;
      player.open(Media(
          '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    final delta = details.primaryDelta! / 200.0;
    final width = MediaQuery.of(context).size.width;
    if (details.globalPosition.dx < width / 2) {
      setState(() {
        _brightness = (_brightness - delta).clamp(0.0, 1.0);
        _showBrightnessIndicator = true;
      });
      try {
        ScreenBrightness().setApplicationScreenBrightness(_brightness);
      } catch (e) {}
    } else {
      setState(() {
        _volume = (_volume - delta).clamp(0.0, 1.0);
        _showVolumeIndicator = true;
      });
      player.setVolume(_volume * 100);
    }
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    setState(() {
      _showBrightnessIndicator = false;
      _showVolumeIndicator = false;
    });
    if (details.primaryVelocity! < -500 &&
        widget.isLive &&
        widget.playlist != null) _showPlaylistBottomSheet();
  }

  void _showPlaylistBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.95),
                Colors.deepOrange.withOpacity(0.85),
                Colors.black.withOpacity(0.95)
              ],
              stops: const [
                0.0,
                0.5,
                1.0
              ]),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          builder: (_, controller) => Column(
            children: [
              const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Canais da Categoria',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold))),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemCount: widget.playlist!.length,
                  itemBuilder: (context, index) {
                    final ch = widget.playlist![index];
                    return ListTile(
                      leading: Image.network(ch['stream_icon'] ?? '',
                          width: 40,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.tv, color: Colors.grey)),
                      title: Text(ch['name'],
                          style: TextStyle(
                              color: index == _currentIndex
                                  ? Colors.deepOrange
                                  : Colors.white)),
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _currentIndex = index;
                          _currentStreamId = ch['stream_id'].toString();
                          _currentDirectUrl = null;
                        });
                        player.open(Media(
                            '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showVolumeSlider() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent, // Remove o fundo branco padrão
        elevation: 0,
        child: Container(
          width: 250, // Tamanho compacto e elegante
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.85), // Fundo escuro translúcido
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.volume_up, color: Colors.white, size: 32),
              const SizedBox(height: 10),
              StatefulBuilder(
                builder: (context, setModalState) => SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: Colors.deepOrange,
                    thumbColor: Colors.deepOrange,
                    overlayColor: Colors.deepOrange.withOpacity(0.2),
                  ),
                  child: Slider(
                    value: _volume,
                    min: 0.0,
                    max: 1.0,
                    onChanged: (val) {
                      setModalState(() => _volume = val);
                      setState(() => _volume = val);
                      player.setVolume(val * 100);
                    },
                  ),
                ),
              ),
              Text('${(_volume * 100).toInt()}%',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String titulo = widget.channelName;
    if (widget.isLive &&
        widget.playlist != null &&
        widget.playlist!.isNotEmpty &&
        _currentIndex < widget.playlist!.length) {
      titulo = widget.playlist![_currentIndex]['name'] ?? widget.channelName;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _controlsVisible = !_controlsVisible),
        onVerticalDragUpdate: _onVerticalDragUpdate,
        onVerticalDragEnd: _onVerticalDragEnd,
        child: Stack(
          children: [
            // 1. FUNDO LARANJA (EXATO)
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black,
                      Color(0xFF3A0D00),
                      Color(0xFFFF4500),
                      Color(0xFF3A0D00),
                      Colors.black,
                    ],
                    stops: [0.0, 0.25, 0.5, 0.75, 1.0],
                  ),
                ),
              ),
            ),

            // 2. VÍDEO
            Center(child: Video(controller: controller)),

            // 3. INDICADOR DE VOLUME / BRILHO
            if (_showVolumeIndicator || _showBrightnessIndicator)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                        _showVolumeIndicator
                            ? Icons.volume_up
                            : Icons.brightness_6,
                        color: Colors.white,
                        size: 40),
                    Text(
                        '${((_showVolumeIndicator ? _volume : _brightness) * 100).toInt()}%',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 20)),
                  ]),
                ),
              ),

            // 4. CONTROLES
            if (_controlsVisible) ...[
              Positioned(
                top: 20,
                left: 20,
                right: 20,
                child: Row(children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                          child: Container(
                              color: Colors.black45,
                              child: IconButton(
                                  icon: const Icon(Icons.arrow_back,
                                      color: Colors.white),
                                  onPressed: () => Navigator.pop(context))))),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Text(titulo,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis)),
                ]),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black87, Colors.transparent])),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (!widget.isLive)
                      Row(children: [
                        Text(
                            _formatDuration(Duration(
                                milliseconds: _currentPosition.toInt())),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                        Expanded(
                            child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: Colors.deepOrange,
                                    thumbColor: Colors.deepOrange),
                                child: Slider(
                                    value: _currentPosition.clamp(
                                        0.0,
                                        _duration.inMilliseconds > 0
                                            ? _duration.inMilliseconds
                                                .toDouble()
                                            : 1.0),
                                    min: 0.0,
                                    max: _duration.inMilliseconds > 0
                                        ? _duration.inMilliseconds.toDouble()
                                        : 1.0,
                                    onChanged: (val) {
                                      setState(() => _currentPosition = val);
                                      player.seek(
                                          Duration(milliseconds: val.toInt()));
                                    }))),
                        Text(_formatDuration(_duration),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                      ]),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        if (widget.isLive) ...[
                          IconButton(
                              icon: const Icon(Icons.skip_previous,
                                  color: Colors.white, size: 36),
                              onPressed: _canalAnterior),
                          IconButton(
                              icon: Icon(
                                  player.state.playing
                                      ? Icons.pause_circle_filled
                                      : Icons.play_circle_filled,
                                  color: Colors.deepOrange,
                                  size: 60),
                              onPressed: () => player.playOrPause()),
                          IconButton(
                              icon: const Icon(Icons.skip_next,
                                  color: Colors.white, size: 36),
                              onPressed: _proximoCanal),
                        ] else ...[
                          IconButton(
                              icon: const Icon(Icons.replay_10,
                                  color: Colors.white),
                              onPressed: () => player.seek(Duration(
                                  milliseconds:
                                      (_currentPosition - 10000).toInt()))),
                          IconButton(
                              icon: Icon(
                                  player.state.playing
                                      ? Icons.pause_circle_filled
                                      : Icons.play_circle_filled,
                                  color: Colors.deepOrange,
                                  size: 60),
                              onPressed: () => player.playOrPause()),
                          IconButton(
                              icon: const Icon(Icons.forward_10,
                                  color: Colors.white),
                              onPressed: () => player.seek(Duration(
                                  milliseconds:
                                      (_currentPosition + 10000).toInt()))),
                        ],
                        IconButton(
                            icon: const Icon(Icons.volume_up,
                                color: Colors.white),
                            onPressed: _showVolumeSlider),
                      ],
                    ),
                  ]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }
}
