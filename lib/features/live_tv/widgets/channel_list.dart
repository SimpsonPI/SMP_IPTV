import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';

class ChannelList extends StatelessWidget {
  final List<ChannelGroup> channels;
  final List<String> favoriteIds;
  final bool loading;
  final TextEditingController searchController;
  final ValueChanged<String> onFilterChanged;
  final void Function(ChannelGroup group, int index) onChannelTap;
  final void Function(String streamId) onToggleFavorite;
  final void Function(ChannelGroup group, String streamId)? onResolutionChanged;

  const ChannelList({
    super.key,
    required this.channels,
    required this.favoriteIds,
    required this.loading,
    required this.searchController,
    required this.onFilterChanged,
    required this.onChannelTap,
    required this.onToggleFavorite,
    this.onResolutionChanged,
  });

  void _showVersions(BuildContext context, ChannelGroup group) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16110D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final version in group.versions)
              ListTile(
                leading: Icon(
                  version['stream_id'] == group.selectedStreamId
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: version['stream_id'] == group.selectedStreamId
                      ? const Color(0xFFFF6D1A)
                      : const Color(0xFF7C6E61),
                ),
                title: Text(
                  version['name']?.toString() ?? '',
                  style: const TextStyle(color: Color(0xFFF5F1EA)),
                ),
                selected: version['stream_id'] == group.selectedStreamId,
                selectedTileColor:
                    const Color(0xFFFF8A00).withValues(alpha: 0.12),
                onTap: () {
                  final streamId = version['stream_id'].toString();
                  Navigator.pop(sheetContext);
                  onResolutionChanged?.call(group, streamId);
                },
              ),
          ],
        ),
      ),
    );
  }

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
                    final group = channels[i];
                    final selected = group.selectedVersion;
                    final streamId = group.selectedStreamId;
                    final selectedRaw = Map<String, dynamic>.from(
                      selected['raw'] as Map,
                    );
                    final isFavorite = favoriteIds.contains(streamId);
                    final epgTitle = selectedRaw['epg_title']?.toString() ?? '';
                    final epgStart = selectedRaw['epg_start']?.toString() ?? '';
                    final epgEnd = selectedRaw['epg_end']?.toString() ?? '';
                    final epgProgress =
                        (selectedRaw['epg_progress'] as num?)?.toDouble() ??
                            0.0;
                    final hasEpg = epgTitle.trim().isNotEmpty;
                    void selectChannel() => onChannelTap(group, i);
                    void toggleFavorite() => onToggleFavorite(streamId);

                    return TvFocusable(
                      onTap: selectChannel,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        leading: SizedBox(
                          width: 45,
                          height: 45,
                          child: group.icon == null || group.icon!.isEmpty
                              ? const Icon(
                                  Icons.tv,
                                  color: Color(0xFF7C6E61),
                                )
                              : Image.network(
                                  group.icon!,
                                  cacheWidth:
                                      MediaQuery.sizeOf(context).width < 700
                                          ? 80
                                          : 120,
                                  fit: BoxFit.contain,
                                  loadingBuilder: (ctx, child, progress) =>
                                      progress == null
                                          ? child
                                          : const Icon(
                                              Icons.tv,
                                              color: Colors.grey,
                                            ),
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.tv,
                                    color: Color(0xFF7C6E61),
                                  ),
                                ),
                        ),
                        title: Text(
                          group.displayName,
                          style: const TextStyle(
                            color: Color(0xFFF5F1EA),
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasEpg) ...[
                              Text(
                                epgTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFB9A995),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: epgProgress.clamp(0.0, 1.0).toDouble(),
                                color: const Color(0xFFFF6D1A),
                                backgroundColor: const Color(0xFF2A211C),
                                minHeight: 3,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$epgStart - $epgEnd',
                                style: const TextStyle(
                                  color: Color(0xFF7C6E61),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            Text(
                              selected['name']?.toString() ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF7C6E61),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TvFocusable(
                              onTap: () {
                                if (group.versions.length > 1) {
                                  _showVersions(context, group);
                                }
                              },
                              child: IconButton(
                                tooltip: 'Escolher resolução',
                                icon: const Icon(
                                  Icons.hd_outlined,
                                  color: Color(0xFFB9A995),
                                ),
                                onPressed: group.versions.length > 1
                                    ? () => _showVersions(context, group)
                                    : null,
                              ),
                            ),
                            TvFocusable(
                              onTap: toggleFavorite,
                              child: IconButton(
                                tooltip: isFavorite
                                    ? 'Remover dos favoritos'
                                    : 'Adicionar aos favoritos',
                                icon: Icon(
                                  isFavorite ? Icons.star : Icons.star_border,
                                  color: isFavorite
                                      ? const Color(0xFFFF8A00)
                                      : const Color(0xFF7C6E61),
                                  size: 22,
                                ),
                                onPressed: toggleFavorite,
                              ),
                            ),
                            TvFocusable(
                              onTap: selectChannel,
                              child: IconButton(
                                tooltip: 'Reproduzir',
                                icon: const Icon(
                                  Icons.play_arrow,
                                  color: Color(0xFFFF6D1A),
                                ),
                                onPressed: selectChannel,
                              ),
                            ),
                          ],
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
