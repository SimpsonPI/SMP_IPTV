import 'package:flutter/material.dart';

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
      color: const Color(0xFF552700),
      child: loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.deepOrange))
          : ListView.builder(
              itemCount: categories.length,
              itemBuilder: (ctx, i) {
                final cat = categories[i];
                final isSel = selectedCategoryId == cat['category_id'];
                return ListTile(
                  title: Text(
                    cat['category_name'] ?? '',
                    style: TextStyle(
                      color: isSel ? Colors.deepOrange : Colors.grey[400],
                      fontSize: 13,
                    ),
                  ),
                  selected: isSel,
                  selectedTileColor: Colors.deepOrange.withValues(alpha: 0.15),
                  onTap: () => onSelect(cat['category_id'].toString()),
                );
              },
            ),
    );
  }
}

