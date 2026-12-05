import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class PlayerScreen extends StatefulWidget {
  final String channelName, server, username, password, streamId;
  final String? directUrl;
  final String mediaType;
  final String extension;
  const PlayerScreen(
      {super.key,
      required this.channelName,
      required this.server,
      required this.username,
      required this.password,
      required this.streamId,
      this.directUrl,
      this.mediaType = 'live',
      this.extension = 'ts'});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player player;
  late final VideoController controller;
  String? failure;
  String get _url {
    if (widget.directUrl?.trim().isNotEmpty == true)
      return widget.directUrl!.trim();
    final base = widget.server.replaceFirst(RegExp(r'/+$'), '');
    final kind = widget.mediaType.toLowerCase();
    final path = kind == 'movie' || kind == 'filme'
        ? 'movie'
        : kind == 'series' || kind == 'serie'
            ? 'series'
            : 'live';
    final ext = path == 'live'
        ? (widget.extension.isEmpty ? 'ts' : widget.extension)
        : (widget.extension.isEmpty
            ? (path == 'movie' ? 'mp4' : 'mkv')
            : widget.extension);
    return '$base/$path/${Uri.encodeComponent(widget.username)}/${Uri.encodeComponent(widget.password)}/${Uri.encodeComponent(widget.streamId)}.$ext';
  }

  @override
  void initState() {
    super.initState();
    player = Player();
    controller = VideoController(player);
    _open();
  }

  Future<void> _open() async {
    try {
      await player.open(Media(_url));
    } catch (_) {
      if (mounted)
        setState(() => failure = 'Não foi possível iniciar a reprodução.');
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
          title: Text(widget.channelName),
          backgroundColor: const Color(0xFF1E1E1E)),
      body: failure == null
          ? Center(child: Video(controller: controller))
          : Center(
              child:
                  Text(failure!, style: const TextStyle(color: Colors.white))));
}
