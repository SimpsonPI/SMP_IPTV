import 'package:flutter/material.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/features/movies/widgets/highlight_carousel.dart';

class SeriesScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;

  const SeriesScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
  });

  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  List<dynamic> categories = [];
  List<dynamic> seriesList = [];
  List<dynamic> filteredSeries = [];
  List<dynamic> highlights = [];
  List<String> favoriteIds = [];
  bool loading = true;
  String selectedCategoryId = 'all';
  final TextEditingController _searchController = TextEditingController();

  static const Color orange = Color(0xFFFF6D1A);
  static const Color bg = Color(0xFF070503);
  static const Color panel = Color(0xFF16110D);
  static const Color elevated = Color(0xFF211A15);
  static const Color primaryText = Color(0xFFF5F1EA);
  static const Color secondaryText = Color(0xFFB9A995);
  static const Color disabledText = Color(0xFF7C6E61);
  static const Color border = Color(0xFF2A211C);

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadCategories();
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites('series');
    if (mounted) setState(() => favoriteIds = favs);
  }

  Future<void> _toggleFavorite(String id) async {
    await FavoritesService.toggleFavorite('series', id);
    await _loadFavorites();
  }

  Future<void> _loadCategories() async {
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_categories'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      final safe = data
          .where((cat) => !AdultFilter.isAdult(cat['category_name'].toString()))
          .toList();
      if (!mounted) return;
      setState(() {
        categories = safe;
        loading = false;
      });
      _loadSeries('all');
    }
  }

  Future<void> _loadSeries(String catId) async {
    setState(() => loading = true);
    final url = catId == 'all'
        ? '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series'
        : '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series&category_id=$catId';
    final res = await http.get(Uri.parse(url));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      final safe = data
          .where((s) => !AdultFilter.isAdult(s['name']?.toString() ?? ''))
          .toList();
      if (!mounted) return;
      final sorted = List<dynamic>.from(safe)
        ..sort((a, b) {
          final ra = double.tryParse(a['rating']?.toString() ?? '') ?? 0;
          final rb = double.tryParse(b['rating']?.toString() ?? '') ?? 0;
          return rb.compareTo(ra);
        });
      setState(() {
        seriesList = safe;
        filteredSeries = safe;
        highlights = sorted.take(12).toList();
        loading = false;
      });
    }
  }

  void _filterSeries(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() => filteredSeries = seriesList);
      return;
    }
    setState(() {
      filteredSeries = seriesList
          .where((s) => (s['name']?.toString() ?? '').toLowerCase().contains(q))
          .toList();
    });
  }

  Future<void> _showSeriesDetails(Map<String, dynamic> s) async {
    final seriesId = (s['series_id'] ?? s['num'] ?? '').toString();
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_info&series_id=$seriesId'));
    if (res.statusCode != 200) return;
    final data = json.decode(res.body) as Map<String, dynamic>;
    final info = data['info'] as Map<String, dynamic>? ?? {};
    final episodes = data['episodes'] as Map<String, dynamic>? ?? {};

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) {
          final isFav = favoriteIds.contains(seriesId);
          final plot = info['plot']?.toString() ?? '';
          final cast = info['cast']?.toString() ?? '';
          final genre = info['genre']?.toString() ?? '';
          final releaseDate = info['release_date']?.toString() ?? '';
          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (_, controller) => Container(
              decoration: const BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s['name']?.toString() ?? '',
                          style: const TextStyle(
                            color: primaryText,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          await _toggleFavorite(seriesId);
                          setSheetState(() {});
                        },
                        icon: Icon(
                          isFav ? Icons.star : Icons.star_border,
                          color:
                              isFav ? const Color(0xFFFF8A00) : secondaryText,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (releaseDate.isNotEmpty)
                    Text('Ano: $releaseDate',
                        style: const TextStyle(
                            color: secondaryText, fontSize: 12)),
                  if (genre.isNotEmpty)
                    Text('Gênero: $genre',
                        style: const TextStyle(
                            color: secondaryText, fontSize: 12)),
                  const SizedBox(height: 12),
                  if (plot.isNotEmpty) ...[
                    const Text('Sinopse',
                        style: TextStyle(
                            color: primaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(plot,
                        style: const TextStyle(
                            color: secondaryText, fontSize: 13, height: 1.4)),
                    const SizedBox(height: 12),
                  ],
                  if (cast.isNotEmpty) ...[
                    const Text('Elenco',
                        style: TextStyle(
                            color: primaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(cast,
                        style: const TextStyle(
                            color: secondaryText, fontSize: 13)),
                    const SizedBox(height: 16),
                  ],
                  ...episodes.entries.map((seasonEntry) {
                    final season = seasonEntry.key;
                    final eps = seasonEntry.value as List;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Temporada $season',
                            style: const TextStyle(
                                color: orange,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        ...eps.map((ep) {
                          final epTitle = ep['title']?.toString() ?? 'Episódio';
                          final epNum = ep['episode_num']?.toString() ?? '';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.play_circle_outline,
                                color: orange),
                            title: Text('$epNum. $epTitle',
                                style: const TextStyle(
                                    color: primaryText, fontSize: 13)),
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlayerScreen(
                                    channelName: '${s['name']} - $epTitle',
                                    server: widget.server,
                                    username: widget.username,
                                    password: widget.password,
                                    streamId: ep['id']?.toString() ?? '',
                                    directUrl:
                                        '${widget.server}/series/${widget.username}/${widget.password}/${ep['id']}.${ep['container_extension'] ?? 'mp4'}',
                                    isLive: false,
                                  ),
                                ),
                              );
                            },
                          );
                        }),
                      ],
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: OverscanPadding(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 22,
                        color: Color(0xFFFF6D1A),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'SÉRIES',
                        style: const TextStyle(
                          color: Color(0xFFFF6D1A),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.search, color: primaryText),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: elevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: 1),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filterSeries,
                  style: const TextStyle(color: primaryText, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar série...',
                    hintStyle: TextStyle(color: disabledText),
                    prefixIcon: Icon(Icons.search, color: orange),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final isAll = i == 0;
                  final cat = isAll ? null : categories[i - 1];
                  final id = isAll ? 'all' : cat['category_id'].toString();
                  final name =
                      isAll ? 'Todos' : cat['category_name'].toString();
                  final selected = selectedCategoryId == id;
                  return TvFocusable(
                    onTap: () {
                      setState(() => selectedCategoryId = id);
                      _loadSeries(id);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? orange.withValues(alpha: 0.18)
                            : elevated,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? orange : border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        name,
                        style: TextStyle(
                          color: selected ? primaryText : secondaryText,
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(color: orange))
                  : CustomScrollView(
                      slivers: [
                        if (highlights.isNotEmpty)
                          SliverToBoxAdapter(
                            child: HighlightCarousel(
                              items:
                                  List<Map<String, dynamic>>.from(highlights),
                              title: 'Em alta',
                              onTap: _showSeriesDetails,
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: orange,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Todas as séries',
                                  style: TextStyle(
                                    color: primaryText,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount:
                                  MediaQuery.sizeOf(context).width < 700
                                      ? 2
                                      : 4,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.62,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (ctx, i) => _buildSeriesCard(filteredSeries[i]),
                              childCount: filteredSeries.length,
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeriesCard(Map<String, dynamic> s) {
    final name = s['name']?.toString() ?? '';
    final poster = s['cover']?.toString() ?? s['stream_icon']?.toString() ?? '';
    final id = (s['series_id'] ?? s['num'] ?? '').toString();
    final isFav = favoriteIds.contains(id);
    return TvFocusable(
      onTap: () => _showSeriesDetails(s),
      child: Container(
        decoration: BoxDecoration(
          color: elevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(10)),
                    child: poster.isNotEmpty
                        ? Image.network(
                            poster,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.tv, color: disabledText),
                          )
                        : const Icon(Icons.tv, color: disabledText),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: TvFocusable(
                      onTap: () => _toggleFavorite(id),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          isFav ? Icons.star : Icons.star_border,
                          color:
                              isFav ? const Color(0xFFFF8A00) : Colors.white70,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: primaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
