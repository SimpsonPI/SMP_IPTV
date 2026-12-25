import 'package:flutter/material.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/movies/widgets/movie_detail_sheet.dart';
import 'package:iptv_player/features/movies/widgets/highlight_carousel.dart';

class MoviesScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  final Map<String, dynamic>? initialMovie;

  const MoviesScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
    this.initialMovie,
  });

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  List<dynamic> categories = [];
  List<dynamic> movies = [];
  List<dynamic> filteredMovies = [];
  List<dynamic> highlights = [];
  List<String> favoriteIds = [];
  bool loading = true;
  String selectedCategoryId = 'all';
  final TextEditingController _searchController = TextEditingController();

  static const Color orange = Color(0xFFFF6D1A);
  static const Color bg = Color(0xFF070503);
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

  Future<void> _toggleFavorite(String id) async {
    await FavoritesService.toggleFavorite('movies', id);
    await _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites('movies');
    if (mounted) setState(() => favoriteIds = favs);
  }

  Future<void> _loadCategories() async {
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_categories'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      final safe = data
          .where((cat) =>
              cat['category_id'].toString() != 'adultos' &&
              !AdultFilter.isAdult(cat['category_name'].toString()))
          .toList();
      if (!mounted) return;
      setState(() {
        categories = safe;
        loading = false;
      });
      _loadMovies('all');
    }
  }

  Future<void> _loadMovies(String catId) async {
    setState(() => loading = true);
    final url = catId == 'all'
        ? '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_streams'
        : '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_streams&category_id=$catId';
    final res = await http.get(Uri.parse(url));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      final safe = data
          .where((m) => !AdultFilter.isAdult(m['name']?.toString() ?? ''))
          .toList();
      if (!mounted) return;
      // Em alta: top 12 por nota (rating) e ano
      final sorted = List<dynamic>.from(safe)
        ..sort((a, b) {
          final ra = double.tryParse(a['rating']?.toString() ?? '') ?? 0;
          final rb = double.tryParse(b['rating']?.toString() ?? '') ?? 0;
          return rb.compareTo(ra);
        });
      setState(() {
        movies = safe;
        filteredMovies = safe;
        highlights = sorted.take(12).toList();
        loading = false;
      });
    }
  }

  void _filterMovies(String query) {
    final q = query.trim().toLowerCase();

    setState(() {
      filteredMovies = q.isEmpty
          ? List<dynamic>.from(movies)
          : movies.where((movie) {
              final name = (movie['name'] ?? '').toString().toLowerCase();
              return name.contains(q);
            }).toList();
    });
  }

  void _showMovieDetails(Map<String, dynamic> m) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MovieDetailSheet(
        movie: m,
        server: widget.server,
        username: widget.username,
        password: widget.password,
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
                        'FILMES',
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
                  onChanged: _filterMovies,
                  style: const TextStyle(color: primaryText, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar filme...',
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
                      _loadMovies(id);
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
                              onTap: _showMovieDetails,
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
                                  'Todos os filmes',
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
                              (ctx, i) => _buildMovieCard(filteredMovies[i]),
                              childCount: filteredMovies.length,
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

  Widget _buildMovieCard(Map<String, dynamic> m) {
    final name = m['name']?.toString() ?? '';
    final poster = m['stream_icon']?.toString() ?? '';
    final year = m['year']?.toString() ?? '';
    return TvFocusable(
      onTap: () => _showMovieDetails(m),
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
                                const Icon(Icons.movie, color: disabledText),
                          )
                        : const Icon(Icons.movie, color: disabledText),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: TvFocusable(
                      onTap: () =>
                          _toggleFavorite((m['stream_id'] ?? '').toString()),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          favoriteIds
                                  .contains((m['stream_id'] ?? '').toString())
                              ? Icons.star
                              : Icons.star_border,
                          color: favoriteIds
                                  .contains((m['stream_id'] ?? '').toString())
                              ? const Color(0xFFFF8A00)
                              : Colors.white70,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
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
                  if (year.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(year,
                        style:
                            const TextStyle(color: secondaryText, fontSize: 9)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
