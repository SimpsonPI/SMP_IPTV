import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';

class ChannelCard extends StatelessWidget {
  final ChannelGroup group;
  final bool isFavorite;
  final bool showLiveBadge;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onShowVersions;

  const ChannelCard({
    super.key,
    required this.group,
    required this.isFavorite,
    this.showLiveBadge = true,
    required this.onTap,
    required this.onToggleFavorite,
    this.onShowVersions,
  });

  static const _orange = Color(0xFFFF6D1A);
  static const _orangeSoft = Color(0xFFFF8A00);
  static const _surface = Color(0xFF211A15);
  static const _textPrimary = Color(0xFFF5F1EA);
  static const _textSecondary = Color(0xFFB9A995);
  static const _textMuted = Color(0xFF7C6E61);
  static const _border = Color(0xFF2A211C);

  @override
  Widget build(BuildContext context) {
    final selected = group.selectedVersion;
    final selectedRaw = Map<String, dynamic>.from(selected['raw'] as Map);
    final epgTitle = selectedRaw['epg_title']?.toString() ?? '';
    final epgStart = selectedRaw['epg_start']?.toString() ?? '';
    final epgEnd = selectedRaw['epg_end']?.toString() ?? '';
    final epgProgress =
        (selectedRaw['epg_progress'] as num?)?.toDouble() ?? 0.0;
    final hasEpg = epgTitle.trim().isNotEmpty;
    final versionName = selected['name']?.toString() ?? '';
    final hasVersions = group.versions.length > 1;

    return TvFocusable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border, width: 1),
        ),
        child: Row(
          children: [
            // Logo à esquerda
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(12),
              ),
              child: Container(
                width: 96,
                height: double.infinity,
                color: const Color(0xFF16110D),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: group.icon == null || group.icon!.isEmpty
                          ? const Icon(Icons.tv, color: _textMuted, size: 32)
                          : Image.network(
                              group.icon!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.tv,
                                color: _textMuted,
                                size: 32,
                              ),
                            ),
                    ),
                    if (showLiveBadge)
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53935),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Text(
                            'AO VIVO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 6,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Info à direita
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            group.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (hasVersions)
                          TvFocusable(
                            onTap: onShowVersions ?? () {},
                            child: Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.hd_outlined,
                                color: _textSecondary,
                                size: 13,
                              ),
                            ),
                          ),
                        TvFocusable(
                          onTap: onToggleFavorite,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Icon(
                              isFavorite ? Icons.star : Icons.star_border,
                              color: isFavorite ? _orangeSoft : _textSecondary,
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (versionName.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          versionName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              const TextStyle(color: _textMuted, fontSize: 8),
                        ),
                      ),
                    if (hasEpg) ...[
                      const SizedBox(height: 3),
                      Text(
                        epgTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(height: 2),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: epgProgress.clamp(0.0, 1.0).toDouble(),
                          color: _orange,
                          backgroundColor: const Color(0xFF2A211C),
                          minHeight: 2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$epgStart - $epgEnd',
                        style: const TextStyle(color: _textMuted, fontSize: 8),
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
