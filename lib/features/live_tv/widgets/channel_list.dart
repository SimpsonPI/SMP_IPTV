import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

class ChannelList extends StatelessWidget {
  final List<Map<String, dynamic>> channels;
  final List<String> favoriteIds;
  final bool loading;
  final TextEditingController searchController;
  final ValueChanged<String> onFilterChanged;
  final void Function(Map<String, dynamic> channel, int index) onChannelTap;
  final void Function(String streamId) onToggleFavorite;

  const ChannelList({
    super.key,
    required this.channels,
    required this.favoriteIds,
    required this.loading,
    required this.searchController,
    required this.onFilterChanged,
    required this.onChannelTap,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: searchController,
            onChanged: onFilterChanged,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Pesquisar canal...',
              hintStyle: const TextStyle(color: Color(0xFF7C6E61)),
              prefixIcon: const Icon(Icons.search, color: Color(0xFFB9A995)),
              filled: true,
              fillColor: const Color(0xFF211A15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        Expanded(
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFFFF6D1A)))
              : ListView.builder(
                  itemCount: channels.length,
                  itemBuilder: (ctx, i) {
                    final ch = channels[i];
                    final streamId = ch['stream_id'].toString();
                    final isFav = favoriteIds.contains(streamId);
                    final epgTitle = ch['epg_title']?.toString() ?? '';
                    final epgStart = ch['epg_start']?.toString() ?? '';
                    final epgEnd = ch['epg_end']?.toString() ?? '';
                    final epgProgress =
                        (ch['epg_progress'] as num?)?.toDouble() ?? 0.0;
                    final hasEpg = epgTitle.trim().isNotEmpty;
                    void selectChannel() => onChannelTap(ch, i);
                    void toggleFavorite() => onToggleFavorite(streamId);
                    return TvFocusable(
                      onTap: selectChannel,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        leading: SizedBox(
                          width: 45,
                          height: 45,
                          child: Image.network(
                            ch['stream_icon'] ?? '',
                            cacheWidth: MediaQuery.sizeOf(context).width < 700
                                ? 80
                                : 120,
                            fit: BoxFit.contain,
                            loadingBuilder: (ctx, child, progress) =>
                                progress == null
                                    ? child
                                    : const Icon(Icons.tv, color: Colors.grey),
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.tv, color: Color(0xFF7C6E61)),
                          ),
                        ),
                        title: Text(
                          ch['name'] ?? '',
                          style: const TextStyle(
                              color: Color(0xFFF5F1EA), fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: hasEpg
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    epgTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Color(0xFFB9A995), fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value:
                                        epgProgress.clamp(0.0, 1.0).toDouble(),
                                    color: const Color(0xFFFF6D1A),
                                    backgroundColor: const Color(0xFF2A211C),
                                    minHeight: 3,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$epgStart - $epgEnd',
                                    style: const TextStyle(
                                        color: Color(0xFF7C6E61), fontSize: 11),
                                  ),
                                ],
                              )
                            : null,
                        trailing: TvFocusable(
                          onTap: toggleFavorite,
                          child: IconButton(
                            icon: Icon(
                              isFav ? Icons.star : Icons.star_border,
                              color: isFav
                                  ? const Color(0xFFFF8A00)
                                  : const Color(0xFF7C6E61),
                              size: 22,
                            ),
                            onPressed: toggleFavorite,
                          ),
                        ),
                        onTap: selectChannel,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
