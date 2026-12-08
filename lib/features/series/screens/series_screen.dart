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
    // Endpoint correto para categorias de séries
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_categories'),
        headers: headers);
    if (res.statusCode == 200) {
      setState(() {
        categories = json.decode(res.body);
        loading = false;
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

  void _filterSeries(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredSeries = seriesList;
      } else {
        filteredSeries = seriesList
            .where((s) => s['name']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  Future<void> _showEpisodes(Map<String, dynamic> s) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
            child: CircularProgressIndicator(color: Colors.deepOrange)));

    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_info&series_id=${s['series_id']}'),
        headers: headers);
    Navigator.pop(context);

    if (res.statusCode != 200) return;
    final data = json.decode(res.body);

    // O EPG da série vem em um mapa de temporadas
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
            ...episodes.keys.map((season) {
              final eps = episodes[season] as List;
              return ExpansionTile(
                title: Text('Temporada $season',
                    style:
                        TextStyle(color: orange, fontWeight: FontWeight.bold)),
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
    return Scaffold(
      backgroundColor: bg,
      body: Row(
        children: [
          // MENU LATERAL
          Container(
            width: 250,
            color: panel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
                  child: Text('Séries',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text('SMP IPTV • ${seriesList.length} itens',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.apps, color: Colors.blue),
                  title: const Text('Todos',
                      style: TextStyle(color: Colors.white)),
                  selected: selectedCategoryId == 'all',
                  selectedTileColor: Colors.blue.withOpacity(0.2),
                  onTap: () => _loadSeries('all'),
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
                        onTap: () => _loadSeries(cat['category_id'].toString()),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // ÁREA PRINCIPAL
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _filterSeries,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Buscar em séries...',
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
                      : filteredSeries.isEmpty
                          ? const Center(
                              child: Text('Nenhuma série encontrada.',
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
                              itemCount: filteredSeries.length,
                              itemBuilder: (ctx, i) {
                                final s = filteredSeries[i];
                                return InkWell(
                                  onTap: () => _showEpisodes(s),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Image.network(s['cover'] ?? '',
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              errorBuilder: (_, __, ___) =>
                                                  Container(
                                                      color: panel,
                                                      child: const Icon(
                                                          Icons.tv,
                                                          color: Colors.grey))),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(s['name'] ?? '',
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
