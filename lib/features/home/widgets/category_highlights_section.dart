import 'package:flutter/material.dart';
import '../category_highlights_service.dart';
class CategoryHighlightsSection extends StatefulWidget {
  final Map<HomeHighlightCategory, List<dynamic>> groupedChannels;
  final void Function(dynamic channel) onOpenChannel;
  final String? Function(String channelId)? currentEpgTitleBuilder;

  const CategoryHighlightsSection({
    super.key,
    required this.groupedChannels,
    required this.onOpenChannel,
    this.currentEpgTitleBuilder,
  });

  @override
  State<CategoryHighlightsSection> createState() => _CategoryHighlightsSectionState();
}

class _CategoryHighlightsSectionState extends State<CategoryHighlightsSection> {
  HomeHighlightCategory _selected = HomeHighlightCategory.noticias;

  @override
  Widget build(BuildContext context) {
    final activeChannels = widget.groupedChannels[_selected] ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'DESTAQUES POR CATEGORIA',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: HomeHighlightCategory.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = HomeHighlightCategory.values[index];
              final isSelected = cat == _selected;
              return ChoiceChip(
                label: Text(cat.label),
                selected: isSelected,
                selectedColor: const Color(0xFFFF6D1A),
                backgroundColor: const Color(0xFF1E1E22),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.black : Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _selected = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        if (activeChannels.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Nenhum canal encontrado nesta categoria na lista atual.',
              style: TextStyle(color: Colors.white54),
            ),
          )
        else
          SizedBox(
            height: 132,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: activeChannels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final channel = activeChannels[index];
                final epgText = widget.currentEpgTitleBuilder?.call(channel.id.toString());

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => widget.onOpenChannel(channel),
                  child: Container(
                    width: 184,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF18181C),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                channel.name ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.play_circle_fill,
                              color: Color(0xFFFF6D1A),
                              size: 20,
                            ),
                          ],
                        ),
                        Text(
                          (epgText != null && epgText.isNotEmpty) ? epgText : _selected.badge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}