import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/features/football/data/football_repository.dart';
import 'package:iptv_player/features/football/data/models/match_model.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';

class FutebolHojeScreen extends StatefulWidget {
  const FutebolHojeScreen({super.key});
  @override
  State<FutebolHojeScreen> createState() => _FutebolHojeScreenState();
}

class _FutebolHojeScreenState extends State<FutebolHojeScreen> {
  final FootballRepository _repo = FootballRepository();
  List<MatchModel> _matches = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() => _loading = true);
    final matches = await _repo.fetchMatchesFromEpg();
    if (!mounted) return;
    setState(() {
      _matches = matches;
      _loading = false;
    });
  }

  Future<void> _assistir(String streamId, String title) async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: title,
          server: prefs.getString('url') ?? prefs.getString('server') ?? '',
          username: prefs.getString('username') ?? '',
          password: prefs.getString('password') ?? '',
          streamId: streamId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: const IconThemeData(color: Colors.deepOrange),
        title: const Text('JOGOS NO EPG',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loading ? null : _loadMatches)
        ],
      ),
      body: _loading
          ? const Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                  CircularProgressIndicator(color: Colors.deepOrange),
                  SizedBox(height: 16),
                  Text('Lendo EPG...', style: TextStyle(color: Colors.white70))
                ]))
          : _matches.isEmpty
              ? const Center(
                  child: Text('Nenhum jogo encontrado no EPG.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70)))
              : RefreshIndicator(
                  onRefresh: _loadMatches,
                  color: Colors.deepOrange,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _matches.length,
                    itemBuilder: (context, index) {
                      final match = _matches[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                            color: const Color(0xFF1E1E1E),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.deepOrange.withOpacity(0.3))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                      child: Text(match.title,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold))),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                        color:
                                            Colors.deepOrange.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(4)),
                                    child: Text(match.time,
                                        style: const TextStyle(
                                            color: Colors.deepOrange,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(color: Colors.white12, height: 1),
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: match.channels.map((ch) {
                                  return ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.deepOrange,
                                        foregroundColor: Colors.white),
                                    icon: const Icon(Icons.play_arrow),
                                    label: Text(ch['name']),
                                    onPressed: () => _assistir(
                                        ch['stream_id'].toString(),
                                        match.title),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
