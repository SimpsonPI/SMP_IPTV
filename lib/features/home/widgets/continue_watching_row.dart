import 'package:flutter/material.dart';
import '../../../core/widgets/focusable_card.dart';
import '../../../core/widgets/section_header.dart';
import '../models/home_item.dart';

class ContinueWatchingRow extends StatelessWidget {
  final List<HomeItem> items;
  final void Function(HomeItem) onTap;

  const ContinueWatchingRow({
    super.key,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Continuar assistindo'),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final item = items[i];
              return FocusableCard(
                width: 150,
                height: 200,
                title: item.title,
                subtitle: item.subtitle,
                onTap: () => onTap(item),
                child: item.imageUrl != null
                    ? Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.movie,
                            color: Colors.white54, size: 48),
                      )
                    : const Icon(Icons.movie, color: Colors.white54, size: 48),
              );
            },
          ),
        ),
      ],
    );
  }
}
