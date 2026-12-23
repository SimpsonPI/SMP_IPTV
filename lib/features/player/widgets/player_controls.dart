import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

import 'player_live_epg_bar.dart';

class PlayerControls extends StatelessWidget {
  final bool isLive;
  final List<EpgProgramItem> livePrograms;
  final bool isPlaying;
  final double currentPosition;
  final Duration duration;

  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onVolumeTap;
  final VoidCallback? onBrightnessTap;
  final ValueChanged<double> onSeek;
  final VoidCallback? onSwitchTabTap;
  final VoidCallback? onChannelsTap;
  final VoidCallback? onResolutionTap;

  const PlayerControls({
    super.key,
    required this.isLive,
    this.livePrograms = const [],
    required this.isPlaying,
    required this.currentPosition,
    required this.duration,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onVolumeTap,
    this.onBrightnessTap,
    required this.onSeek,
    this.onSwitchTabTap,
    this.onChannelsTap,
    this.onResolutionTap,
  });

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }

  void _showMoreSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16110D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLive && onResolutionTap != null)
              ListTile(
                leading:
                    const Icon(Icons.hd_outlined, color: Color(0xFFFF6D1A)),
                title: const Text('ResoluÃ§Ã£o (FHD/HD)',
                    style: TextStyle(color: Color(0xFFF5F1EA))),
                onTap: () {
                  Navigator.pop(context);
                  onResolutionTap!();
                },
              ),
            if (isLive && onSwitchTabTap != null)
              ListTile(
                leading: const Icon(Icons.dashboard, color: Color(0xFFFF6D1A)),
                title: const Text('Ao Vivo / Filmes / SÃ©ries',
                    style: TextStyle(color: Color(0xFFF5F1EA))),
                onTap: () {
                  Navigator.pop(context);
                  onSwitchTabTap!();
                },
              ),
            if (isLive && onChannelsTap != null)
              ListTile(
                leading: const Icon(Icons.list, color: Color(0xFFFF6D1A)),
                title: const Text('Canais',
                    style: TextStyle(color: Color(0xFFF5F1EA))),
                onTap: () {
                  Navigator.pop(context);
                  onChannelsTap!();
                },
              ),
            if (onBrightnessTap != null)
              ListTile(
                leading:
                    const Icon(Icons.brightness_6, color: Color(0xFFFF6D1A)),
                title: const Text('Brilho',
                    style: TextStyle(color: Color(0xFFF5F1EA))),
                onTap: () {
                  Navigator.pop(context);
                  onBrightnessTap!();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final maxMs =
        duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Colors.black87, Colors.transparent],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isLive)
                Row(
                  children: [
                    Text(
                      _formatDuration(
                          Duration(milliseconds: currentPosition.toInt())),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: const Color(0xFFFF6D1A),
                          thumbColor: const Color(0xFFFF8A00),
                        ),
                        child: Slider(
                          value: currentPosition.clamp(0.0, maxMs),
                          min: 0.0,
                          max: maxMs,
                          onChanged: onSeek,
                        ),
                      ),
                    ),
                    Text(
                      _formatDuration(duration),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              if (isLive && livePrograms.isNotEmpty) ...[
                PlayerLiveEpgBar(
                  programs: livePrograms,
                  accentColor: Colors.deepOrange,
                ),
                const SizedBox(height: 8),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (isLive) ...[
                    TvFocusable(
                      onTap: onPrevious,
                      child: IconButton(
                        icon: const Icon(Icons.skip_previous,
                            color: Colors.white, size: 36),
                        onPressed: onPrevious,
                      ),
                    ),
                    TvFocusable(
                      onTap: onPlayPause,
                      autofocus: true,
                      child: IconButton(
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_filled,
                          color: const Color(0xFFFF6D1A),
                          size: 60,
                        ),
                        onPressed: onPlayPause,
                      ),
                    ),
                    TvFocusable(
                      onTap: onNext,
                      child: IconButton(
                        icon: const Icon(Icons.skip_next,
                            color: Colors.white, size: 36),
                        onPressed: onNext,
                      ),
                    ),
                  ] else ...[
                    TvFocusable(
                      onTap: () =>
                          onSeek((currentPosition - 10000).clamp(0.0, maxMs)),
                      child: IconButton(
                        icon: const Icon(Icons.replay_10, color: Colors.white),
                        onPressed: () =>
                            onSeek((currentPosition - 10000).clamp(0.0, maxMs)),
                      ),
                    ),
                    TvFocusable(
                      onTap: onPlayPause,
                      autofocus: true,
                      child: IconButton(
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_filled,
                          color: const Color(0xFFFF6D1A),
                          size: 60,
                        ),
                        onPressed: onPlayPause,
                      ),
                    ),
                    TvFocusable(
                      onTap: () =>
                          onSeek((currentPosition + 10000).clamp(0.0, maxMs)),
                      child: IconButton(
                        icon: const Icon(Icons.forward_10, color: Colors.white),
                        onPressed: () =>
                            onSeek((currentPosition + 10000).clamp(0.0, maxMs)),
                      ),
                    ),
                  ],
                  TvFocusable(
                    onTap: onVolumeTap,
                    child: IconButton(
                      icon: const Icon(Icons.volume_up, color: Colors.white),
                      onPressed: onVolumeTap,
                    ),
                  ),
                  if (!isMobile) ...[
                    if (onBrightnessTap != null)
                      TvFocusable(
                        onTap: onBrightnessTap!,
                        child: IconButton(
                          icon: const Icon(Icons.brightness_6,
                              color: Colors.white),
                          onPressed: onBrightnessTap,
                        ),
                      ),
                    if (isLive && onResolutionTap != null)
                      TvFocusable(
                        onTap: onResolutionTap!,
                        child: IconButton(
                          icon: const Icon(Icons.hd_outlined,
                              color: Colors.white),
                          tooltip: 'ResoluÃ§Ã£o',
                          onPressed: onResolutionTap,
                        ),
                      ),
                    if (isLive && onSwitchTabTap != null)
                      TvFocusable(
                        onTap: onSwitchTabTap!,
                        child: IconButton(
                          icon:
                              const Icon(Icons.dashboard, color: Colors.white),
                          tooltip: 'Ao Vivo / Filmes / SÃ©ries',
                          onPressed: onSwitchTabTap,
                        ),
                      ),
                    if (isLive && onChannelsTap != null)
                      TvFocusable(
                        onTap: onChannelsTap!,
                        child: IconButton(
                          icon: const Icon(Icons.list, color: Colors.white),
                          tooltip: 'Canais',
                          onPressed: onChannelsTap,
                        ),
                      ),
                  ] else
                    TvFocusable(
                      onTap: () => _showMoreSheet(context),
                      child: IconButton(
                        icon: const Icon(Icons.more_vert, color: Colors.white),
                        tooltip: 'Mais',
                        onPressed: () => _showMoreSheet(context),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

