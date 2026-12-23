import 'package:flutter/material.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/services/xtream_service.dart';

class MovieDetailSheet extends StatelessWidget {
  final Map<String, dynamic> movie;
  final String server;
  final String username;
  final String password;

  const MovieDetailSheet({
    super.key,
    required this.movie,
    required this.server,
    required this.username,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    final name = movie['name']?.toString() ?? 'Sem título';
    final poster = movie['stream_icon']?.toString() ?? '';
    final rating = movie['rating']?.toString() ?? '';
    final year = movie['year']?.toString() ?? '';

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF16110D),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: FutureBuilder<Map<String, dynamic>>(
            future: XtreamService.getVodInfo(
              server: server,
              username: username,
              password: password,
              vodId: (movie['stream_id'] ?? '').toString(),
            ),
            builder: (context, snap) {
              final info = snap.data?['info'] as Map<String, dynamic>? ?? {};
              final plot = info['plot']?.toString() ?? '';
              final cast = info['cast']?.toString() ?? '';
              final genre = info['genre']?.toString() ?? '';
              final director = info['director']?.toString() ?? '';
              final releaseDate = info['releasedate']?.toString() ?? year;

              return ListView(
                controller: controller,
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: poster.isNotEmpty
                            ? Image.network(poster,
                                width: 100, height: 150, fit: BoxFit.cover)
                            : Container(
                                width: 100,
                                height: 150,
                                color: const Color(0xFF211A15),
                                child: const Icon(Icons.movie,
                                    color: Colors.white54),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                style: const TextStyle(
                                    color: Color(0xFFF5F1EA),
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            if (rating.isNotEmpty)
                              Row(children: [
                                const Icon(Icons.star,
                                    color: Color(0xFFFF8A00), size: 16),
                                const SizedBox(width: 4),
                                Text(rating,
                                    style: const TextStyle(
                                        color: Color(0xFFFF8A00),
                                        fontSize: 13)),
                              ]),
                            const SizedBox(height: 6),
                            if (releaseDate.isNotEmpty)
                              Text('Ano: $releaseDate',
                                  style: const TextStyle(
                                      color: Color(0xFFB9A995), fontSize: 12)),
                            if (genre.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text('Gênero: $genre',
                                  style: const TextStyle(
                                      color: Color(0xFFB9A995), fontSize: 12)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (plot.isNotEmpty) ...[
                    const Text('Sinopse',
                        style: TextStyle(
                            color: Color(0xFFF5F1EA),
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(plot,
                        style: const TextStyle(
                            color: Color(0xFFB9A995),
                            fontSize: 13,
                            height: 1.4)),
                    const SizedBox(height: 12),
                  ],
                  if (cast.isNotEmpty) ...[
                    const Text('Elenco',
                        style: TextStyle(
                            color: Color(0xFFF5F1EA),
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(cast,
                        style: const TextStyle(
                            color: Color(0xFFB9A995), fontSize: 13)),
                    const SizedBox(height: 12),
                  ],
                  if (director.isNotEmpty) ...[
                    const Text('Diretor',
                        style: TextStyle(
                            color: Color(0xFFF5F1EA),
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(director,
                        style: const TextStyle(
                            color: Color(0xFFB9A995), fontSize: 13)),
                    const SizedBox(height: 16),
                  ],
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlayerScreen(
                            channelName: name,
                            server: server,
                            username: username,
                            password: password,
                            streamId: (movie['stream_id'] ?? '').toString(),
                            directUrl:
                                '$server/movie/$username/$password/${(movie['stream_id'] ?? '').toString()}.${movie['container_extension'] ?? 'mp4'}',
                            isLive: false,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Assistir'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6D1A),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
