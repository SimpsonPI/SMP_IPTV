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
  List<dynamic> filteredMovies = [];
  bool loading = true;
  String selectedCategoryId = 'all';
  final TextEditingController _searchController = TextEditingController();

  final Color orange = Colors.deepOrange;
  final Color bg = const Color(0xFF121212);
  final Color panel = const Color(0xFF1E1E1E);
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_categories'),
        headers: headers);
    if (res.statusCode == 200) {
      setState(() {
        categories = json.decode(res.body);
        loading = false;
      });
      _loadMovies('all');
    }
  }

  Future<void> _loadMovies(String catId) async {
    setState(() {
      loading = true;
      selectedCategoryId = catId;
    });

    String url =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_streams';
    if (catId != 'all') url += '&category_id=$catId';

    final res = await http.get(Uri.parse(url), headers: headers);
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      setState(() {
        movies = data;
        filteredMovies = data;
        loading = false;
      });
    }
  }

  void _filterMovies(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredMovies = movies;
      } else {
        filteredMovies = movies
            .where((m) => m['name']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  Future<void> _showInfo(Map<String, dynamic> m) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
            child: CircularProgressIndicator(color: Colors.deepOrange)));

    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_info&vod_id=${m['stream_id']}'),
        headers: headers);
    Navigator.pop(context);

    String plot = 'Sem sinopse disponível.';
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      plot = data['info']?['plot'] ?? data['info']?['description'] ?? plot;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.network(m['stream_icon'] ?? '',
                  height: 200,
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
      backgroundColor: bg,
      body: Row(
        children: [
          // MENU LATERAL (Categorias)
          Container(
            width: 250,
            color: panel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
                  child: Text('Filmes',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text('SMP IPTV • ${movies.length} itens',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.apps, color: Colors.blue),
                  title: const Text('Todos',
                      style: TextStyle(color: Colors.white)),
                  selected: selectedCategoryId == 'all',
                  selectedTileColor: Colors.blue.withOpacity(0.2),
                  onTap: () => _loadMovies('all'),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) {
                      final cat = categories[i];
                      bool isSelected =
                          selectedCategoryId == cat['category_id'].toString();
                      return ListTile(
                        title: Text(cat['category_name'],
                            style: TextStyle(
                                color: isSelected ? orange : Colors.grey[400],
                                fontSize: 13)),
                        selected: isSelected,
                        selectedTileColor: orange.withOpacity(0.1),
                        onTap: () => _loadMovies(cat['category_id'].toString()),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // ÁREA PRINCIPAL (Busca + Grid)
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _filterMovies,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Buscar em filmes...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: panel,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none),
                    ),
                  ),
                ),
                Expanded(
                  child: loading
                      ? Center(child: CircularProgressIndicator(color: orange))
                      : filteredMovies.isEmpty
                          ? const Center(
                              child: Text('Nenhum filme encontrado.',
                                  style: TextStyle(color: Colors.grey)))
                          : GridView.builder(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 0),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 160,
                                      childAspectRatio: 0.60,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 16),
                              itemCount: filteredMovies.length,
                              itemBuilder: (ctx, i) {
                                final m = filteredMovies[i];
                                return InkWell(
                                  onTap: () => _showInfo(m),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Image.network(
                                              m['stream_icon'] ?? '',
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              errorBuilder: (_, __, ___) =>
                                                  Container(
                                                      color: panel,
                                                      child: const Icon(
                                                          Icons.movie,
                                                          color: Colors.grey))),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(m['name'] ?? '',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
