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
  final TextEditingController _search = TextEditingController();

  final Color bg = const Color(0xFF0F1115);
  final Color panel = const Color(0xFF1E1E24);
  final Color cyan = const Color(0xFF00D2FF);
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};

  @override
  void initState() {
    super.initState();
    _loadCats();
  }

  Future<void> _loadCats() async {
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_categories'),
        headers: headers);
    if (res.statusCode == 200) {
      setState(() {
        categories = json.decode(res.body);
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

  void _searchMovies(String q) {
    setState(() {
      filteredMovies = q.isEmpty
          ? movies
          : movies
              .where((m) =>
                  m['name'].toString().toLowerCase().contains(q.toLowerCase()))
              .toList();
    });
  }

  Future<void> _showInfo(Map<String, dynamic> m) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(child: CircularProgressIndicator(color: cyan)));
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_info&vod_id=${m['stream_id']}'),
        headers: headers);
    Navigator.pop(context);

    String plot = 'Sem sinopse.';
    if (res.statusCode == 200)
      plot = json.decode(res.body)['info']?['plot'] ?? plot;

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Image.network(m['stream_icon'] ?? '',
                    height: 200,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.movie, color: Colors.grey, size: 80))),
            const SizedBox(height: 16),
            Text(m['name'] ?? '',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(plot,
                style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: cyan, foregroundColor: Colors.black),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Assistir',
                    style: TextStyle(fontWeight: FontWeight.bold)),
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // TOPO: BARRA DE BUSCA E FILTROS
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: _searchMovies,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Buscar em filmes',
                        hintStyle: const TextStyle(color: Colors.grey),
                        prefixIcon:
                            const Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: panel,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                      icon: Icon(Icons.filter_list, color: cyan),
                      onPressed: () {}),
                ],
              ),
            ),

            // CHIPS DE CATEGORIA
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length,
                itemBuilder: (ctx, i) {
                  final isSel =
                      selectedCategoryId == categories[i]['category_id'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(categories[i]['category_name']),
                      selected: isSel,
                      onSelected: (_) =>
                          _loadMovies(categories[i]['category_id'].toString()),
                      selectedColor: cyan,
                      backgroundColor: panel,
                      labelStyle:
                          TextStyle(color: isSel ? Colors.black : Colors.white),
                    ),
                  );
                },
              ),
            ),

            // GRID DE FILMES
            Expanded(
              child: loading
                  ? Center(child: CircularProgressIndicator(color: cyan))
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:
                              isMobile ? 3 : 6, // 3 colunas no mobile
                          childAspectRatio:
                              0.55, // Mais alto para caber a capa e o título
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16),
                      itemCount: filteredMovies.length,
                      itemBuilder: (ctx, i) {
                        final m = filteredMovies[i];
                        return InkWell(
                          onTap: () => _showInfo(m),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(m['stream_icon'] ?? '',
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      errorBuilder: (_, __, ___) => Container(
                                          color: panel,
                                          child: const Icon(Icons.movie,
                                              color: Colors.grey))),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(m['name'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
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
    );
  }
}
