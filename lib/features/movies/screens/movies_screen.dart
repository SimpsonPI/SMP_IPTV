import 'package:flutter/material.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/core/storage/favorites_service.dart';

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
  static List<dynamic> _cacheCategories = [];
  static Map<String, List<dynamic>> _cacheMovies = {};

  List<dynamic> categories = [];
  List<dynamic> movies = [];
  List<dynamic> filteredMovies = [];
  List<String> favoriteIds = [];
  bool loading = true;
  String selectedCategoryId = 'all';
  final TextEditingController _searchController = TextEditingController();
  final ParentalControlService _parental = ParentalControlService();

  static const Color orange = Color(0xFFFF6D1A);
  static const Color bg = Color(0xFF070503);
  static const Color panel = Color(0xFF16110D);
  static const Color elevated = Color(0xFF211A15);
  static const Color primaryText = Color(0xFFF5F1EA);
  static const Color secondaryText = Color(0xFFB9A995);
  static const Color disabledText = Color(0xFF7C6E61);
  static const Color border = Color(0xFF2A211C);
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};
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

  Future<void> _toggleFavorite(String id) async {
    await FavoritesService.toggleFavorite('movies', id);
    _loadFavorites();
  }

  Future<void> _loadCategories() async {
    if (_cacheCategories.isNotEmpty) {
      setState(() {
        categories = _cacheCategories;
        loading = false;
      });
      _loadMovies('all');
      return;
    }

    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_categories'),
        headers: headers);
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeCats = data
          .where((cat) => !AdultFilter.isAdult(cat['category_name'].toString()))
          .toList();

      _cacheCategories = [
        {'category_id': 'all', 'category_name': 'Todos'},
        {'category_id': 'favorites', 'category_name': 'Favoritos'},
        ...safeCats,
        {'category_id': 'adultos', 'category_name': 'Adultos'}
      ];

      setState(() {
        categories = _cacheCategories;
        loading = false;
      });
      _loadMovies('all');
    }
  }

  Future<void> _loadMovies(String catId) async {
    if (catId == 'adultos') {
      final allowed = await _pedirPin();
      if (!allowed) return;
    }

    setState(() {
      loading = true;
      selectedCategoryId = catId;
      _searchController.clear();
    });

    if (catId == 'favorites') {
      final res = await http.get(
          Uri.parse(
              '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_streams'),
          headers: headers);
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;
        List<dynamic> favMovies = data
            .where((m) => favoriteIds.contains(m['stream_id'].toString()))
            .toList();
        setState(() {
          movies = favMovies;
          filteredMovies = favMovies;
          loading = false;
        });
      }
      return;
    }

    if (_cacheMovies.containsKey(catId)) {
      setState(() {
        movies = _cacheMovies[catId]!;
        filteredMovies = movies;
        loading = false;
      });
      return;
    }

    if (catId == 'adultos') {
      final res = await http.get(
          Uri.parse(
              '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_streams'),
          headers: headers);
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;
        List<dynamic> adultMovies = data
            .where((m) => AdultFilter.isAdult(m['name'].toString()))
            .toList();
        _cacheMovies[catId] = adultMovies;
        setState(() {
          movies = adultMovies;
          filteredMovies = adultMovies;
          loading = false;
        });
      }
      return;
    }

    String url =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_streams';
    if (catId != 'all') url += '&category_id=$catId';

    final res = await http.get(Uri.parse(url), headers: headers);
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeMovies = data
          .where((m) => !AdultFilter.isAdult(m['name'].toString()))
          .toList();
      _cacheMovies[catId] = safeMovies;
      setState(() {
        movies = safeMovies;
        filteredMovies = safeMovies;
        loading = false;
      });
    }
  }

  void _filterMovies(String query) {
    setState(() {
      filteredMovies = query.isEmpty
          ? movies
          : movies
              .where((m) => m['name']
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase()))
              .toList();
    });
  }

  Future<bool> _pedirPin() async {
    final controller = TextEditingController();
    final allowed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        title:
            const Text('Área Restrita', style: TextStyle(color: primaryText)),
        content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            style: const TextStyle(color: primaryText),
            decoration: const InputDecoration(
                labelText: 'Digite o PIN',
                labelStyle: TextStyle(color: secondaryText))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar',
                  style: TextStyle(color: secondaryText))),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: orange),
              onPressed: () async {
                if (await _parental.checkPin(controller.text))
                  Navigator.pop(ctx, true);
                else {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                      content: Text('PIN Incorreto!'),
                      backgroundColor: Colors.red));
                }
              },
              child: const Text('Entrar')),
        ],
      ),
    );
    return allowed ?? false;
  }

  Future<void> _showMovieDetails(Map<String, dynamic> m) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            const Center(child: CircularProgressIndicator(color: orange)));
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_vod_info&vod_id=${m['stream_id']}'),
        headers: headers);
    final List<dynamic> suggestions = movies
        .where((item) => item['stream_id'] != m['stream_id'])
        .take(10)
        .toList();
    Navigator.pop(context);

    String plot = 'Sinopse não disponível.';
    String duration = 'Filme';
    String genre = 'Lançamento';
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      plot = data['info']?['plot'] ?? data['info']?['description'] ?? plot;
      if (data['info']?['duration'] != null)
        duration = data['info']['duration'].toString();
      if (data['info']?['genre'] != null)
        genre = data['info']['genre'].toString().split(',').first;
    }
    if (!mounted) return;

    final isFav = favoriteIds.contains(m['stream_id'].toString());
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => Scaffold(
                  backgroundColor: bg,
                  body: CustomScrollView(slivers: [
                    SliverAppBar(
                        expandedHeight: isMobile ? 360 : 450,
                        pinned: true,
                        backgroundColor: bg,
                        iconTheme: const IconThemeData(color: primaryText),
                        flexibleSpace: FlexibleSpaceBar(
                            background: Stack(fit: StackFit.expand, children: [
                          Image.network(m['stream_icon'] ?? '',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  Container(color: panel)),
                          BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                              child: const DecoratedBox(
                                  decoration:
                                      BoxDecoration(color: Colors.black54))),
                          const DecoratedBox(
                              decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                Colors.transparent,
                                Color(0xFF070503)
                              ],
                                      stops: [
                                0.4,
                                1.0
                              ]))),
                          Positioned(
                              bottom: isMobile ? 20 : 40,
                              left: isMobile ? 12 : 20,
                              right: isMobile ? 12 : 20,
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                            m['stream_icon'] ?? '',
                                            width: isMobile ? 96 : 140,
                                            fit: BoxFit.cover,
                                            cacheWidth: isMobile ? 96 : 140)),
                                    SizedBox(width: isMobile ? 12 : 20),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                    decoration: BoxDecoration(
                                                        color: orange,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(4)),
                                                    child: Text(duration,
                                                        style: const TextStyle(
                                                            color: primaryText,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold))),
                                                Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                    decoration: BoxDecoration(
                                                        color: secondaryText
                                                            .withOpacity(0.3),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(4)),
                                                    child: Text(genre,
                                                        style: const TextStyle(
                                                            color: primaryText,
                                                            fontSize: 12))),
                                              ]),
                                          const SizedBox(height: 12),
                                          Text(m['name'] ?? '',
                                              style: TextStyle(
                                                  color: primaryText,
                                                  fontSize: isMobile ? 20 : 32,
                                                  fontWeight: FontWeight.bold),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 12),
                                          Text(plot,
                                              maxLines: isMobile ? 2 : 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  color: secondaryText,
                                                  fontSize: 14)),
                                          const SizedBox(height: 20),
                                          Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                ElevatedButton.icon(
                                                    style: ElevatedButton.styleFrom(
                                                        backgroundColor: orange,
                                                        foregroundColor:
                                                            primaryText,
                                                        padding: EdgeInsets.symmetric(
                                                            horizontal: isMobile
                                                                ? 16
                                                                : 24,
                                                            vertical: isMobile
                                                                ? 10
                                                                : 12),
                                                        shape: RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8))),
                                                    icon: const Icon(
                                                        Icons.play_arrow),
                                                    label: Text('Assistir',
                                                        style: TextStyle(
                                                            fontSize: isMobile
                                                                ? 14
                                                                : 16)),
                                                    onPressed: () {
                                                      Navigator.pop(context);
                                                      final ext =
                                                          m['container_extension'] ??
                                                              'mp4';
                                                      final url =
                                                          '${widget.server}/movie/${widget.username}/${widget.password}/${m['stream_id']}.$ext';
                                                      Navigator.push(
                                                          context,
                                                          MaterialPageRoute(
                                                              builder: (_) => PlayerScreen(
                                                                  channelName:
                                                                      m['name'],
                                                                  server: widget
                                                                      .server,
                                                                  username: widget
                                                                      .username,
                                                                  password: widget
                                                                      .password,
                                                                  streamId: m[
                                                                          'stream_id']
                                                                      .toString(),
                                                                  directUrl:
                                                                      url,
                                                                  isLive:
                                                                      false)));
                                                    }),
                                                IconButton(
                                                    style: IconButton.styleFrom(
                                                        backgroundColor:
                                                            secondaryText
                                                                .withOpacity(
                                                                    0.3),
                                                        padding: EdgeInsets.all(
                                                            isMobile ? 8 : 12)),
                                                    icon: Icon(
                                                        isFav
                                                            ? Icons.favorite
                                                            : Icons
                                                                .favorite_border,
                                                        color: isFav
                                                            ? Colors.red
                                                            : primaryText,
                                                        size:
                                                            isMobile ? 24 : 28),
                                                    onPressed: () async {
                                                      await _toggleFavorite(
                                                          m['stream_id']
                                                              .toString());
                                                      if (mounted)
                                                        setState(() {});
                                                      Navigator.pop(context);
                                                      _showMovieDetails(m);
                                                    }),
                                              ])
                                        ])),
                                  ])),
                        ]))),
                    SliverToBoxAdapter(
                        child: Padding(
                            padding: const EdgeInsets.only(top: 20, bottom: 40),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 20.0),
                                      child: Text('Mais como este',
                                          style: TextStyle(
                                              color: primaryText,
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold))),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                      height: 220,
                                      child: ListView.builder(
                                          scrollDirection: Axis.horizontal,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12),
                                          itemCount: suggestions.length,
                                          itemBuilder: (ctx, i) {
                                            final sug = suggestions[i];
                                            return GestureDetector(
                                                onTap: () =>
                                                    _showMovieDetails(sug),
                                                child: Container(
                                                    width: 140,
                                                    margin: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8),
                                                    child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Expanded(
                                                              child: ClipRRect(
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              8),
                                                                  child: Image.network(
                                                                      sug['stream_icon'] ??
                                                                          '',
                                                                      fit: BoxFit
                                                                          .cover,
                                                                      width: double
                                                                          .infinity,
                                                                      cacheWidth:
                                                                          140,
                                                                      errorBuilder: (_, __, ___) => Container(
                                                                          color:
                                                                              elevated,
                                                                          child:
                                                                              const Icon(Icons.movie, color: disabledText))))),
                                                          const SizedBox(
                                                              height: 8),
                                                          Text(
                                                              sug['name'] ?? '',
                                                              maxLines: 2,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize:
                                                                      12)),
                                                        ])));
                                          })),
                                ]))),
                  ]),
                )));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _filterMovies,
              style: const TextStyle(color: primaryText),
              decoration: InputDecoration(
                hintText: 'Buscar em filmes...',
                hintStyle: const TextStyle(color: disabledText),
                prefixIcon: const Icon(Icons.search, color: secondaryText),
                filled: true,
                fillColor: panel,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (ctx, i) {
                final cat = categories[i];
                bool isSelected =
                    selectedCategoryId == cat['category_id'].toString();
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat['category_name'],
                        style: TextStyle(
                            color: isSelected ? primaryText : secondaryText,
                            fontSize: 12)),
                    selected: isSelected,
                    selectedColor: orange,
                    backgroundColor: panel,
                    showCheckmark: false,
                    side: BorderSide(color: isSelected ? orange : border),
                    onSelected: (_) =>
                        _loadMovies(cat['category_id'].toString()),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: orange))
                : filteredMovies.isEmpty
                    ? const Center(
                        child: Text('Nenhum filme encontrado.',
                            style: TextStyle(color: secondaryText)))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent:
                              MediaQuery.of(context).size.width < 800
                                  ? 110
                                  : 160,
                          childAspectRatio: 0.60,
                          crossAxisSpacing:
                              MediaQuery.of(context).size.width < 800 ? 8 : 12,
                          mainAxisSpacing:
                              MediaQuery.of(context).size.width < 800 ? 12 : 16,
                        ),
                        itemCount: filteredMovies.length,
                        itemBuilder: (ctx, i) {
                          final m = filteredMovies[i];
                          return InkWell(
                            onTap: () => _showMovieDetails(m),
                            borderRadius: BorderRadius.circular(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      m['stream_icon'] ?? '',
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      cacheWidth:
                                          MediaQuery.of(context).size.width <
                                                  800
                                              ? 110
                                              : 160,
                                      errorBuilder: (_, __, ___) => Container(
                                          color: elevated,
                                          child: const Icon(Icons.movie,
                                              color: disabledText)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(m['name'] ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: primaryText,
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
    );
  }
}
