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
  List<dynamic> seriesList = [];
  List<dynamic> filteredSeries = [];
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
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_categories'),
        headers: headers);
    if (res.statusCode == 200) {
      setState(() {
        categories = json.decode(res.body);
      });
      _loadSeries('all');
    }
  }

  Future<void> _loadSeries(String catId) async {
    setState(() {
      loading = true;
      selectedCategoryId = catId;
    });
    String url =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series';
    if (catId != 'all') url += '&category_id=$catId';

    final res = await http.get(Uri.parse(url), headers: headers);
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      setState(() {
        seriesList = data;
        filteredSeries = data;
        loading = false;
      });
    }
  }

  void _searchSeries(String q) {
    setState(() {
      filteredSeries = q.isEmpty
          ? seriesList
          : seriesList
              .where((s) =>
                  s['name'].toString().toLowerCase().contains(q.toLowerCase()))
              .toList();
    });
  }

  Future<void> _showEpisodes(Map<String, dynamic> s) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(child: CircularProgressIndicator(color: cyan)));

    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_info&series_id=${s['series_id']}'),
        headers: headers);
    Navigator.pop(context);

    if (res.statusCode != 200) return;
    final data = json.decode(res.body);
    final episodes = data['episodes'] as Map<String, dynamic>? ?? {};
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, controller) => ListView(
          controller: controller,
          children: [
            // CABEÇALHO DA SÉRIE NO MODAL
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(s['cover'] ?? '',
                        width: 80,
                        height: 120,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                            width: 80,
                            height: 120,
                            color: bg,
                            child: const Icon(Icons.tv, color: Colors.grey))),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['name'] ?? '',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(s['plot'] ?? 'Sem sinopse disponível.',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12),

            // LISTA DE TEMPORADAS E EPISÓDIOS
            ...episodes.keys.map((season) {
              final eps = episodes[season] as List;
              return ExpansionTile(
                title: Text('Temporada $season',
                    style: TextStyle(color: cyan, fontWeight: FontWeight.bold)),
                children: eps
                    .map((ep) => ListTile(
                          title: Text(ep['title'] ?? 'Episódio',
                              style: const TextStyle(color: Colors.white)),
                          subtitle: Text('EP ${ep['episode_num']}',
                              style: const TextStyle(color: Colors.grey)),
                          trailing: Icon(Icons.play_circle_fill, color: cyan),
                          onTap: () {
                            Navigator.pop(ctx);
                            final ext = ep['container_extension'] ?? 'mp4';
                            final url =
                                '${widget.server}/series/${widget.username}/${widget.password}/${ep['id']}.$ext';
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => PlayerScreen(
                                        channelName:
                                            '${s['name']} - T$season EP${ep['episode_num']}',
                                        server: widget.server,
                                        username: widget.username,
                                        password: widget.password,
                                        streamId: ep['id'].toString(),
                                        directUrl: url)));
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
    final isMobile = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // TOPO: BARRA DE BUSCA
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: _searchSeries,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Buscar em séries',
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
                          _loadSeries(categories[i]['category_id'].toString()),
                      selectedColor: cyan,
                      backgroundColor: panel,
                      labelStyle:
                          TextStyle(color: isSel ? Colors.black : Colors.white),
                    ),
                  );
                },
              ),
            ),

            // GRID DE SÉRIES
            Expanded(
              child: loading
                  ? Center(child: CircularProgressIndicator(color: cyan))
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isMobile ? 3 : 6,
                          childAspectRatio: 0.55,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16),
                      itemCount: filteredSeries.length,
                      itemBuilder: (ctx, i) {
                        final s = filteredSeries[i];
                        return InkWell(
                          onTap: () => _showEpisodes(s),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(s['cover'] ?? '',
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      errorBuilder: (_, __, ___) => Container(
                                          color: panel,
                                          child: const Icon(Icons.tv,
                                              color: Colors.grey))),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(s['name'] ?? '',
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
