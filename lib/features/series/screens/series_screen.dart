import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/core/storage/favorites_service.dart'; // IMPORT DOS FAVORITOS
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

class SeriesScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;

  static void clearCache() {
    _SeriesScreenState._cacheCategories = [];
    _SeriesScreenState._cacheSeries = {};
  }

  const SeriesScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  static List<dynamic> _cacheCategories = [];
  static Map<String, List<dynamic>> _cacheSeries = {};

  List<dynamic> categories = [];
  List<dynamic> seriesList = [];
  List<dynamic> filteredSeries = [];
  List<String> favoriteIds = []; // LISTA DE FAVORITOS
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
  Map<String, String> get headers => {
        'User-Agent': 'Mozilla/5.0',
        'Referer': widget.server,
        'Origin': widget.server,
      };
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
    _loadFavorites();
  }

  Future<void> _loadCategories() async {
    if (_cacheCategories.isNotEmpty) {
      setState(() {
        categories = _cacheCategories;
        loading = false;
      });
      _loadSeries('all');
      return;
    }

    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_categories'),
        headers: headers);
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeCats = data
          .where((cat) => !AdultFilter.isAdult(cat['category_name'].toString()))
          .toList();

      _cacheCategories = [
        {'category_id': 'all', 'category_name': 'Todos'},
        {
          'category_id': 'favorites',
          'category_name': 'Favoritos'
        }, // ABA DE FAVORITOS
        ...safeCats,
        {'category_id': 'adultos', 'category_name': 'Adultos'}
      ];

      setState(() {
        categories = _cacheCategories;
        loading = false;
      });
      _loadSeries('all');
    }
  }

  Future<void> _loadSeries(String catId) async {
    if (catId == 'adultos') {
      final allowed = await _pedirPin();
      if (!allowed) return;
    }

    setState(() {
      loading = true;
      selectedCategoryId = catId;
      _searchController.clear();
    });

    // SE FOR FAVORITOS, PEGA TODAS AS SÉRIES E FILTRA
    if (catId == 'favorites') {
      final res = await http.get(
          Uri.parse(
              '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series'),
          headers: headers);
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;
        List<dynamic> favSeries = data
            .where((s) => favoriteIds.contains(s['series_id'].toString()))
            .toList();
        setState(() {
          seriesList = favSeries;
          filteredSeries = favSeries;
          loading = false;
        });
      }
      return;
    }

    if (_cacheSeries.containsKey(catId)) {
      setState(() {
        seriesList = _cacheSeries[catId]!;
        filteredSeries = seriesList;
        loading = false;
      });
      return;
    }

    if (catId == 'adultos') {
      final res = await http.get(
          Uri.parse(
              '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series'),
          headers: headers);
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;
        List<dynamic> adultSeries = data
            .where((s) => AdultFilter.isAdult(s['name'].toString()))
            .toList();
        _cacheSeries[catId] = adultSeries;
        setState(() {
          seriesList = adultSeries;
          filteredSeries = adultSeries;
          loading = false;
        });
      }
      return;
    }

    String url =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series';
    if (catId != 'all') url += '&category_id=$catId';

    final res = await http.get(Uri.parse(url), headers: headers);
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeSeries = data
          .where((s) => !AdultFilter.isAdult(s['name'].toString()))
          .toList();
      _cacheSeries[catId] = safeSeries;
      setState(() {
        seriesList = safeSeries;
        filteredSeries = safeSeries;
        loading = false;
      });
    }
  }

  void _filterSeries(String query) {
    setState(() {
      filteredSeries = query.isEmpty
          ? seriesList
          : seriesList
              .where((s) => s['name']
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
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                foregroundColor: Colors.white,
              ),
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
              child: const Text(
                'Entrar',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              )),
        ],
      ),
    );
    return allowed ?? false;
  }

  Future<void> _showSeriesDetails(Map<String, dynamic> s) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            const Center(child: CircularProgressIndicator(color: orange)));
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_series_info&series_id=${s['series_id']}'),
        headers: headers);
    final List<dynamic> suggestions = seriesList
        .where((item) => item['series_id'] != s['series_id'])
        .take(10)
        .toList();
    Navigator.pop(context);

    if (res.statusCode != 200) return;
    final data = json.decode(res.body);

    final episodes = data['episodes'] as Map<String, dynamic>? ?? {};
    String plot = data['info']?['plot'] ??
        data['info']?['description'] ??
        'Sinopse não disponível.';
    String genre = data['info']?['genre'] != null
        ? data['info']['genre'].toString().split(',').first
        : 'Série';
    String duration = data['info']?['duration'] != null
        ? data['info']['duration'].toString()
        : 'Temporadas';
    if (!mounted) return;

    final isFav = favoriteIds.contains(s['series_id'].toString());
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    var plotExpanded = false;
    void openEpisodes() => _mostrarEpisodios(context, episodes);
    Future<void> toggleSeriesFavorite() async {
      await _toggleFavorite(s['series_id'].toString());
      if (mounted) setState(() {});
      Navigator.pop(context);
      _showSeriesDetails(s);
    }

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
                          Image.network(s['cover'] ?? '',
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
                                        child: Image.network(s['cover'] ?? '',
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
                                          Text(s['name'] ?? '',
                                              style: TextStyle(
                                                  color: primaryText,
                                                  fontSize: isMobile ? 20 : 32,
                                                  fontWeight: FontWeight.bold),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 12),
                                          StatefulBuilder(
                                            builder: (context, setPlotState) {
                                              return GestureDetector(
                                                onTap: () => setPlotState(() =>
                                                    plotExpanded =
                                                        !plotExpanded),
                                                child: RichText(
                                                  maxLines: plotExpanded
                                                      ? null
                                                      : (isMobile ? 2 : 3),
                                                  overflow: plotExpanded
                                                      ? TextOverflow.visible
                                                      : TextOverflow.ellipsis,
                                                  text: TextSpan(
                                                    style: const TextStyle(
                                                        color: Colors.grey,
                                                        fontSize: 14),
                                                    children: [
                                                      TextSpan(text: plot),
                                                      if (plot.length > 120)
                                                        TextSpan(
                                                          text: plotExpanded
                                                              ? '  (menos)'
                                                              : '  (mais...)',
                                                          style:
                                                              const TextStyle(
                                                            color: Colors
                                                                .deepOrange,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 20),
                                          Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                TvFocusable(
                                                  onTap: openEpisodes,
                                                  autofocus: true,
                                                  child: ElevatedButton.icon(
                                                    style: ElevatedButton.styleFrom(
                                                        backgroundColor: orange,
                                                        foregroundColor:
                                                            primaryText,
                                                        padding: EdgeInsets
                                                            .symmetric(
                                                                horizontal:
                                                                    isMobile
                                                                        ? 16
                                                                        : 24,
                                                                vertical:
                                                                    isMobile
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
                                                    onPressed: openEpisodes,
                                                  ),
                                                ),
                                                // BOTÃO DE FAVORITO NA TELA DE DETALHES
                                                TvFocusable(
                                                  onTap: toggleSeriesFavorite,
                                                  child: IconButton(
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
                                                    onPressed:
                                                        toggleSeriesFavorite,
                                                  ),
                                                ),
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
                                            Future<void> openSuggestion() =>
                                                _showSeriesDetails(sug);
                                            return TvFocusable(
                                              onTap: openSuggestion,
                                              child: GestureDetector(
                                                onTap: openSuggestion,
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
                                                                      sug['cover'] ??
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
                                                                              const Icon(Icons.tv, color: disabledText))))),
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
                                                        ])),
                                              ),
                                            );
                                          })),
                                ]))),
                  ]),
                )));
  }

  void _mostrarEpisodios(BuildContext context, Map<String, dynamic> episodes) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: panel,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (ctx) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            builder: (_, controller) =>
                ListView(controller: controller, children: [
                  const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('Temporadas e Episódios',
                          style: TextStyle(
                              color: primaryText,
                              fontSize: 20,
                              fontWeight: FontWeight.bold))),
                  ...episodes.keys.map((season) {
                    final eps = episodes[season] as List;
                    return ExpansionTile(
                        title: Text('Temporada $season',
                            style: TextStyle(
                                color: orange, fontWeight: FontWeight.bold)),
                        children: eps.map((ep) {
                          void playEpisode() {
                            Navigator.pop(ctx);
                            final ext = ep['container_extension'] ?? 'mp4';
                            final url =
                                '${widget.server}/series/${widget.username}/${widget.password}/${ep['id']}.$ext';
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlayerScreen(
                                  channelName: ep['title'] ?? '',
                                  server: widget.server,
                                  username: widget.username,
                                  password: widget.password,
                                  streamId: ep['id'].toString(),
                                  directUrl: url,
                                  isLive: false,
                                ),
                              ),
                            );
                          }

                          return TvFocusable(
                            onTap: playEpisode,
                            child: ListTile(
                              title: Text(ep['title'] ?? 'Episódio',
                                  style: const TextStyle(color: primaryText)),
                              subtitle: Text('EP ${ep['episode_num']}',
                                  style: const TextStyle(color: secondaryText)),
                              trailing: const Icon(Icons.play_circle_fill,
                                  color: Colors.green),
                              onTap: playEpisode,
                            ),
                          );
                        }).toList());
                  }).toList(),
                ])));
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: OverscanPadding(
          child: Column(
            children: [
              // BARRA DE PESQUISA
              Padding(
                padding: EdgeInsets.fromLTRB(16, isMobile ? 20 : 16, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filterSeries,
                  style: const TextStyle(color: primaryText),
                  decoration: InputDecoration(
                    hintText: 'Buscar em séries...',
                    hintStyle: const TextStyle(color: disabledText),
                    prefixIcon: const Icon(Icons.search, color: secondaryText),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    filled: true,
                    fillColor: panel,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // CATEGORIAS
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
                    Future<void> selectCategory() =>
                        _loadSeries(cat['category_id'].toString());
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TvFocusable(
                        onTap: selectCategory,
                        child: ChoiceChip(
                          label: Text(
                            cat['category_name'],
                            style: TextStyle(
                              color: isSelected ? primaryText : secondaryText,
                              fontSize: 12,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: orange,
                          backgroundColor: panel,
                          showCheckmark: false,
                          side: BorderSide(color: isSelected ? orange : border),
                          onSelected: (_) => selectCategory(),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 8),

              // GRID DE SÉRIES
              Expanded(
                child: loading
                    ? Center(child: CircularProgressIndicator(color: orange))
                    : filteredSeries.isEmpty
                        ? const Center(
                            child: Text(
                              'Nenhuma série encontrada.',
                              style: TextStyle(color: secondaryText),
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            // SEM O 'CONST' AQUI E COM O MEDIAQUERY
                            gridDelegate:
                                SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent:
                                  MediaQuery.of(context).size.width < 800
                                      ? 110
                                      : 160,
                              childAspectRatio: 0.60,
                              crossAxisSpacing:
                                  MediaQuery.of(context).size.width < 800
                                      ? 8
                                      : 12,
                              mainAxisSpacing:
                                  MediaQuery.of(context).size.width < 800
                                      ? 12
                                      : 16,
                            ),
                            itemCount: filteredSeries.length,
                            itemBuilder: (ctx, i) {
                              final s = filteredSeries[i];
                              Future<void> openDetails() =>
                                  _showSeriesDetails(s);
                              return TvFocusable(
                                onTap: openDetails,
                                child: InkWell(
                                  onTap: openDetails,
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
                                            s['cover'] ?? '',
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            cacheWidth: MediaQuery.of(context)
                                                        .size
                                                        .width <
                                                    800
                                                ? 110
                                                : 160,
                                            errorBuilder: (_, __, ___) =>
                                                Container(
                                              color: elevated,
                                              child: const Icon(Icons.tv,
                                                  color: disabledText),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        s['name'] ?? '',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: primaryText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
