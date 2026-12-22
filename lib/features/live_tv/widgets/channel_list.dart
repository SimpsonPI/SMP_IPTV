import 'package:flutter/material.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';
import 'package:iptv_player/features/live_tv/widgets/channel_card.dart';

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
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF211A15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2A211C), width: 1),
              ),
              child: TextField(
                controller: searchController,
                onChanged: onFilterChanged,
                style: const TextStyle(color: Color(0xFFF5F1EA), fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Pesquisar canal...',
                  hintStyle: TextStyle(color: Color(0xFF7C6E61)),
                  prefixIcon: Icon(Icons.search, color: Color(0xFFFF8A00)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFFF6D1A)),
                  )
                : channels.isEmpty
                    ? const Center(
                        child: Text(
                          'Nenhum canal encontrado',
                          style: TextStyle(color: Color(0xFFB9A995)),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.9,
                        ),
                        itemCount: channels.length,
                        itemBuilder: (ctx, i) {
                          final group = channels[i];
                          final streamId = group.selectedStreamId;
                          final isAdult =
                              AdultFilter.isAdult(group.displayName);
                          final isFavorite = favoriteIds.contains(streamId);
                          return ChannelCard(
                            group: group,
                            isFavorite: isFavorite,
                            showLiveBadge: !isAdult,
                            onTap: () => onChannelTap(group, i),
                            onToggleFavorite: () => onToggleFavorite(streamId),
                            onShowVersions: group.versions.length > 1
                                ? () => _showVersions(context, group)
                                : null,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
