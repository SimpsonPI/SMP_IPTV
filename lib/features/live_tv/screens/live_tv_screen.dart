import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/services/m3u_service.dart';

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
  static List<dynamic> _cacheCategories = [];
  static Map<String, List<dynamic>> _cacheChannels = {};

  List<dynamic> categories = [];
  List<dynamic> channels = [];
  List<dynamic> filteredChannels = [];
  List<dynamic> epgData = [];
  List<String> favoriteIds = [];

  String selectedCategoryId = 'all';
  String loginType = 'xtream';
  Map<String, dynamic>? selectedChannel;
  bool loadingCategories = true;
  bool loadingChannels = false;
  bool loadingEpg = false;

  final TextEditingController _searchController = TextEditingController();
  final ParentalControlService _parental = ParentalControlService();
  final EpgXmlRepository _epgXmlRepo = EpgXmlRepository();

  late final Player player = Player();
  late final VideoController controller = VideoController(player);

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
    'gay',
    'trans',
    'shemale',
    'lesb',
    'fetish',
    'bdsm',
    'hardcore',
    'onlyfans'
  ];

  @override
  void initState() {
    super.initState();
    _loadTypeAndCategories();
    _loadFavorites();
    _epgXmlRepo.loadEpg();
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  bool _isAdultContent(String text) =>
      adultKeywords.any((k) => text.toLowerCase().contains(k));

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites('live');
    if (mounted) setState(() => favoriteIds = favs);
  }

  Future<void> _toggleFavorite(String id) async {
    await FavoritesService.toggleFavorite('live', id);
    _loadFavorites();
  }

  Future<void> _loadTypeAndCategories() async {
    final prefs = await SharedPreferences.getInstance();
    loginType = prefs.getString('login_type') ?? 'xtream';
    final m3uUrl = prefs.getString('m3u_url') ?? '';

    if (_cacheCategories.isNotEmpty) {
      setState(() {
        categories = _cacheCategories;
        loadingCategories = false;
      });
      _selectCategory('all');
      return;
    }

    if (loginType == 'm3u') {
      final allChannels = await M3uService.parseM3u(m3uUrl);
      final Set<String> groups =
          allChannels.map((c) => c['category_name'].toString()).toSet();

      _cacheCategories = [
        {'category_id': 'all', 'category_name': 'Todos'},
        {'category_id': 'favorites', 'category_name': '⭐ Favoritos'},
        ...groups.map((g) => {'category_id': g, 'category_name': g}),
        {'category_id': 'adultos', 'category_name': '🔞 Adultos'}
      ];
      _cacheChannels['all'] = allChannels;

      setState(() {
        categories = _cacheCategories;
        loadingCategories = false;
      });
      _selectCategory('all');
      return;
    }

    // XTREAM
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeCats = data
          .where((cat) => !_isAdultContent(cat['category_name'].toString()))
          .toList();

      _cacheCategories = [
        {'category_id': 'all', 'category_name': 'Todos'},
        {'category_id': 'favorites', 'category_name': '⭐ Favoritos'},
        ...safeCats,
        {'category_id': 'adultos', 'category_name': '🔞 Adultos'}
      ];

      setState(() {
        categories = _cacheCategories;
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

    if (loginType == 'm3u') {
      final all = _cacheChannels['all'] ?? [];
      List<dynamic> listToShow = [];

      if (catId == 'all')
        listToShow = all;
      else if (catId == 'favorites')
        listToShow = all
            .where((c) => favoriteIds.contains(c['stream_id'].toString()))
            .toList();
      else if (catId == 'adultos')
        listToShow =
            all.where((c) => _isAdultContent(c['name'].toString())).toList();
      else
        listToShow = all.where((c) => c['category_name'] == catId).toList();

      setState(() {
        channels = listToShow;
        filteredChannels = listToShow;
        loadingChannels = false;
      });
      return;
    }

    // XTREAM
    if (catId == 'favorites') {
      final res = await http.get(Uri.parse(
          '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams'));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;
        List<dynamic> favChannels = data
            .where((c) => favoriteIds.contains(c['stream_id'].toString()))
            .toList();
        setState(() {
          channels = favChannels;
          filteredChannels = favChannels;
          loadingChannels = false;
        });
      }
      return;
    }

    if (_cacheChannels.containsKey(catId)) {
      setState(() {
        channels = _cacheChannels[catId]!;
        filteredChannels = channels;
        loadingChannels = false;
      });
      return;
    }

    if (catId == 'adultos') {
      final res = await http.get(Uri.parse(
          '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams'));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;
        List<dynamic> adultChannels = data
            .where((c) =>
                c['is_adult']?.toString() == '1' ||
                _isAdultContent(c['name'].toString()))
            .toList();
        _cacheChannels[catId] = adultChannels;
        setState(() {
          channels = adultChannels;
          filteredChannels = adultChannels;
          loadingChannels = false;
        });
      }
      return;
    }

    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all') urlStr += '&category_id=$catId';

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeChannels = data
          .where((c) =>
              c['is_adult']?.toString() != '1' &&
              !_isAdultContent(c['name'].toString()))
          .toList();
      safeChannels.sort((a, b) => a['name']
          .toString()
          .toLowerCase()
          .compareTo(b['name'].toString().toLowerCase()));

      _cacheChannels[catId] = safeChannels;
      setState(() {
        channels = safeChannels;
        filteredChannels = safeChannels;
        loadingChannels = false;
      });
    }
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
                labelStyle: TextStyle(color: Colors.deepOrange))),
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
    final isMobile = MediaQuery.of(context).size.width < 800;

    if (isMobile) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PlayerScreen(
                    channelName: channel['name'] ?? '',
                    server: widget.server,
                    username: widget.username,
                    password: widget.password,
                    streamId: loginType == 'm3u'
                        ? channel['stream_id']
                        : channel['stream_id'].toString(),
                    directUrl: loginType == 'm3u' ? channel['stream_id'] : null,
                    isLive: true,
                    playlist: filteredChannels,
                    initialIndex: index,
                  )));
      return;
    }

    setState(() {
      selectedChannel = channel;
      loadingEpg = true;
      epgData = [];
    });
    final url = loginType == 'm3u'
        ? channel['stream_id']
        : '${widget.server}/live/${widget.username}/${widget.password}/${channel['stream_id']}.ts';
    player.open(Media(url));

    final xmlPrograms = _epgXmlRepo.getProgramsForChannel(
        epgChannelId: channel['epg_channel_id']?.toString(),
        channelName: channel['name']?.toString());
    if (xmlPrograms.isNotEmpty) {
      setState(() {
        epgData = xmlPrograms
            .map((p) => {'title': p.title, 'start': p.startFormatted})
            .toList();
        loadingEpg = false;
      });
    } else {
      setState(() => loadingEpg = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    Widget channelList = Column(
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
                    borderSide: BorderSide.none)),
          ),
        ),
        Expanded(
          child: loadingChannels
              ? Center(child: CircularProgressIndicator(color: orangeColor))
              : ListView.builder(
                  itemCount: filteredChannels.length,
                  itemBuilder: (ctx, i) {
                    final ch = filteredChannels[i];
                    final isSelected =
                        selectedChannel?['stream_id'] == ch['stream_id'];
                    final isFav =
                        favoriteIds.contains(ch['stream_id'].toString());

                    return ListTile(
                      leading: Image.network(ch['stream_icon'] ?? '',
                          width: 40,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.tv, color: Colors.grey),
                          cacheWidth: 100),
                      title: Text(ch['name'] ?? '',
                          style: TextStyle(
                              color: isSelected ? orangeColor : Colors.white,
                              fontSize: 13)),
                      trailing: IconButton(
                        icon: Icon(isFav ? Icons.star : Icons.star_border,
                            color: isFav ? Colors.amber : Colors.grey),
                        onPressed: () =>
                            _toggleFavorite(ch['stream_id'].toString()),
                      ),
                      onTap: () => _selectChannel(ch, i),
                      selected: isSelected,
                      selectedTileColor: orangeColor.withOpacity(0.1),
                    );
                  },
                ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
          backgroundColor: panelColor,
          iconTheme: const IconThemeData(color: Colors.deepOrange),
          title: const Text('TV AO VIVO',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      drawer: isMobile
          ? Drawer(
              backgroundColor: panelColor,
              child: ListView.builder(
                  itemCount: categories.length,
                  itemBuilder: (ctx, i) {
                    final cat = categories[i];
                    final isSel = selectedCategoryId == cat['category_id'];
                    return ListTile(
                        title: Text(cat['category_name'] ?? '',
                            style: TextStyle(
                                color: isSel ? orangeColor : Colors.grey[400])),
                        selected: isSel,
                        selectedTileColor: orangeColor.withOpacity(0.15),
                        onTap: () {
                          Navigator.pop(ctx);
                          _selectCategory(cat['category_id'].toString());
                        });
                  }))
          : null,
      body: isMobile
          ? channelList
          : Row(
              children: [
                Container(
                    width: 220,
                    color: panelColor,
                    child: loadingCategories
                        ? Center(
                            child:
                                CircularProgressIndicator(color: orangeColor))
                        : ListView.builder(
                            itemCount: categories.length,
                            itemBuilder: (ctx, i) {
                              final cat = categories[i];
                              final isSel =
                                  selectedCategoryId == cat['category_id'];
                              return ListTile(
                                  title: Text(cat['category_name'] ?? '',
                                      style: TextStyle(
                                          color: isSel
                                              ? orangeColor
                                              : Colors.grey[400])),
                                  selected: isSel,
                                  selectedTileColor:
                                      orangeColor.withOpacity(0.15),
                                  onTap: () => _selectCategory(
                                      cat['category_id'].toString()));
                            })),
                Container(
                    width: 350,
                    decoration: const BoxDecoration(
                        border: Border(
                            left: BorderSide(color: Colors.black),
                            right: BorderSide(color: Colors.black))),
                    child: channelList),
                Expanded(
                    child: Column(children: [
                  Expanded(
                      flex: 5,
                      child: Container(
                          color: Colors.black,
                          child: selectedChannel == null
                              ? const Center(
                                  child: Text('Selecione um canal',
                                      style: TextStyle(color: Colors.grey)))
                              : Video(controller: controller))),
                  Expanded(
                      flex: 4,
                      child: Container(
                          color: panelColor,
                          padding: const EdgeInsets.all(20),
                          child: selectedChannel == null
                              ? const Center(
                                  child: Text('Nenhum canal selecionado.',
                                      style: TextStyle(color: Colors.grey)))
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                      Text(selectedChannel!['name'] ?? '',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 20),
                                      Text('Programação',
                                          style: TextStyle(
                                              color: orangeColor,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 10),
                                      Expanded(
                                          child: loadingEpg
                                              ? Center(
                                                  child:
                                                      CircularProgressIndicator(
                                                          color: orangeColor))
                                              : epgData.isEmpty
                                                  ? const Center(
                                                      child: Text('Sem EPG.',
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.grey)))
                                                  : ListView.builder(
                                                      itemCount: epgData.length,
                                                      itemBuilder: (ctx, i) => ListTile(
                                                          title: Text(
                                                              epgData[i]
                                                                  ['title'],
                                                              style: const TextStyle(
                                                                  color: Colors
                                                                      .white)),
                                                          subtitle: Text(
                                                              epgData[i]['start'],
                                                              style: TextStyle(color: orangeColor))))),
                                    ]))),
                ])),
              ],
            ),
    );
  }
}
