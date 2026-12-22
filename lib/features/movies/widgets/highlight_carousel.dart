import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

class HighlightCarousel extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final ValueChanged<Map<String, dynamic>> onTap;
  final String title;

  const HighlightCarousel({
    super.key,
    required this.items,
    required this.onTap,
    this.title = 'Em alta',
  });

  static const Color orange = Color(0xFFFF6D1A);
  static const Color elevated = Color(0xFF211A15);
  static const Color primaryText = Color(0xFFF5F1EA);
  static const Color secondaryText = Color(0xFFB9A995);
  static const Color disabledText = Color(0xFF7C6E61);
  static const Color border = Color(0xFF2A211C);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: orange,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 240,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final item = items[i];
              final name = item['name']?.toString() ?? '';
              final poster = item['stream_icon']?.toString() ??
                  item['cover']?.toString() ??
                  '';
              final year = item['year']?.toString() ?? '';
              final rating = item['rating']?.toString() ?? '';
              final trailer = item['trailer']?.toString() ?? '';

              return TvFocusable(
                onTap: () => onTap(item),
                child: Container(
                  width: 160,
                  decoration: BoxDecoration(
                    color: elevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                          child: poster.isNotEmpty
                              ? Image.network(
                                  poster,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.movie,
                                      color: disabledText),
                                )
                              : const Icon(Icons.movie, color: disabledText),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: primaryText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                        child: Row(
                          children: [
                            if (rating.isNotEmpty) ...[
                              const Icon(Icons.star,
                                  color: Color(0xFFFF8A00), size: 11),
                              const SizedBox(width: 2),
                              Text(rating,
                                  style: const TextStyle(
                                      color: Color(0xFFFF8A00), fontSize: 9)),
                              const SizedBox(width: 6),
                            ],
                            if (year.isNotEmpty)
                              Text(year,
                                  style: const TextStyle(
                                      color: secondaryText, fontSize: 9)),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                        child: Row(
                          children: [
                            if (trailer.isNotEmpty)
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {},
                                  icon: const Icon(Icons.play_circle_outline,
                                      size: 13),
                                  label: const Text('Trailer',
                                      style: TextStyle(fontSize: 9)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: orange,
                                    side: const BorderSide(color: orange),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 2),
                                    minimumSize: const Size(0, 26),
                                  ),
                                ),
                              ),
                            if (trailer.isNotEmpty) const SizedBox(width: 4),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => onTap(item),
                                icon: const Icon(Icons.play_arrow, size: 13),
                                label: const Text('Assistir',
                                    style: TextStyle(fontSize: 9)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: orange,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 2),
                                  minimumSize: const Size(0, 26),
                                ),
                              ),
                            ),
                          ],
                        ),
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
