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

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      color: const Color(0xFF16110D),
      child: loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFF6D1A)))
          : ListView.builder(
              itemCount: categories.length,
              itemBuilder: (ctx, i) {
                final cat = categories[i];
                final isSel = selectedCategoryId == cat['category_id'];
                void onCategoryTap() => onSelect(cat['category_id'].toString());
                return TvFocusable(
                  onTap: onCategoryTap,
                  child: ListTile(
                    title: Text(
                      cat['category_name'] ?? '',
                      style: TextStyle(
                        color: isSel
                            ? const Color(0xFFFF8A00)
                            : const Color(0xFFB9A995),
                        fontSize: 13,
                      ),
                    ),
                    selected: isSel,
                    selectedTileColor:
                        const Color(0xFFFF8A00).withValues(alpha: 0.12),
                    onTap: onCategoryTap,
                  ),
                );
              },
            ),
    );
  }
}
