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

  bool _controlsVisible = true;
  double _currentPosition = 0.0;
  Duration _duration = Duration.zero;

  double _brightness = 0.5;
  double _volume = 1.0;
  bool _showVolumeIndicator = false;
  bool _showBrightnessIndicator = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex ?? 0;
    _iniciarPlayer();
    _initBrightness();
  }

  Future<void> _initBrightness() async {
    try {
      _brightness = await ScreenBrightness().application;
    } catch (e) {
      debugPrint("Erro Brilho: $e");
    }
  }

  void _iniciarPlayer() {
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

  void _proximoCanal() {
    if (widget.playlist == null || widget.playlist!.isEmpty) return;
    if (_currentIndex < widget.playlist!.length - 1) {
      setState(() => _currentIndex++);
      final nextChannel = widget.playlist![_currentIndex];
      final url =
          '${widget.server}/live/${widget.username}/${widget.password}/${nextChannel['stream_id']}.ts';
      player.open(Media(url));
    }
  }

  void _canalAnterior() {
    if (widget.playlist == null || widget.playlist!.isEmpty) return;
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      final prevChannel = widget.playlist![_currentIndex];
      final url =
          '${widget.server}/live/${widget.username}/${widget.password}/${prevChannel['stream_id']}.ts';
      player.open(Media(url));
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
      // TRY/CATCH ADICIONADO PARA EVITAR CRASH NO WINDOWS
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
        widget.playlist != null) {
      _showPlaylistBottomSheet();
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (widget.isLive) return;
    if (details.primaryVelocity! > 500) {
      player.seek(Duration(milliseconds: (_currentPosition + 10000).toInt()));
    } else if (details.primaryVelocity! < -500) {
      player.seek(Duration(milliseconds: (_currentPosition - 10000).toInt()));
    }
  }

  void _showPlaylistBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black.withOpacity(0.8),
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, controller) => ListView.builder(
          controller: controller,
          itemCount: widget.playlist!.length,
          itemBuilder: (context, index) {
            final ch = widget.playlist![index];
            final isSelected = index == _currentIndex;
            return ListTile(
              leading: Image.network(ch['stream_icon'] ?? '',
                  width: 40,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.tv, color: Colors.grey)),
              title: Text(ch['name'],
                  style: TextStyle(
                      color: isSelected ? Colors.deepOrange : Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _currentIndex = index);
                final url =
                    '${widget.server}/live/${widget.username}/${widget.password}/${ch['stream_id']}.ts';
                player.open(Media(url));
              },
            );
          },
        ),
      ),
    );
  }

  void _showVolumeSlider() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Volume', style: TextStyle(color: Colors.white)),
        content: StatefulBuilder(
          builder: (context, setModalState) {
            return Slider(
              value: _volume,
              min: 0.0,
              max: 1.0,
              activeColor: Colors.deepOrange,
              onChanged: (val) {
                setModalState(() => _volume = val);
                setState(() => _volume = val);
                player.setVolume(val * 100);
              },
            );
          },
        ),
      ),
    );
  }

  void _showSubtitleMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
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
                title: const Text('Automático (Se houver)',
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
    // VERIFICAÇÃO DE SEGURANÇA PARA O TÍTULO (Evita o Red Screen)
    String tituloSeguro = widget.channelName;
    if (widget.isLive &&
        widget.playlist != null &&
        widget.playlist!.isNotEmpty &&
        _currentIndex < widget.playlist!.length) {
      tituloSeguro =
          widget.playlist![_currentIndex]['name'] ?? widget.channelName;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _controlsVisible = !_controlsVisible),
        onVerticalDragUpdate: _onVerticalDragUpdate,
        onVerticalDragEnd: _onVerticalDragEnd,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: Stack(
          children: [
            Center(child: Video(controller: controller)),
            if (_showVolumeIndicator || _showBrightnessIndicator)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          _showVolumeIndicator
                              ? Icons.volume_up
                              : Icons.brightness_6,
                          color: Colors.white,
                          size: 40),
                      const SizedBox(height: 10),
                      Text(
                          '${((_showVolumeIndicator ? _volume : _brightness) * 100).toInt()}%',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 20)),
                    ],
                  ),
                ),
              ),
            if (_controlsVisible) ...[
              Positioned(
                top: 20,
                left: 20,
                right: 20,
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                        child: Container(
                          color: Colors.white24,
                          child: IconButton(
                              icon: const Icon(Icons.arrow_back,
                                  color: Colors.white),
                              onPressed: () => Navigator.pop(context)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                        child: Text(tituloSeguro,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis)),
                  ],
                ),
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                                    thumbColor: Colors.deepOrange),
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
                          IconButton(
                              icon: const Icon(Icons.subtitles,
                                  color: Colors.white),
                              onPressed: _showSubtitleMenu),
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

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }
}
