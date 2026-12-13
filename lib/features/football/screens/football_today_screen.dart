import 'package:flutter/material.dart';
import 'package:iptv_player/features/football/data/football_repository.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';

class FutebolHojeScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const FutebolHojeScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<FutebolHojeScreen> createState() => _FutebolHojeScreenState();
}

class _FutebolHojeScreenState extends State<FutebolHojeScreen> {
  final FootballRepository _repo = FootballRepository();
  Map<String, List<FootballMatch>> _matchesByGroup = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() => _loading = true);
    final res = await _repo.fetchMatches();
    if (!mounted) return;
    setState(() {
      _matchesByGroup = res;
      _loading = false;
    });
  }

  Future<void> _assistir(String streamId, String title) async {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: title,
          server: widget.server,
          username: widget.username,
          password: widget.password,
          streamId: streamId,
          isLive: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color bg = const Color(0xFF121212);
    final Color panel = const Color(0xFF1E1E1E);
    final Color orange = Colors.deepOrange;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: panel,
        iconTheme: IconThemeData(color: orange),
        title:
            const Text('FUTEBOL HOJE', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
              icon: Icon(Icons.refresh, color: orange),
              onPressed: _loading ? null : _loadMatches),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: orange))
          : _matchesByGroup.isEmpty
              ? const Center(
                  child: Text('Nenhum jogo ao vivo no EPG agora.',
                      style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _matchesByGroup.keys.length,
                  itemBuilder: (ctx, i) {
                    final groupName = _matchesByGroup.keys.elementAt(i);
                    final matches = _matchesByGroup[groupName]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(groupName.toUpperCase(),
                              style: TextStyle(
                                  color: orange,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                        ),
                        ...matches
                            .map((m) => Card(
                                  color: panel,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(m.title,
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16)),
                                            ),
                                            Text(m.time,
                                                style: TextStyle(
                                                    color: orange,
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        // BOTÕES DE CANAIS (MÁXIMO 3, JÁ FILTRADOS)
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: m.channels.map((ch) {
                                            return ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    Colors.deepOrange,
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6)),
                                              ),
                                              icon: const Icon(Icons.play_arrow,
                                                  size: 18),
                                              label: Text(ch['name'],
                                                  style: const TextStyle(
                                                      fontSize: 12)),
                                              onPressed: () => _assistir(
                                                  ch['stream_id'].toString(),
                                                  m.title),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ))
                            .toList(),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                ),
    );
  }
}
