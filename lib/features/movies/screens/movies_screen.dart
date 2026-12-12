import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/core/storage/favorites_service.dart'; // IMPORT DOS FAVORITOS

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
  List<String> favoriteIds = []; // LISTA DE FAVORITOS
  bool loading = true;
  String selectedCategoryId = 'all';
  final TextEditingController _searchController = TextEditingController();
  final ParentalControlService _parental = ParentalControlService();

  final Color orange = Colors.deepOrange;
  final Color bg = const Color(0xFF121212);
  final Color panel = const Color(0xFF1E1E1E);
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};
  final List<String> adultKeywords = [
    'adulto',
    'xxx',
    'porn',
    'sex',
    'sexy',
    '18+',
    '18 ',
    'erotic',
    'brazzers',
    'playboy',
    'hot',
    'for man',
    'redtraffic',
    'anal',
    'ass',
    'blowjob',
    'blonde',
    'brunette',
    'milf',
    'hentai',
    'gay'
  ];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadCategories();
  }

  bool _isAdultContent(String text) =>
      adultKeywords.any((keyword) => text.toLowerCase().contains(keyword));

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
          .where((cat) => !_isAdultContent(cat['category_name'].toString()))
          .toList();

      _cacheCategories = [
        {'category_id': 'all', 'category_name': 'Todos'},
        {
          'category_id': 'favorites',
          'category_name': '⭐ Favoritos'
        }, // ABA DE FAVORITOS
        ...safeCats,
        {'category_id': 'adultos', 'category_name': '🔞 Adultos'}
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

    // SE FOR FAVORITOS, PEGA TODOS OS FILMES E FILTRA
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
        List<dynamic> adultMovies =
            data.where((m) => _isAdultContent(m['name'].toString())).toList();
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
      List<dynamic> safeMovies =
          data.where((m) => !_isAdultContent(m['name'].toString())).toList();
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
            const Text('Área Restrita', style: TextStyle(color: Colors.white)),
        content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
                labelText: 'Digite o PIN',
                labelStyle: TextStyle(color: Colors.deepOrange))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child:
                  const Text('Cancelar', style: TextStyle(color: Colors.grey))),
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
        builder: (_) => const Center(
            child: CircularProgressIndicator(color: Colors.deepOrange)));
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

    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => Scaffold(
                  backgroundColor: bg,
                  body: CustomScrollView(slivers: [
                    SliverAppBar(
                        expandedHeight: 450,
                        pinned: true,
                        backgroundColor: bg,
                        iconTheme: const IconThemeData(color: Colors.white),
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
                                Color(0xFF121212)
                              ],
                                      stops: [
                                0.4,
                                1.0
                              ]))),
                          Positioned(
                              bottom: 40,
                              left: 20,
                              right: 20,
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                            m['stream_icon'] ?? '',
                                            width: 140,
                                            fit: BoxFit.cover,
                                            cacheWidth: 140)),
                                    const SizedBox(width: 20),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Row(children: [
                                            Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                    color: Colors.deepOrange,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4)),
                                                child: Text(duration,
                                                    style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.bold))),
                                            const SizedBox(width: 8),
                                            Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                    color: Colors.grey
                                                        .withOpacity(0.3),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4)),
                                                child: Text(genre,
                                                    style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 12))),
                                          ]),
                                          const SizedBox(height: 12),
                                          Text(m['name'] ?? '',
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 32,
                                                  fontWeight: FontWeight.bold),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 12),
                                          Text(plot,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 14)),
                                          const SizedBox(height: 20),
                                          Row(children: [
                                            ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        Colors.deepOrange,
                                                    foregroundColor:
                                                        Colors.white,
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 24,
                                                        vertical: 12),
                                                    shape:
                                                        RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8))),
                                                icon: const Icon(
                                                    Icons.play_arrow),
                                                label: const Text('Assistir',
                                                    style: TextStyle(
                                                        fontSize: 16)),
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
                                                              server:
                                                                  widget.server,
                                                              username: widget
                                                                  .username,
                                                              password: widget
                                                                  .password,
                                                              streamId:
                                                                  m['stream_id']
                                                                      .toString(),
                                                              directUrl: url,
                                                              isLive: false)));
                                                }),
                                            const SizedBox(width: 12),
                                            // BOTÃO DE FAVORITO NA TELA DE DETALHES
                                            IconButton(
                                                style: IconButton.styleFrom(
                                                    backgroundColor: Colors.grey
                                                        .withOpacity(0.3),
                                                    padding:
                                                        const EdgeInsets.all(
                                                            12)),
                                                icon: Icon(
                                                    isFav
                                                        ? Icons.favorite
                                                        : Icons.favorite_border,
                                                    color: isFav
                                                        ? Colors.red
                                                        : Colors.white,
                                                    size: 28),
                                                onPressed: () async {
                                                  await _toggleFavorite(
                                                      m['stream_id']
                                                          .toString());
                                                  if (mounted)
                                                    setState(
                                                        () {}); // Atualiza a tela para mudar o coração
                                                  Navigator.pop(
                                                      context); // Fecha e reabre para atualizar o estado visual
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
                                              color: Colors.white,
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
                                                                      errorBuilder: (_,
                                                                              __,
                                                                              ___) =>
                                                                          Container(
                                                                              color: panel,
                                                                              child: const Icon(Icons.movie, color: Colors.grey))))),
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
      body: Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
                        borderSide: BorderSide.none)))),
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
                                  color:
                                      isSelected ? Colors.white : Colors.grey,
                                  fontSize: 12)),
                          selected: isSelected,
                          selectedColor: orange,
                          backgroundColor: panel,
                          showCheckmark: false,
                          side: BorderSide(
                              color: isSelected ? orange : Colors.white12),
                          onSelected: (_) =>
                              _loadMovies(cat['category_id'].toString())));
                })),
        const SizedBox(height: 8),
        Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: orange))
                : filteredMovies.isEmpty
                    ? const Center(
                        child: Text('Nenhum filme encontrado.',
                            style: TextStyle(color: Colors.grey)))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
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
                              onTap: () => _showMovieDetails(m),
                              borderRadius: BorderRadius.circular(8),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: Image.network(
                                                m['stream_icon'] ?? '',
                                                fit: BoxFit.cover,
                                                width: double.infinity,
                                                cacheWidth: 160,
                                                errorBuilder: (_, __, ___) =>
                                                    Container(
                                                        color: panel,
                                                        child: const Icon(
                                                            Icons.movie,
                                                            color: Colors
                                                                .grey))))),
                                    const SizedBox(height: 8),
                                    Text(m['name'] ?? '',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold)),
                                  ]));
                        },
                      )),
      ]),
    );
  }
}
