import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/core/storage/favorites_service.dart';

class LiveTvScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const LiveTvScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  List<dynamic> categories = [];
  List<dynamic> channels = [];
  List<dynamic> filteredChannels = [];
  List<String> favoriteIds = [];

  String selectedCategoryId = 'all';
  bool loadingCategories = true;
  bool loadingChannels = false;
  final TextEditingController _searchController = TextEditingController();
  final ParentalControlService _parental = ParentalControlService();

  final Color bgColor = const Color(0xFF121212);
  final Color panelColor = const Color(0xFF1E1E1E);
  final Color orangeColor = Colors.deepOrange;

  final List<String> adultKeywords = [
    'adulto',
    'xxx',
    'porn',
    'sex',
    'sexy',
    '18+',
    'erotic',
    'brazzers',
    'playboy',
    'for man',
    'redtraffic',
    'blowjob',
    'milf',
    'hentai',
    'shemale',
    'fetish',
    'bdsm',
    'hardcore',
    'onlyfans',
    'sextreme',
    'venus'
  ];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadCategories();
  }

  bool _isAdultContent(String text) {
    final lower = text.toLowerCase();
    return adultKeywords.any((k) => lower.contains(k));
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites('live');
    if (mounted) setState(() => favoriteIds = favs);
  }

  Future<void> _loadCategories() async {
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeCats = data
          .where((cat) => !_isAdultContent(cat['category_name'].toString()))
          .toList();

      setState(() {
        categories = [
          {'category_id': 'all', 'category_name': 'Todos'},
          {'category_id': 'favorites', 'category_name': '⭐ Favoritos'},
          ...safeCats,
          {'category_id': 'adultos', 'category_name': '🔞 Adultos'}
        ];
        loadingCategories = false;
      });
      _selectCategory('all');
    }
  }

  Future<void> _selectCategory(String catId) async {
    if (catId == 'adultos') {
      final allowed = await _pedirPin();
      if (!allowed) return;
    }

    setState(() {
      selectedCategoryId = catId;
      loadingChannels = true;
      _searchController.clear();
    });

    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all' && catId != 'adultos' && catId != 'favorites')
      urlStr += '&category_id=$catId';

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> listToShow = [];

      if (catId == 'adultos') {
        listToShow = data
            .where((c) =>
                c['is_adult']?.toString() == '1' ||
                _isAdultContent(c['name'].toString()))
            .toList();
      } else if (catId == 'favorites') {
        listToShow = data
            .where((c) => favoriteIds.contains(c['stream_id'].toString()))
            .toList();
      } else {
        listToShow = data
            .where((c) =>
                c['is_adult']?.toString() != '1' &&
                !_isAdultContent(c['name'].toString()))
            .toList();
      }

      listToShow.sort((a, b) => a['name']
          .toString()
          .toLowerCase()
          .compareTo(b['name'].toString().toLowerCase()));
      setState(() {
        channels = listToShow;
        filteredChannels = listToShow;
        loadingChannels = false;
      });
    }
  }

  Future<bool> _pedirPin() async {
    final controller = TextEditingController();
    final allowed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: panelColor,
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
              labelStyle: TextStyle(color: Colors.deepOrange)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child:
                  const Text('Cancelar', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: orangeColor),
            onPressed: () async {
              if (await _parental.checkPin(controller.text)) {
                Navigator.pop(ctx, true);
              } else {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                    content: Text('PIN Incorreto!'),
                    backgroundColor: Colors.red));
              }
            },
            child: const Text('Entrar'),
          ),
        ],
      ),
    );
    return allowed ?? false;
  }

  Future<void> _selectChannel(Map<String, dynamic> channel, int index) async {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PlayerScreen(
                  channelName: channel['name'] ?? '',
                  server: widget.server,
                  username: widget.username,
                  password: widget.password,
                  streamId: channel['stream_id'].toString(),
                  isLive: true,
                  playlist: filteredChannels,
                  initialIndex: index,
                )));
  }

  void _filterChannels(String query) {
    setState(() {
      filteredChannels = query.isEmpty
          ? channels
          : channels
              .where((c) => c['name']
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase()))
              .toList();
    });
  }

  Widget _buildChannelList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: _searchController,
            onChanged: _filterChannels,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Pesquisar canal...',
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              filled: true,
              fillColor: const Color(0xFF2A2A2A),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        Expanded(
          child: loadingChannels
              ? Center(child: CircularProgressIndicator(color: orangeColor))
              : ListView.builder(
                  itemCount: filteredChannels.length,
                  itemBuilder: (ctx, i) {
                    final ch = filteredChannels[i];
                    final isFav =
                        favoriteIds.contains(ch['stream_id'].toString());
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      leading: SizedBox(
                        width: 45,
                        height: 45,
                        child: Image.network(ch['stream_icon'] ?? '',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.tv, color: Colors.grey)),
                      ),
                      title: Text(
                        ch['name'] ?? '',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: Icon(isFav ? Icons.star : Icons.star_border,
                            color: isFav ? Colors.amber : Colors.grey,
                            size: 22),
                        onPressed: () async {
                          await FavoritesService.toggleFavorite(
                              'live', ch['stream_id'].toString());
                          _loadFavorites();
                        },
                      ),
                      onTap: () => _selectChannel(ch, i),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // DETECÇÃO ROBUSTA DE MOBILE
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < 700 || size.shortestSide < 600;

    if (isMobile) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: panelColor,
          iconTheme: const IconThemeData(color: Colors.deepOrange),
          title: const Text('TV AO VIVO',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        drawer: Drawer(
          backgroundColor: panelColor,
          child: SafeArea(
            child: loadingCategories
                ? Center(child: CircularProgressIndicator(color: orangeColor))
                : ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) {
                      final cat = categories[i];
                      final isSel = selectedCategoryId == cat['category_id'];
                      return ListTile(
                        title: Text(cat['category_name'] ?? '',
                            style: TextStyle(
                                color: isSel ? orangeColor : Colors.grey[300])),
                        selected: isSel,
                        selectedTileColor: orangeColor.withOpacity(0.15),
                        onTap: () {
                          Navigator.pop(ctx);
                          _selectCategory(cat['category_id'].toString());
                        },
                      );
                    }),
          ),
        ),
        body: _buildChannelList(),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: panelColor,
        iconTheme: const IconThemeData(color: Colors.deepOrange),
        title: const Text('TV AO VIVO',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Row(
        children: [
          Container(
            width: 220,
            color: panelColor,
            child: loadingCategories
                ? Center(child: CircularProgressIndicator(color: orangeColor))
                : ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) {
                      final cat = categories[i];
                      final isSel = selectedCategoryId == cat['category_id'];
                      return ListTile(
                        title: Text(cat['category_name'] ?? '',
                            style: TextStyle(
                                color: isSel ? orangeColor : Colors.grey[400],
                                fontSize: 13)),
                        selected: isSel,
                        selectedTileColor: orangeColor.withOpacity(0.15),
                        onTap: () =>
                            _selectCategory(cat['category_id'].toString()),
                      );
                    }),
          ),
          Expanded(child: _buildChannelList()),
        ],
      ),
    );
  }
}
