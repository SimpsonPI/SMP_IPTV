import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../../features/home/models/home_item.dart';

class HeroBanner extends StatefulWidget {
  final List<HomeItem> items;
  final void Function(HomeItem) onPlay;
  final void Function(HomeItem) onDetails;

  const HeroBanner({
    super.key,
    required this.items,
    required this.onPlay,
    required this.onDetails,
  });

  @override
  State<HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<HeroBanner> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || widget.items.isEmpty) return;
      final next = (_index + 1) % widget.items.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final isMobile = MediaQuery.sizeOf(context).width < 700;

    return SizedBox(
      height: isMobile ? 360 : 230,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.items.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              _startAutoPlay();
            },
            itemBuilder: (_, i) => _buildSlide(widget.items[i], isMobile),
          ),
          Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.items.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : Colors.white38,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide(HomeItem item, bool isMobile) {
    final poster = item.imageUrl ?? '';
    final rating = item.subtitle ?? '';

    if (isMobile) {
      // Mobile: capa em cima, info embaixo
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF16110D),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2A211C), width: 1),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
                child: poster.isNotEmpty
                    ? Image.network(
                        poster,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 160,
                          color: const Color(0xFF211A15),
                          child: const Icon(Icons.movie,
                              color: Colors.white54, size: 48),
                        ),
                      )
                    : Container(
                        height: 160,
                        color: const Color(0xFF211A15),
                        child: const Icon(Icons.movie,
                            color: Colors.white54, size: 48),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _buildInfo(item, rating),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Desktop: capa à esquerda, info à direita
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF16110D),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2A211C), width: 1),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(14),
              ),
              child: poster.isNotEmpty
                  ? Image.network(
                      poster,
                      width: 150,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 150,
                        color: const Color(0xFF211A15),
                        child: const Icon(Icons.movie,
                            color: Colors.white54, size: 48),
                      ),
                    )
                  : Container(
                      width: 150,
                      color: const Color(0xFF211A15),
                      child: const Icon(Icons.movie,
                          color: Colors.white54, size: 48),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: _buildInfo(item, rating),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfo(HomeItem item, String rating) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Text(
            'DESTAQUE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFFF5F1EA),
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.2,
          ),
        ),
        if (rating.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.star, color: Color(0xFFFF8A00), size: 14),
              const SizedBox(width: 4),
              Text(
                rating,
                style: const TextStyle(
                  color: Color(0xFFB9A995),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: () => widget.onPlay(item),
              icon: const Icon(Icons.play_arrow, size: 16),
              label: const Text('Assistir'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => widget.onDetails(item),
              icon: const Icon(Icons.info_outline, size: 16),
              label: const Text('Detalhes'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFF5F1EA),
                side: const BorderSide(color: Color(0xFFB9A995)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                textStyle: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
