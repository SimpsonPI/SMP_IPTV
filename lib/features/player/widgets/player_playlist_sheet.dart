import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

/// Gaveta deslizante (swipe-up) que lista os canais da categoria atual.
/// A decisão de "o que fazer quando o usuário escolhe um canal" é do pai,
/// via callback [onChannelSelected].
class PlayerPlaylistSheet extends StatefulWidget {
  final List<dynamic> playlist;
  final int currentIndex;
  final void Function(int index, Map<String, dynamic> channel)
      onChannelSelected;
  final Map<String, EpgProgramItem?> epgByStreamId;

  const PlayerPlaylistSheet({
    super.key,
    required this.playlist,
    required this.currentIndex,
    required this.onChannelSelected,
    this.epgByStreamId = const {},
  });

  @override
  State<PlayerPlaylistSheet> createState() => _PlayerPlaylistSheetState();
}

class _PlayerPlaylistSheetState extends State<PlayerPlaylistSheet> {
  ScrollController? _scrollController;
  static const double _itemExtentEstimate = 72;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.currentIndex <= 0) return;
      final controller = _scrollController;
      if (controller == null || !controller.hasClients) return;

      final offset = (widget.currentIndex * _itemExtentEstimate) - 40;
      final maxScroll = controller.position.maxScrollExtent;
      controller.jumpTo(offset.clamp(0.0, maxScroll).toDouble());
    });
  }

  String _endHHmm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    // DraggableScrollableSheet owns and disposes the scroll controller.
    _scrollController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF16110D),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: Color(0xFF2A211C)),
        ),
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, controller) {
          _scrollController = controller;
          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Canais da Categoria',
                  style: TextStyle(
                    color: Color(0xFFF5F1EA),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: widget.playlist.length,
                  itemBuilder: (context, index) {
                    final ch = widget.playlist[index] as Map<String, dynamic>;
                    final streamId = ch['stream_id']?.toString() ?? '';
                    final program = widget.epgByStreamId[streamId];
                    final isCurrent = index == widget.currentIndex;

                    return TvFocusable(
                      onTap: () {
                        Navigator.pop(context);
                        widget.onChannelSelected(index, ch);
                      },
                      child: ListTile(
                        leading: Image.network(
                          ch['stream_icon'] ?? '',
                          width: 40,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.tv, color: Color(0xFF7C6E61)),
                        ),
                        title: Text(
                          ch['name'] ?? '',
                          style: TextStyle(
                            color: isCurrent
                                ? const Color(0xFFFF8A00)
                                : const Color(0xFFF5F1EA),
                          ),
                        ),
                        isThreeLine: program != null,
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (program != null) ...[
                              Row(
                                children: [
                                  const Icon(
                                    Icons.live_tv,
                                    size: 12,
                                    color: Colors.deepOrange,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      program.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${program.startFormatted} – ${_endHHmm(program.stop)}',
                                style: TextStyle(
                                  color:
                                      Colors.deepOrange.withValues(alpha: 0.85),
                                  fontSize: 10,
                                ),
                              ),
                            ] else
                              const Text(
                                'Sem programação',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onChannelSelected(index, ch);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
