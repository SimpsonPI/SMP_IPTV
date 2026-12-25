import 'dart:ui' show ImageFilter;
import 'dart:async';

import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/epg/data/epg_short_service.dart';
import 'package:iptv_player/features/player/widgets/player_controls.dart';
import 'package:iptv_player/features/player/widgets/player_playlist_sheet.dart';
import 'package:iptv_player/features/player/widgets/player_volume_dialog.dart';
import 'package:iptv_player/features/player/widgets/player_top_bar.dart';
import 'package:iptv_player/features/player/widgets/player_status_overlay.dart';
import 'package:iptv_player/features/player/widgets/player_background.dart';
import 'package:iptv_player/core/utils/tv_detector.dart';
import 'package:iptv_player/core/utils/channel_filter.dart';
import 'package:iptv_player/core/storage/channel_resolution_service.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';
import 'package:iptv_player/core/media/media_session_bridge.dart';
import 'package:iptv_player/core/media/media_session_handler.dart';
import 'package:iptv_player/main.dart' show audioHandler;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:iptv_player/services/xtream_service.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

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
  Map<String, String> _resolutionChoices = {};
  List<EpgProgramItem> _liveEpgPrograms = [];
  bool _showEpgToast = false;
  Timer? _epgToastTimer;
  EpgProgramItem? _epgToastProgram;
  int _openToken = 0;
  Timer? _firstFrameTimer;
  int _reconnectAttempt = 0;
  Timer? _reconnectTimer;
  static const int _maxReconnectAttempts = 3;
  List<String> _candidateUrls = [];
  int _currentCandidateIndex = 0;
  static const bool _preferHlsFirst = false;

  bool _controlsVisible = true;
  bool _isBuffering = false;
  bool _hasError = false;
  bool _fallbackPlaylistLoaded = false;
  List<Map<String, dynamic>> _fallbackPlaylist = [];
  double _currentPosition = 0.0;
  Duration _duration = Duration.zero;
  Offset? _doubleTapPosition;
  IconData? _seekFeedbackIcon;
  String? _seekFeedbackText;
  bool _showSeekFeedback = false;
  Timer? _feedbackTimer;
  Timer? _autohideTimer;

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
    _syncCurrentIndexToPlaylist();
    unawaited(_loadResolutionChoices());
    HardwareKeyboard.instance.addHandler(_handleKey);
    _resetAutohideTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initBrightness();
      unawaited(_loadLiveEpg());
      unawaited(_loadFallbackPlaylistIfNeeded());
    });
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
      if (widget.isLive && _currentCandidateIndex < _candidateUrls.length - 1) {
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
        _syncMediaSession();
      }
    });
    player.stream.playing.listen((playing) {
      if (mounted) {
        _syncMediaSession(playing: playing);
      }
    });

    MediaSessionBridge.onPlay = () => player.play();
    MediaSessionBridge.onPause = () => player.pause();
    MediaSessionBridge.onNext = _proximoCanal;
    MediaSessionBridge.onPrevious = _canalAnterior;
    MediaSessionBridge.onSeek = (position) => player.seek(position);
    MediaSessionBridge.onStop = () {
      if (mounted) Navigator.of(context).maybePop();
    };
    _syncMediaSession();

    unawaited(_iniciarPlayer());
    unawaited(WakelockPlus.enable());
  }

  Future<void> _loadResolutionChoices() async {
    final choices = await ChannelResolutionService.loadChoices();
    if (!mounted) return;
    setState(() {
      _resolutionChoices = choices;
      _syncCurrentIndexToPlaylist();
    });
  }

  void _syncCurrentIndexToPlaylist() {
    final groups = _groupedPlaylist();
    if (groups.isEmpty) {
      if (mounted) {
        debugPrint('[PLAYER] aviso suprimido');
      }
      return;
    }
    final currentIndex = groups.indexWhere(
      (group) => group.versions.any(
        (version) => version['stream_id']?.toString() == _currentStreamId,
      ),
    );
    if (currentIndex >= 0) {
      _currentIndex = currentIndex;
    } else {
      _currentIndex = _currentIndex.clamp(0, groups.length - 1);
    }
  }

  List<ChannelGroup> _groupedPlaylist() {
    final playlist = widget.playlist ?? _fallbackPlaylist;
    if (playlist.isEmpty) return [];

    final channels = <dynamic>[];
    final savedChoices = Map<String, String>.of(_resolutionChoices);
    for (final item in playlist) {
      if (item is! Map) continue;
      final versions = item['versions'];
      if (versions is! List || versions.isEmpty) {
        channels.add(item);
        continue;
      }

      final itemName = item['name']?.toString() ?? '';
      final baseKey =
          item['baseKey']?.toString() ?? ChannelGrouper.baseKeyOf(itemName);
      final selectedStreamId = item['stream_id']?.toString() ?? '';
      if (baseKey.isNotEmpty && selectedStreamId.isNotEmpty) {
        savedChoices.putIfAbsent(baseKey, () => selectedStreamId);
      }

      for (final version in versions) {
        if (version is! Map) continue;
        final raw = version['raw'];
        final channel = raw is Map
            ? Map<String, dynamic>.from(raw)
            : Map<String, dynamic>.from(version);
        channel['stream_id'] = version['stream_id']?.toString() ?? '';
        channel['name'] = version['name']?.toString() ?? itemName;
        channel['stream_icon'] ??= item['stream_icon'];
        channels.add(channel);
      }
    }

    return ChannelGrouper.group(channels, savedChoices);
  }

  List<Map<String, dynamic>> _playlistMapsForGroups(
    List<ChannelGroup> groups,
  ) {
    return groups.map((group) {
      final selected = group.selectedVersion;
      final raw = selected['raw'];
      final channel =
          raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      return {
        ...channel,
        'baseKey': group.baseKey,
        'stream_id': group.selectedStreamId,
        'name': group.displayName,
        'stream_icon': group.icon ?? channel['stream_icon'],
        'versions': group.versions,
      };
    }).toList();
  }

  void _syncMediaSession({bool? playing}) {
    final handler = audioHandler;
    if (handler is! MediaSessionHandler) return;

    handler.updateNowPlaying(
      id: _currentStreamId,
      title: _currentTitleForMediaSession(),
      isLive: widget.isLive,
      playing: playing ?? player.state.playing,
      position: widget.isLive
          ? null
          : Duration(milliseconds: _currentPosition.toInt()),
      duration: widget.isLive ? null : _duration,
    );
  }

  String _currentTitleForMediaSession() {
    final playlist = _playlistMapsForGroups(_groupedPlaylist());
    if (_currentIndex >= 0 && _currentIndex < playlist.length) {
      return playlist[_currentIndex]['name']?.toString() ?? widget.channelName;
    }
    return widget.channelName;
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

  void _showResolutionSheet() {
    final groups = _groupedPlaylist();
    if (groups.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Sem playlist de canais para resolucao.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    final group = groups.firstWhere(
      (g) => g.versions.any(
        (v) => v['stream_id']?.toString() == _currentStreamId,
      ),
      orElse: () => groups.first,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF16110D).withValues(alpha: 0.55),
                border: Border.all(color: Colors.white12, width: 1),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final version in group.versions)
                    ListTile(
                      leading: Icon(
                        version['stream_id']?.toString() == _currentStreamId
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color:
                            version['stream_id']?.toString() == _currentStreamId
                                ? const Color(0xFFFF6D1A)
                                : const Color(0xFF7C6E61),
                      ),
                      title: Text(
                        version['name']?.toString() ?? '',
                        style: const TextStyle(color: Color(0xFFF5F1EA)),
                      ),
                      selected:
                          version['stream_id']?.toString() == _currentStreamId,
                      selectedTileColor:
                          const Color(0xFFFF8A00).withValues(alpha: 0.12),
                      onTap: () {
                        final streamId = version['stream_id'].toString();
                        Navigator.pop(sheetContext);
                        _selectResolution(streamId);
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _selectResolution(String streamId) {
    if (streamId == _currentStreamId) return;
    setState(() {
      _currentStreamId = streamId;
      _currentDirectUrl = null;
    });
    _candidateUrls = _buildCandidates();
    _abrirCandidato(0);
  }

  List<String> _buildCandidates() {
    final directUrl = _currentDirectUrl;
    if (directUrl != null && directUrl.isNotEmpty) return [directUrl];

    final base =
        '${widget.server}/${widget.isLive ? 'live' : 'movie'}/${widget.username}/${widget.password}/$_currentStreamId';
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
    _syncMediaSession(playing: player.state.playing);
    _firstFrameTimer = Timer(
      Duration(
          seconds: index == 0
              ? 2
              : index == 1
                  ? 4
                  : 6),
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
      await native.setProperty('cache-secs', '1');
      await native.setProperty('cache-pause', 'no');
      await native.setProperty('cache-on-disk', 'no');
      await native.setProperty('demuxer-readahead-secs', '1');
      await native.setProperty('demuxer-max-bytes', '8388608');
      await native.setProperty('demuxer-max-back-bytes', '0');
      await native.setProperty('network-timeout', '6');
      await native.setProperty(
        'demuxer-lavf-o',
        'analyzeduration=500000,probesize=500000',
      );
      await native.setProperty('video-sync', 'audio');
      if (TvDetector.isTv) {
        await native.setProperty('cache-secs', '1');
        await native.setProperty('demuxer-max-bytes', '4194304');
        await native.setProperty('demuxer-readahead-secs', '0');
      }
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
    final playlist = widget.playlist;

    if (playlist == null) return null;

    for (final item in playlist) {
      if (item is! Map) continue;

      final versions = item['versions'];

      if (versions is List) {
        for (final version in versions) {
          if (version is! Map) continue;

          final id = version['stream_id']?.toString();

          if (id == _currentStreamId) {
            final raw = version['raw'];
            final epgId = raw is Map
                ? raw['epg_channel_id']?.toString().trim()
                : version['epg_channel_id']?.toString().trim();

            if (epgId != null && epgId.isNotEmpty) {
              return epgId;
            }
          }
        }
      } else {
        if (item['stream_id']?.toString() == _currentStreamId) {
          final epgId = item['epg_channel_id']?.toString().trim();

          if (epgId != null && epgId.isNotEmpty) {
            return epgId;
          }
        }
      }
    }

    return null;
  }

  String _currentChannelName() {
    final playlist = _playlistMapsForGroups(_groupedPlaylist());
    if (_currentIndex >= 0 && _currentIndex < playlist.length) {
      return playlist[_currentIndex]['name']?.toString() ?? widget.channelName;
    }
    return widget.channelName;
  }

  Future<void> _loadFallbackPlaylistIfNeeded() async {
    if (widget.playlist != null || _fallbackPlaylistLoaded) return;
    _fallbackPlaylistLoaded = true;

    try {
      final categories = await XtreamService.getLiveCategories(
        server: widget.server,
        username: widget.username,
        password: widget.password,
      );
      final streams = await XtreamService.getLiveStreams(
        server: widget.server,
        username: widget.username,
        password: widget.password,
        categoryId: '',
      );

      if (!mounted) return;

      final categoryNameById = <String, String>{};
      for (final cat in categories) {
        if (cat is! Map) continue;
        final id = cat['category_id']?.toString() ?? '';
        final name = cat['category_name']?.toString() ?? '';
        if (id.isNotEmpty) categoryNameById[id] = name;
      }

      // Categoria real do canal atual
      String? currentCategoryId;
      for (final ch in streams) {
        if (ch is! Map) continue;
        final sid = ch['stream_id']?.toString() ?? '';
        final name = ch['name']?.toString() ?? '';
        if (sid == _currentStreamId ||
            name.toLowerCase() == widget.channelName.toLowerCase()) {
          currentCategoryId = ch['category_id']?.toString();
          break;
        }
      }

      // Detecta a marca do canal atual (ignorando prefixos genericos como "Canal")
      final genericWords = ['canal', 'tv', 'fhd', 'hd', 'sd', '4k', 'uhd'];
      final currentNameLower = widget.channelName.toLowerCase();
      final tokens = currentNameLower
          .split(RegExp(r'\s+'))
          .where((t) => t.isNotEmpty && !genericWords.contains(t))
          .toList();
      final brand = tokens.isNotEmpty ? tokens.first : '';

      final mapped = streams
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((ch) {
            final sid = ch['stream_id']?.toString() ?? '';
            if (sid == _currentStreamId) return false; // nao mostra o canal atual

            final name = ch['name']?.toString() ?? '';
            final nameLower = name.toLowerCase();
            final catId = ch['category_id']?.toString() ?? '';
            final catName = categoryNameById[catId] ??
                ch['category_name']?.toString() ??
                '';

            if (ChannelFilter.isBlocked(name, categoryName: catName)) {
              return false;
            }

            // 1) Se detectou uma marca valida (ex.: sony, telecine, hbo),
            //    mantem canais que contenham essa marca no nome
            if (brand.isNotEmpty && brand != 'de' && brand != 'do') {
              if (nameLower.contains(brand)) return true;
            }

            // 2) Senao, usa a categoria real do canal atual
            if (currentCategoryId != null && currentCategoryId.isNotEmpty) {
              return catId == currentCategoryId;
            }

            // 3) Fallback: categoria de filmes
            final catNameLower = catName.toLowerCase();
            return catNameLower.contains('filme') ||
                catNameLower.contains('movie') ||
                catNameLower.contains('cinema') ||
                catNameLower.contains('series') ||
                catNameLower.contains('série');
          })
          .toList();

      setState(() => _fallbackPlaylist = mapped);
    } catch (_) {}
  }

  Future<void> _loadLiveEpg() async {
    if (!widget.isLive) return;
    final streamId = _currentStreamId;
    late final List<EpgProgramItem> programs;
    if (TvDetector.isTv) {
      programs = await fetchShortEpg(
        server: widget.server,
        username: widget.username,
        password: widget.password,
        streamId: streamId,
      );
    } else {
      await _epgRepo.loadEpg(forceRefresh: false);
      programs = _epgRepo.getProgramsForChannel(
        epgChannelId: _currentEpgChannelId(),
        channelName: _currentChannelName(),
      );
    }
    debugPrint(
      '[EPG DIAGNOSTICO] '
      'canal=${_currentChannelName()} | '
      'streamId=$streamId | '
      'epgId=${_currentEpgChannelId()} | '
      'programas=${programs.length}',
    );
    if (!mounted || streamId != _currentStreamId) return;
    setState(() => _liveEpgPrograms = programs);
    if (_liveEpgPrograms.isNotEmpty) {
      _mostrarEpgToast(_liveEpgPrograms.first);
    }
  }

  void _mostrarEpgToast(EpgProgramItem? p) {
    if (p == null) return;
    _epgToastTimer?.cancel();
    setState(() {
      _epgToastProgram = p;
      _showEpgToast = true;
    });
    _epgToastTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _showEpgToast = false);
    });
  }

// ignore: unused_element
  Future<Map<String, EpgProgramItem?>> _buildEpgMapForPlaylist() async {
    final playlist = _playlistMapsForGroups(_groupedPlaylist());
    if (playlist.isEmpty) return {};
    final map = <String, EpgProgramItem?>{};
    if (TvDetector.isTv) {
      final entries = await Future.wait(playlist.map((channel) async {
        final id = channel['stream_id']?.toString() ?? '';
        final programs = await fetchShortEpg(
          server: widget.server,
          username: widget.username,
          password: widget.password,
          streamId: id,
        );
        EpgProgramItem? currentProgram;
        for (final program in programs) {
          if (program.isCurrent) {
            currentProgram = program;
            break;
          }
        }
        return MapEntry(id, currentProgram);
      }));
      return Map.fromEntries(entries);
    }

    await _epgRepo.loadEpg(forceRefresh: false);
    for (final ch in playlist) {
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

  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;
    _resetAutohideTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initBrightness();
      unawaited(_loadLiveEpg());
      unawaited(_loadFallbackPlaylistIfNeeded());
    });
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.mediaPlayPause) {
      unawaited(player.playOrPause());
      return true;
    }
    if (key == LogicalKeyboardKey.mediaPlay) {
      unawaited(player.play());
      return true;
    }
    if (key == LogicalKeyboardKey.mediaPause) {
      unawaited(player.pause());
      return true;
    }
    if (key == LogicalKeyboardKey.mediaTrackNext) {
      _proximoCanal();
      return true;
    }
    if (key == LogicalKeyboardKey.mediaTrackPrevious) {
      _canalAnterior();
      return true;
    }
    if (key == LogicalKeyboardKey.mediaStop) {
      unawaited(player.stop());
      return true;
    }

    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
    return false;
  }

  void _resetAutohideTimer() {
    _autohideTimer?.cancel();
    final isWindows = defaultTargetPlatform == TargetPlatform.windows;
    final duration = isWindows || TvDetector.isTv
        ? const Duration(seconds: 30)
        : const Duration(seconds: 5);
    _autohideTimer = Timer(duration, () {
      if (mounted) setState(() => _controlsVisible = false);
    });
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
    final playlist = _playlistMapsForGroups(_groupedPlaylist());
    if (playlist.isEmpty) return;
    if (_currentIndex < playlist.length - 1) {
      setState(() {
        _currentIndex++;
        _liveEpgPrograms = [];
      });
      final next = playlist[_currentIndex];
      _currentStreamId = next['stream_id'].toString();
      _currentDirectUrl = null;
      _resetReconnectState();
      player.open(Media(
          '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
      _syncMediaSession();
    }
  }

  void _canalAnterior() {
    final playlist = _playlistMapsForGroups(_groupedPlaylist());
    if (playlist.isEmpty) return;
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _liveEpgPrograms = [];
      });
      final prev = playlist[_currentIndex];
      _currentStreamId = prev['stream_id'].toString();
      _currentDirectUrl = null;
      _resetReconnectState();
      player.open(Media(
          '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
      _syncMediaSession();
    }
  }

  @override
  void dispose() {
    _openToken++;
    HardwareKeyboard.instance.removeHandler(_handleKey);
    _firstFrameTimer?.cancel();
    _reconnectTimer?.cancel();
    _feedbackTimer?.cancel();
    _autohideTimer?.cancel();
    _epgToastTimer?.cancel();
    MediaSessionBridge.clear();
    unawaited(
      audioHandler.stop().catchError((Object error, StackTrace stackTrace) {
        debugPrint('Failed to stop media session: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
    );
    unawaited(WakelockPlus.disable());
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
    final grouped = _groupedPlaylist();
    final allChannels = _playlistMapsForGroups(grouped);

    if (allChannels.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Nenhum canal disponivel para lista.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    final epgMap = <String, EpgProgramItem?>{};
    final filtered = <Map<String, dynamic>>[];

    for (final ch in allChannels) {
      final streamId = ch['stream_id']?.toString() ?? '';
      final channelName = ch['name']?.toString() ?? '';
      final epgChannelId = ch['epg_channel_id']?.toString();

      final program = _epgRepo.getCurrentProgram(
        epgChannelId: epgChannelId,
        channelName: channelName,
      );
      if (program != null) {
        epgMap[streamId] = program;
      }
      filtered.add(ch);
    }

    if (filtered.isEmpty) {
      filtered.addAll(allChannels);
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => PlayerPlaylistSheet(
        playlist: filtered,
        currentIndex: _currentIndex,
        epgByStreamId: epgMap,
        onChannelSelected: (index, ch) {
          setState(() {
            _currentIndex = index;
            final baseKey = ch['baseKey']?.toString() ?? '';
            if (baseKey.isNotEmpty) {
              _resolutionChoices[baseKey] = ch['stream_id'].toString();
            }
            _liveEpgPrograms = [];
            _currentStreamId = ch['stream_id'].toString();
            _currentDirectUrl = null;
          });
          _resetReconnectState();
          player.open(Media(
              '${widget.server}/live/${widget.username}/${widget.password}/$_currentStreamId.ts'));
          _syncMediaSession();
          unawaited(_loadLiveEpg());
          unawaited(_loadFallbackPlaylistIfNeeded());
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

  void _showBrightnessSlider() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: StatefulBuilder(
          builder: (ctx, setDialogState) => Container(
            width: 250,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: const Color(0xFF211A15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2A211C), width: 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.brightness_6, color: Colors.white, size: 32),
                const SizedBox(height: 10),
                SliderTheme(
                  data: SliderTheme.of(ctx).copyWith(
                    activeTrackColor: const Color(0xFFFF6D1A),
                    thumbColor: const Color(0xFFFF8A00),
                    overlayColor:
                        const Color(0xFFFF8A00).withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: _brightness.clamp(0.0, 1.0),
                    min: 0.0,
                    max: 1.0,
                    onChanged: (value) async {
                      setState(() => _brightness = value);
                      setDialogState(() => _brightness = value);
                      try {
                        await ScreenBrightness()
                            .setApplicationScreenBrightness(value);
                      } catch (error) {
                        if (!ctx.mounted) return;
                        ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
                          SnackBar(
                            content: Text(
                                'NÃ£o foi possÃ­vel ajustar o brilho: $error'),
                          ),
                        );
                      }
                    },
                  ),
                ),
                Text(
                  '${(_brightness * 100).toInt()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String titulo = widget.channelName;
    final playlist = _playlistMapsForGroups(_groupedPlaylist());
    if (widget.isLive &&
        playlist.isNotEmpty &&
        _currentIndex >= 0 &&
        _currentIndex < playlist.length) {
      titulo = playlist[_currentIndex]['name'] ?? widget.channelName;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          onSecondaryTap: () {
            if (widget.isLive) {
              unawaited(_showPlaylistBottomSheet());
            }
          },
          onTap: () {
            if (TvDetector.isTv) {
              if (!_controlsVisible) {
                setState(() => _controlsVisible = true);
              }
            } else {
              setState(() => _controlsVisible = !_controlsVisible);
            }
            _resetAutohideTimer();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _initBrightness();
              unawaited(_loadLiveEpg());
              unawaited(_loadFallbackPlaylistIfNeeded());
            });
          },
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
                  onBack: () => Navigator.of(context).pop(),
                ),
                if (_showEpgToast && _epgToastProgram != null)
                  Positioned(
                    top: MediaQuery.of(context).padding.top +
                        70, // statusbar + margem da top bar
                    left: 20,
                    right: 20,
                    child: AnimatedOpacity(
                      opacity: _showEpgToast ? 1 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.deepOrange.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.live_tv,
                              color: Colors.deepOrange,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _epgToastProgram!.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${_epgToastProgram!.startFormatted} â€“ ${_epgToastProgram!.stop.hour.toString().padLeft(2, '0')}:${_epgToastProgram!.stop.minute.toString().padLeft(2, '0')}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                PlayerControls(
                  isLive: widget.isLive,
                  livePrograms: widget.isLive ? _liveEpgPrograms : const [],
                  onResolutionTap: widget.isLive ? _showResolutionSheet : null,
                  isPlaying: player.state.playing,
                  currentPosition: _currentPosition,
                  duration: _duration,
                  onPlayPause: () => player.playOrPause(),
                  onPrevious: _canalAnterior,
                  onNext: _proximoCanal,
                  onVolumeTap: _showVolumeSlider,
                  onBrightnessTap:
                      TvDetector.isTv ? _showBrightnessSlider : null,
                  onSeek: (val) {
                    setState(() => _currentPosition = val);
                    player.seek(Duration(milliseconds: val.toInt()));
                  },
                ),
              ],
              if (_showSeekFeedback)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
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
      ),
    );
  }
}
