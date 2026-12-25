import 'package:flutter/material.dart';
import '../../../core/widgets/auto_scroll_row.dart';
import 'package:iptv_player/core/utils/channel_filter.dart';
import 'package:iptv_player/core/widgets/focusable_card.dart';
import 'package:iptv_player/core/widgets/section_header.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';

class OpenChannelsRow extends StatelessWidget {
  final String title;
  final List<ChannelGroup> channels;
  final void Function(ChannelGroup group, int index) onTap;

  const OpenChannelsRow({
    this.title = 'Canais abertos',
    super.key,
    required this.channels,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Filtra: não bloqueado (adulto/rádio) + tem EPG + deduplicado
    final filtered = channels.where((g) {
      final name = g.displayName;
      if (ChannelFilter.isBlocked(name)) return false;
      final selected = g.selectedVersion;
      final raw = Map<String, dynamic>.from(selected['raw'] as Map);
      final epgTitle = raw['epg_title']?.toString() ?? '';
      return epgTitle.trim().isNotEmpty;
    }).toList();

    final seen = <String>{};
    final unique = <ChannelGroup>[];
    for (final g in filtered) {
      final key = ChannelFilter.dedupKey(g.displayName);
      if (key.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      unique.add(g);
    }

    final visibleChannels = unique.take(12).toList();
    if (visibleChannels.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        AutoScrollRow(
          height: 150,
          itemCount: visibleChannels.length,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemBuilder: (_, i) {
            final channel = visibleChannels[i];
            return FocusableCard(
              width: 130,
              height: 118,
              title: channel.displayName,
              subtitle: 'Ao vivo',
              onTap: () => onTap(channel, channels.indexOf(channel)),
              child: channel.icon != null && channel.icon!.isNotEmpty
                  ? Image.network(
                      channel.icon!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.live_tv,
                        color: Colors.white54,
                        size: 38,
                      ),
                    )
                  : const Icon(
                      Icons.live_tv,
                      color: Colors.white54,
                      size: 38,
                    ),
            );
          },
        ),
      ],
    );
  }
}
