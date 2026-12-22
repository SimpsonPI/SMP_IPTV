import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/focusable_card.dart';
import 'package:iptv_player/core/widgets/section_header.dart';

class MoviesCarousel extends StatelessWidget {
  /// Cada item: { 'channelName', 'programTitle', 'programImage', 'progress', 'streamId', 'channelLogo' }
  final List<Map<String, dynamic>> programs;
  final ValueChanged<Map<String, dynamic>> onTap;

  const MoviesCarousel({
    super.key,
    required this.programs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (programs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Filmes em exibição agora'),
        SizedBox(
          height: 210,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: programs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, index) {
              final item = programs[index];
              final channelName = item['channelName']?.toString() ?? '';
              final programTitle = item['programTitle']?.toString() ?? '';
              final programImage = item['programImage']?.toString() ?? '';
              final channelLogo = item['channelLogo']?.toString() ?? '';
              final progress = (item['progress'] as num?)?.toDouble() ?? 0.0;

              return FocusableCard(
                width: 140,
                height: 210,
                title: programTitle,
                subtitle: channelName,
                onTap: () => onTap(item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _buildImage(programImage, channelLogo),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            programTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFF5F1EA),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            channelName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFB9A995),
                              fontSize: 9,
                            ),
                          ),
                          const SizedBox(height: 3),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0).toDouble(),
                              minHeight: 2,
                              backgroundColor: const Color(0xFF2A211C),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFF6D1A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildImage(String programImage, String channelLogo) {
    // 1) imagem do EPG (cartaz do filme)
    if (programImage.isNotEmpty) {
      return Image.network(
        programImage,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(channelLogo),
      );
    }
    // 2) fallback: logo do canal
    return _fallback(channelLogo);
  }

  Widget _fallback(String channelLogo) {
    if (channelLogo.isNotEmpty) {
      return Container(
        decoration: const BoxDecoration(
          color: Color(0xFF16110D),
        ),
        child: Image.network(
          channelLogo,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _gradientPlaceholder(),
        ),
      );
    }
    return _gradientPlaceholder();
  }

  Widget _gradientPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF211A15), Color(0xFF16110D)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.movie_outlined, color: Color(0xFF7C6E61), size: 42),
      ),
    );
  }
}
