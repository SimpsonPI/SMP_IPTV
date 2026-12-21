import 'package:flutter/material.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';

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
      setState(() {
        seriesList = safe;
        filteredSeries = safe;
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
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) {
          final plot = info['plot']?.toString() ?? '';
          final cast = info['cast']?.toString() ?? '';
          final genre = info['genre']?.toString() ?? '';
          final releaseDate = info['release_date']?.toString() ?? '';
          return Container(
            decoration: const BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  s['name']?.toString() ?? '',
                  style: const TextStyle(
                    color: primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 8),
                if (releaseDate.isNotEmpty)
                  Text('Ano: $releaseDate',
                      style: const TextStyle(
                          color: secondaryText,
                          fontSize: 12,
                          letterSpacing: 0.2)),
                if (genre.isNotEmpty)
                  Text('Gênero: $genre',
                      style: const TextStyle(
                          color: secondaryText,
                          fontSize: 12,
                          letterSpacing: 0.2)),
                const SizedBox(height: 12),
                if (plot.isNotEmpty) ...[
                  const Text('Sinopse',
                      style: TextStyle(
                          color: primaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3)),
                  const SizedBox(height: 6),
                  Text(plot,
                      style: const TextStyle(
                          color: secondaryText,
                          fontSize: 13,
                          height: 1.4,
                          letterSpacing: 0.1)),
                  const SizedBox(height: 12),
                ],
                if (cast.isNotEmpty) ...[
                  const Text('Elenco',
                      style: TextStyle(
                          color: primaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3)),
                  const SizedBox(height: 6),
                  Text(cast,
                      style: const TextStyle(
                          color: secondaryText,
                          fontSize: 13,
                          letterSpacing: 0.1)),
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
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3)),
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
                                  color: primaryText,
                                  fontSize: 13,
                                  letterSpacing: 0.1)),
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: elevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: 1),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filterSeries,
                  style: const TextStyle(
                      color: primaryText, fontSize: 14, letterSpacing: 0.2),
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar série...',
                    hintStyle:
                        TextStyle(color: disabledText, letterSpacing: 0.2),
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
                          letterSpacing: 0.3,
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
                        if (filteredSeries.isNotEmpty)
                          SliverToBoxAdapter(
                            child: _buildBanner(filteredSeries.first),
                          ),
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.68,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (ctx, i) => _buildSeriesCard(filteredSeries[i]),
                              childCount: filteredSeries.length,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBanner(Map<String, dynamic> s) {
    final name = s['name']?.toString() ?? '';
    final poster = s['cover']?.toString() ?? s['stream_icon']?.toString() ?? '';
    return TvFocusable(
      onTap: () => _showSeriesDetails(s),
      child: Container(
        height: 110,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          image: poster.isNotEmpty
              ? DecorationImage(
                  image: NetworkImage(poster),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.45),
                    BlendMode.darken,
                  ),
                )
              : null,
          color: elevated,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.85),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: orange,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'DESTAQUE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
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
              child: ClipRRect(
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
                  letterSpacing: 0.1,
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
