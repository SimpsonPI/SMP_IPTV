import 'package:flutter/material.dart';

class CategoryDrawer extends StatelessWidget {
  final List<dynamic> categories;
  final String selectedCategoryId;
  final bool loading;
  final ValueChanged<String> onSelect;

  const CategoryDrawer({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.loading,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF16110D),
      child: SafeArea(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(
                    color: Color(0xFFFF6D1A)))
            : ListView.builder(
                itemCount: categories.length,
                itemBuilder: (ctx, i) {
                  final cat = categories[i];
                  final isSel = selectedCategoryId == cat['category_id'];
                  return ListTile(
                    title: Text(
                      cat['category_name'] ?? '',
                      style: TextStyle(
                        color: isSel
                            ? const Color(0xFFFF8A00)
                            : const Color(0xFFB9A995),
                      ),
                    ),
                    selected: isSel,
                    selectedTileColor:
                        const Color(0xFFFF8A00).withValues(alpha: 0.12),
                    onTap: () {
                      Navigator.pop(ctx);
                      onSelect(cat['category_id'].toString());
                    },
                  );
                },
              ),
      ),
    );
  }
}

