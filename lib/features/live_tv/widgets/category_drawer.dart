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
    return Drawer(
      backgroundColor: const Color(0xFF16110D),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: const Row(
                children: [
                  Icon(Icons.live_tv, color: Color(0xFFFF6D1A), size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Categorias',
                    style: TextStyle(
                      color: Color(0xFFF5F1EA),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Color(0xFF2A211C), height: 1),
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFFF6D1A),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      itemCount: categories.length,
                      itemBuilder: (ctx, i) {
                        final cat = categories[i];
                        final id = cat['category_id'].toString();
                        final isSel = selectedCategoryId == id;
                        final color = _palette[i % _palette.length];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Material(
                            color: isSel
                                ? color.withValues(alpha: 0.18)
                                : const Color(0xFF211A15),
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                Navigator.pop(ctx);
                                onSelect(id);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        isSel ? color : const Color(0xFF2A211C),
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
                                          fontWeight: isSel
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
