import 'package:flutter/material.dart';

/// Gaveta deslizante (swipe-up) que lista os canais da categoria atual.
/// A decisão de "o que fazer quando o usuário escolhe um canal" é do pai,
/// via callback [onChannelSelected].
class PlayerPlaylistSheet extends StatelessWidget {
  final List<dynamic> playlist;
  final int currentIndex;
  final void Function(int index, Map<String, dynamic> channel) onChannelSelected;

  const PlayerPlaylistSheet({
    super.key,
    required this.playlist,
    required this.currentIndex,
    required this.onChannelSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.95),
            Colors.deepOrange.withOpacity(0.85),
            Colors.black.withOpacity(0.95),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, controller) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Canais da Categoria',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: controller,
                itemCount: playlist.length,
                itemBuilder: (context, index) {
                  final ch = playlist[index] as Map<String, dynamic>;
                  final isCurrent = index == currentIndex;

                  return ListTile(
                    leading: Image.network(
                      ch['stream_icon'] ?? '',
                      width: 40,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.tv, color: Colors.grey),
                    ),
                    title: Text(
                      ch['name'] ?? '',
                      style: TextStyle(
                        color: isCurrent ? Colors.deepOrange : Colors.white,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      onChannelSelected(index, ch);
                    },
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