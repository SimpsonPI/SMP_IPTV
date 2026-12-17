import 'dart:async';

import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/player/widgets/player_controls.dart';
import 'package:iptv_player/features/player/widgets/player_playlist_sheet.dart';
import 'package:iptv_player/features/player/widgets/player_volume_dialog.dart';
import 'package:iptv_player/features/player/widgets/player_top_bar.dart';
import 'package:iptv_player/features/player/widgets/player_status_overlay.dart';
import 'package:iptv_player/features/player/widgets/player_background.dart';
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
  final EpgXmlRepository _epgRepo = EpgXmlRepository();

  late String _currentStreamId;
  String? _currentDirectUrl;
  int _currentIndex = 0;
  List<EpgProgramItem> _liveEpgPrograms = [];
  int _openToken = 0;
  Timer? _firstFrameTimer;
  int _reconnectAttempt = 0;
  Timer? _reconnectTimer;
  static const int _maxReconnectAttempts = 3;
  List<String> _candidateUrls = [];
  int _currentCandidateIndex = 0;
  static const bool _preferHlsFirst = true;

  bool _controlsVisible = true;
  bool _isBuffering = false;
  bool _hasError = false;
  double _currentPosition = 0.0;
  Duration _duration = Duration.zero;
  Offset? _doubleTapPosition;
  IconData? _seekFeedbackIcon;
  String? _seekFeedbackText;
  bool _showSeekFeedback = false;
  Timer? _feedbackTimer;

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

    player.stream.buffering.listen((buffering) {
      if (!mounted) return;
      setState(() => _isBuffering = buffering);
      if (!buffering) {
        _firstFrameTimer?.cancel();
        _reconnectAttempt = 0;
        _reconnectTimer?.cancel();
      }
    });
    player.stream.error.listen((_) {
      if (!mounted) return;
      if (widget.isLive && _reconnectAttempt < _maxReconnectAttempts) {
        _firstFrameTimer?.cancel();
        _agendarReconexao();
        return;
      }
      if (widget.isLive &&
          _currentCandidateIndex < _candidateUrls.length - 1) {
        _firstFrameTimer?.cancel();
        unawaited(_abrirCandidato(_currentCandidateIndex + 1));
      } else {
        setState(() {
          _isBuffering = false;
          _hasError = true;
        });
      }
    });
    player.stream.position.listen((pos) {
      if (mounted) {
        setState(() => _currentPosition = pos.inMilliseconds.toDouble());
      }
    });
    player.stream.duration.listen((dur) {
      if (mounted) {
        setState(() => _duration = dur);
      }
    });
    unawaited(_iniciarPlayer());
    unawaited(_loadLiveEpg());
  }

  Future<void> _iniciarPlayer() async {
    _firstFrameTimer?.cancel();
    _openToken++;
    _candidateUrls = _buildCandidates();
    _currentCandidateIndex = 0;
    setState(() {
      _isBuffering = true;
      _hasError = false;
    });
    await _applyLiveTuning();
    if (!mounted) return;
    await _abrirCandidato(0);
  }

  List<String> _buildCandidates() {
    final directUrl = _currentDirectUrl;
    if (directUrl != null && directUrl.isNotEmpty) return [directUrl];

    final base =
        '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId';
    return _preferHlsFirst
        ? ['$base.m3u8', '$base.ts']
        : ['$base.ts', '$base.m3u8'];
  }

  Future<void> _abrirCandidato(int index) async {
    if (!mounted) return;
    final token = _openToken;
    _firstFrameTimer?.cancel();
    if (index >= _candidateUrls.length) {
      setState(() {
        _isBuffering = false;
        _hasError = true;
      });
      return;
    }

    _currentCandidateIndex = index;
    setState(() {
      _isBuffering = true;
      _hasError = false;
    });

    try {
      await player.open(
        Media(_candidateUrls[index], httpHeaders: _liveHeaders()),
      );
    } on Exception catch (_) {
      debugPrint('Failed to open stream candidate $index; trying fallback.');
      if (token == _openToken && mounted) {
        await _abrirCandidato(index + 1);
      }
      return;
    }

    if (token != _openToken || !mounted) return;
    _firstFrameTimer = Timer(
      Duration(seconds: index == 0 ? 4 : 6),
      () {
        if (_isBuffering && !_hasError && token == _openToken) {
          unawaited(_abrirCandidato(index + 1));
        }
      },
    );
  }

  Map<String, String> _liveHeaders() {
    return {
      'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      'Referer': widget.server,
      'Accept': '*/*',
    };
  }

  Future<void> _applyLiveTuning() async {
    if (!widget.isLive) return;
    final dynamic native = player.platform;
    if (native == null) return;

    try {
      await native.setProperty('cache', 'yes');
      await native.setProperty('cache-secs', '3');
      await native.setProperty('cache-pause', 'no');
      await native.setProperty('cache-on-disk', 'no');
      await native.setProperty('demuxer-readahead-secs', '1');
      await native.setProperty('demuxer-max-bytes', '33554432');
      await native.setProperty('demuxer-max-back-bytes', '0');
      await native.setProperty('network-timeout', '12');
      await native.setProperty(
        'stream-lavf-o',
        'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5,multiple_requests=1',
      );
      await native.setProperty('hls-live-edge', '1');
    } on Exception catch (error, stackTrace) {
      debugPrint('Failed to apply live playback tuning: $error\n$stackTrace');
    }
  }

  void _agendarReconexao() {
    if (!widget.isLive) return;
    if (_reconnectAttempt >= _maxReconnectAttempts) return;
    _reconnectTimer?.cancel();
    final delay = Duration(seconds: 1 << _reconnectAttempt);
    _reconnectTimer = Timer(delay, () {
      if (!mounted) return;
      _reconnectAttempt++;
      unawaited(_iniciarPlayer());
    });
  }

  void _resetReconnectState() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectAttempt = 0;
  }

  String? _currentEpgChannelId() {
    if (widget.playlist != null && _currentIndex < widget.playlist!.length) {
      final ch = widget.playlist![_currentIndex];
      final id = ch['epg_channel_id']?.toString();
      if (id != null && id.isNotEmpty) return id;
    }
    return null;
  }

  String _currentChannelName() {
    if (widget.playlist != null && _currentIndex < widget.playlist!.length) {
      return widget.playlist![_currentIndex]['name']?.toString() ??
          widget.channelName;
    }
    return widget.channelName;
  }

  Future<void> _loadLiveEpg() async {
    if (!widget.isLive) return;
    await _epgRepo.loadEpg(forceRefresh: false);
    final programs = _epgRepo.getProgramsForChannel(
      epgChannelId: _currentEpgChannelId(),
      channelName: _currentChannelName(),
    );
    if (!mounted) return;
    setState(() => _liveEpgPrograms = programs);
  }

  Future<Map<String, EpgProgramItem?>> _buildEpgMapForPlaylist() async {
    if (widget.playlist == null || widget.playlist!.isEmpty) return {};
    await _epgRepo.loadEpg(forceRefresh: false);
    final map = <String, EpgProgramItem?>{};
    for (final ch in widget.playlist!) {
      final id = ch['stream_id']?.toString() ?? '';
      final epgId = ch['epg_channel_id']?.toString();
      final name = ch['name']?.toString();
      map[id] = _epgRepo.getCurrentProgram(
        epgChannelId: epgId,
        channelName: name,
      );
    }
    return map;
  }

  void _handleDoubleTap() {
    final pos = _doubleTapPosition;
    if (pos == null || !mounted) return;
    final width = MediaQuery.sizeOf(context).width;
    final isLeft = pos.dx < width / 3;
    final isRight = pos.dx > width * 2 / 3;
    if (!isLeft && !isRight) {
      player.playOrPause();
      _showFeedback(
        icon: player.state.playing ? Icons.pause : Icons.play_arrow,
        text: null,
      );
      return;
    }
    if (widget.isLive) return;
    final delta = isLeft ? -10000 : 10000;
    final maxMs = _duration.inMilliseconds > 0 ? _duration.inMilliseconds : 0;
    final newPos =
        (_currentPosition + delta).clamp(0.0, maxMs.toDouble()).toInt();
    player.seek(Duration(milliseconds: newPos));
    _showFeedback(
      icon: isLeft ? Icons.replay_10 : Icons.forward_10,
      text: isLeft ? '-10s' : '+10s',
    );
  }

  void _showFeedback({required IconData icon, String? text}) {
    setState(() {
      _seekFeedbackIcon = icon;
      _seekFeedbackText = text;
      _showSeekFeedback = true;
    });
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _showSeekFeedback = false);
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
      setState(() {
        _currentIndex++;
        _liveEpgPrograms = [];
      });
      final next = widget.playlist![_currentIndex];
      _currentStreamId = next['stream_id'].toString();
      _currentDirectUrl = null;
      _resetReconnectState();
      player.open(Media(
          '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
      unawaited(_loadLiveEpg());
    }
  }

  void _canalAnterior() {
    if (widget.playlist == null || widget.playlist!.isEmpty) return;
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _liveEpgPrograms = [];
      });
      final prev = widget.playlist![_currentIndex];
      _currentStreamId = prev['stream_id'].toString();
      _currentDirectUrl = null;
      _resetReconnectState();
      player.open(Media(
          '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
      unawaited(_loadLiveEpg());
    }
  }

  @override
  void dispose() {
    _openToken++;
    _firstFrameTimer?.cancel();
    _reconnectTimer?.cancel();
    _feedbackTimer?.cancel();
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
        widget.playlist != null) {
      unawaited(_showPlaylistBottomSheet());
    }
  }

  Future<void> _showPlaylistBottomSheet() async {
    if (widget.playlist == null || widget.playlist!.isEmpty) return;
    final epgMap = widget.isLive
        ? await _buildEpgMapForPlaylist()
        : <String, EpgProgramItem?>{};
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => PlayerPlaylistSheet(
        playlist: widget.playlist!,
        currentIndex: _currentIndex,
        epgByStreamId: epgMap,
        onChannelSelected: (index, ch) {
          setState(() {
            _currentIndex = index;
            _liveEpgPrograms = [];
            _currentStreamId = ch['stream_id'].toString();
            _currentDirectUrl = null;
          });
          _resetReconnectState();
          player.open(Media(
              '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
          unawaited(_loadLiveEpg());
        },
      ),
    );
  }

  void _showVolumeSlider() {
    showDialog(
      context: context,
      builder: (ctx) => PlayerVolumeDialog(
        initialVolume: _volume,
        onChanged: (val) {
          setState(() => _volume = val);
          player.setVolume(val * 100);
        },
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
        onDoubleTapDown: (details) =>
            _doubleTapPosition = details.localPosition,
        onDoubleTap: _handleDoubleTap,
        onVerticalDragUpdate: _onVerticalDragUpdate,
        onVerticalDragEnd: _onVerticalDragEnd,
        child: Stack(
          children: [
            const PlayerBackground(),

            Center(child: Video(controller: controller)),

            // 3. INDICADOR DE VOLUME / BRILHO
            PlayerStatusOverlay(
              showVolume: _showVolumeIndicator,
              showBrightness: _showBrightnessIndicator,
              volume: _volume,
              brightness: _brightness,
            ),

            // 4. CONTROLES
            if (_controlsVisible) ...[
              PlayerTopBar(
                title: titulo,
                onBack: () => Navigator.pop(context),
              ),
              PlayerControls(
                isLive: widget.isLive,
                livePrograms: widget.isLive ? _liveEpgPrograms : const [],
                isPlaying: player.state.playing,
                currentPosition: _currentPosition,
                duration: _duration,
                onPlayPause: () => player.playOrPause(),
                onPrevious: _canalAnterior,
                onNext: _proximoCanal,
                onVolumeTap: _showVolumeSlider,
                onSeek: (val) {
                  setState(() => _currentPosition = val);
                  player.seek(Duration(milliseconds: val.toInt()));
                },
              ),
            ],
            if (_showSeekFeedback)
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _seekFeedbackIcon ?? Icons.play_arrow,
                        color: Colors.white,
                        size: 40,
                      ),
                      if (_seekFeedbackText != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          _seekFeedbackText!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
