import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/player/screens/player_screen.dart';

class SeriesScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const SeriesScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  List<dynamic> categories = [];
  List<dynamic> series = [];
  bool loading = true;
  final Color orange = Colors.deepOrange;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_categories'));
    if (res.statusCode == 200) {
      setState(() {
        categories = json.decode(res.body);
        loading = false;
      });
    }
  }

  Future<void> _loadSeries(String catId) async {
    setState(() => loading = true);
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series&category_id=$catId'));
    if (res.statusCode == 200) {
      setState(() {
        series = json.decode(res.body);
        loading = false;
      });
    }
  }

  Future<void> _showSeriesInfo(Map<String, dynamic> s) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
            child: CircularProgressIndicator(color: Colors.deepOrange)));

    http.Response? res;
    try {
      res = await http.get(
          Uri.parse('${widget.server}/player_api.php')
              .replace(queryParameters: {
            'username': widget.username,
            'password': widget.password,
            'action': 'get_series_info',
            'series_id': '${s['series_id']}'
          }),
          headers: {'User-Agent': 'Mozilla/5.0'});
    } catch (_) {}
    if (mounted) Navigator.pop(context);
    if (res?.statusCode != 200) return;
    final data = json.decode(res!.body);
    final episodes = data['episodes'] as Map<String, dynamic>? ?? {};

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, controller) => ListView(
          controller: controller,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(s['name'] ?? '',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ),
            Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                    '${data['info']?['plot'] ?? data['info']?['description'] ?? 'Sem sinopse disponível.'}',
                    style: const TextStyle(color: Colors.white70))),
            ...episodes.keys.map((season) {
              final eps = episodes[season] as List;
              return ExpansionTile(
                title: Text('Temporada $season',
                    style: const TextStyle(
                        color: Colors.deepOrange, fontWeight: FontWeight.bold)),
                children: eps
                    .map((ep) => ListTile(
                          title: Text(ep['title'] ?? 'Episódio',
                              style: const TextStyle(color: Colors.white)),
                          subtitle: Text('EP ${ep['episode_num']}',
                              style: const TextStyle(color: Colors.grey)),
                          trailing: const Icon(Icons.play_circle_fill,
                              color: Colors.green),
                          onTap: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => PlayerScreen(
                                        channelName: ep['title'],
                                        server: widget.server,
                                        username: widget.username,
                                        password: widget.password,
                                        streamId: ep['id'].toString(),
                                        mediaType: 'series',
                                        extension:
                                            (ep['container_extension'] ?? 'mkv')
                                                .toString())));
                          },
                        ))
                    .toList(),
              );
            }).toList(),
          ],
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
          iconTheme: IconThemeData(color: orange),
          title: const Text('SÉRIES', style: TextStyle(color: Colors.white))),
      body: loading
          ? Center(child: CircularProgressIndicator(color: orange))
          : Row(
              children: [
                Container(
                  width: 180,
                  color: const Color(0xFF1E1E1E),
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) => ListTile(
                        title: Text(categories[i]['category_name'],
                            style: const TextStyle(color: Colors.white70)),
                        onTap: () => _loadSeries(
                            categories[i]['category_id'].toString())),
                  ),
                ),
                Expanded(
                  child: series.isEmpty
                      ? const Center(
                          child: Text('Selecione uma categoria',
                              style: TextStyle(color: Colors.grey)))
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 140,
                                  childAspectRatio: 0.65),
                          itemCount: series.length,
                          itemBuilder: (ctx, i) {
                            final s = series[i];
                            return InkWell(
                              onTap: () => _showSeriesInfo(s),
                              child: Column(
                                children: [
                                  Expanded(
                                      child: Image.network(s['cover'] ?? '',
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(Icons.tv,
                                                  color: Colors.grey))),
                                  const SizedBox(height: 4),
                                  Text(s['name'] ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 12)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
