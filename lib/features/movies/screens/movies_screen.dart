import 'package:flutter/material.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:iptv_player/features/movies/widgets/movie_detail_sheet.dart';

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
      setState(() {
        movies = safe;
        filteredMovies = safe;
        loading = false;
      });
    }
  }

  void _filterMovies(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() => filteredMovies = movies);
      return;
    }
    setState(() {
      filteredMovies = movies
          .where((m) => (m['name']?.toString() ?? '').toLowerCase().contains(q))
          .toList();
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
            // Busca no topo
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
                  onChanged: _filterMovies,
                  style: const TextStyle(
                    color: primaryText,
                    fontSize: 14,
                    letterSpacing: 0.2,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar filme...',
                    hintStyle:
                        TextStyle(color: disabledText, letterSpacing: 0.2),
                    prefixIcon: Icon(Icons.search, color: orange),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            // Chips de categorias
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
            // Banner + grid
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(color: orange))
                  : CustomScrollView(
                      slivers: [
                        if (filteredMovies.isNotEmpty)
                          SliverToBoxAdapter(
                            child: _buildBanner(filteredMovies.first),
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
                              (ctx, i) {
                                final m = filteredMovies[i];
                                return _buildMovieCard(m);
                              },
                              childCount: filteredMovies.length,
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

  Widget _buildBanner(Map<String, dynamic> m) {
    final name = m['name']?.toString() ?? '';
    final poster = m['stream_icon']?.toString() ?? '';
    return TvFocusable(
      onTap: () => _showMovieDetails(m),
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
              child: ClipRRect(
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
                      letterSpacing: 0.1,
                      height: 1.2,
                    ),
                  ),
                  if (year.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      year,
                      style: const TextStyle(
                        color: secondaryText,
                        fontSize: 9,
                        letterSpacing: 0.2,
                      ),
                    ),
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
