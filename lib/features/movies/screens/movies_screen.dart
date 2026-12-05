import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/player/screens/player_screen.dart';

class MoviesScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const MoviesScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  List<dynamic> categories = [];
  List<dynamic> movies = [];
  bool loading = true;
  final Color orange = Colors.deepOrange;
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};

  // CACHE EM MEMÓRIA
  static final Map<String, List<dynamic>> _cache = {};
  static bool _categoriesLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    if (_categoriesLoaded) {
      setState(() => loading = false);
      return;
    }
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_categories'),
        headers: headers);
    if (res.statusCode == 200) {
      setState(() {
        categories = json.decode(res.body);
        loading = false;
        _categoriesLoaded = true;
      });
    }
  }

  Future<void> _loadMovies(String catId) async {
    if (_cache.containsKey(catId)) {
      setState(() => movies = _cache[catId]!);
      return;
    }

    setState(() => loading = true);
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_streams&category_id=$catId'),
        headers: headers);
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      _cache[catId] = data; // Salva no cache
      setState(() {
        movies = data;
        loading = false;
      });
    }
  }

  Future<void> _showInfo(Map<String, dynamic> m) async {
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
            'action': 'get_vod_info',
            'vod_id': '${m['stream_id']}'
          }),
          headers: headers);
    } catch (_) {}
    if (mounted) Navigator.pop(context);

    String plot = 'Sem sinopse disponível.';
    if (res?.statusCode == 200) {
      final data = json.decode(res!.body);
      plot = data['info']?['plot'] ?? data['info']?['description'] ?? plot;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.network(m['stream_icon'] ?? '',
                  height: 150,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.movie, color: Colors.grey, size: 80)),
              const SizedBox(height: 12),
              Text(m['name'] ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(plot,
                  textAlign: TextAlign.justify,
                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: orange),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Assistir'),
                onPressed: () {
                  Navigator.pop(ctx);
                  final ext = m['container_extension'] ?? 'mp4';
                  final url =
                      '${widget.server}/movie/${widget.username}/${widget.password}/${m['stream_id']}.$ext';
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => PlayerScreen(
                              channelName: m['name'],
                              server: widget.server,
                              username: widget.username,
                              password: widget.password,
                              streamId: m['stream_id'].toString(),
                              mediaType: 'movie',
                              extension: ext.toString(),
                              directUrl: url)));
                },
              )
            ],
          ),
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
          title: const Text('FILMES', style: TextStyle(color: Colors.white))),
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
                        onTap: () => _loadMovies(
                            categories[i]['category_id'].toString())),
                  ),
                ),
                Expanded(
                  child: movies.isEmpty
                      ? const Center(
                          child: Text('Selecione uma categoria',
                              style: TextStyle(color: Colors.grey)))
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          // Otimização de renderização
                          cacheExtent: 500,
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 140,
                                  childAspectRatio: 0.65),
                          itemCount: movies.length,
                          itemBuilder: (ctx, i) {
                            final m = movies[i];
                            return InkWell(
                              onTap: () => _showInfo(m),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Image.network(m['stream_icon'] ?? '',
                                        fit: BoxFit.cover,
                                        cacheWidth: 140, // ECONOMIA DE MEMÓRIA
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.movie,
                                                color: Colors.grey)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(m['name'] ?? '',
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
