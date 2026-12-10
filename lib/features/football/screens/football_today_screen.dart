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

  Future<void> _loadMatches({bool forceRefresh = false}) async {
    setState(() => _loading = true);
    final res = await _repo.fetchMatches();
    if (!mounted) return;
    setState(() {
      _matchesByGroup = res;
      _loading = false;
    });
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
              onPressed: _loading
                  ? null
                  : () {
                      // Aqui, ao clicar em atualizar, forçamos o download do EPG novo
                      _loadMatches(forceRefresh: true);
                    }),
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
                                  child: ListTile(
                                    leading: const Icon(Icons.sports_soccer,
                                        color: Colors.green, size: 30),
                                    title: Text(m.title,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15)),
                                    subtitle: Text(
                                        '${m.channelName} • ${m.time}',
                                        style: const TextStyle(
                                            color: Colors.grey)),
                                    trailing: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: orange,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(6)),
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => PlayerScreen(
                                              channelName: m.channelName,
                                              server: widget.server,
                                              username: widget.username,
                                              password: widget.password,
                                              streamId: m.streamId,
                                              isLive: true,
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('Assistir'),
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
