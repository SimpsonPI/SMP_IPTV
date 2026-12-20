import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

class CategorySidebar extends StatelessWidget {
  final List<dynamic> categories;
  final String selectedCategoryId;
  final bool loading;
  final ValueChanged<String> onSelect;

  const CategorySidebar({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.loading,
    required this.onSelect,
  });

  static const _palette = [
    Color(0xFFFF6D1A),
    Color(0xFFE91E63),
    Color(0xFF9C27B0),
    Color(0xFF3F51B5),
    Color(0xFF00BCD4),
    Color(0xFF4CAF50),
    Color(0xFFFFC107),
    Color(0xFFF44336),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      decoration: const BoxDecoration(
        color: Color(0xFF16110D),
        border: Border(right: BorderSide(color: Color(0xFF2A211C), width: 1)),
      ),
      child: loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFF6D1A)),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              itemCount: categories.length,
              itemBuilder: (ctx, i) {
                final cat = categories[i];
                final id = cat['category_id'].toString();
                final isSel = selectedCategoryId == id;
                final color = _palette[i % _palette.length];
                void onTap() => onSelect(id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: TvFocusable(
                    onTap: onTap,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSel
                            ? color.withValues(alpha: 0.18)
                            : const Color(0xFF211A15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSel ? color : const Color(0xFF2A211C),
                          width: isSel ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 20,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              cat['category_name'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isSel
                                    ? const Color(0xFFF5F1EA)
                                    : const Color(0xFFB9A995),
                                fontSize: 13,
                                fontWeight:
                                    isSel ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
