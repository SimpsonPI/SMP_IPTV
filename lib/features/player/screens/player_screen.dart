import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:iptv_player/services/xtream_service.dart';

class PlayerScreen extends StatefulWidget {
  final String channelName;
  final String streamId;
  final String server;
  final String username;
  final String password;

  const PlayerScreen({
    super.key,
    required this.channelName,
    required this.streamId,
    required this.server,
    required this.username,
    required this.password,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player player;
  late final VideoController controller;

  Map<String, dynamic>? epg;

  @override
  void initState() {
    super.initState();

    player = Player();

    controller = VideoController(player);

    final server = widget.server.replaceAll(RegExp(r'/$'), '');

    final streamUrl =
        '$server/live/${widget.username}/${widget.password}/${widget.streamId}.ts';

    print(streamUrl);

    player.open(Media(streamUrl));

    loadEpg();
  }

  Future<void> loadEpg() async {
    try {
      final result = await XtreamService.getShortEpg(
        server: widget.server,
        username: widget.username,
        password: widget.password,
        streamId: widget.streamId,
      );

      print(result);

      if (!mounted) return;

      setState(() {
        epg = result;
      });
    } catch (e) {
      print(e);
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.channelName)),
      body: Video(controller: controller),
    );
  }
}
