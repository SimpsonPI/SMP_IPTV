import 'package:iptv_player/features/live_tv/widgets/category_drawer.dart';
import 'package:iptv_player/features/live_tv/widgets/category_sidebar.dart';
import 'package:iptv_player/features/live_tv/widgets/channel_list.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';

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

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadCategories();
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
          .where((cat) => !AdultFilter.isAdult(cat['category_name'].toString()))
          .toList();

      setState(() {
        categories = [
          {'category_id': 'all', 'category_name': 'Todos'},
          {'category_id': 'favorites', 'category_name': 'Ã¢Â­Â Favoritos'},
          ...safeCats,
          {'category_id': 'adultos', 'category_name': 'Ã°Å¸â€Å¾ Adultos'}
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
                AdultFilter.isAdult(c['name'].toString()))
            .toList();
      } else if (catId == 'favorites') {
        listToShow = data
            .where((c) => favoriteIds.contains(c['stream_id'].toString()))
            .toList();
      } else {
        listToShow = data
            .where((c) =>
                c['is_adult']?.toString() != '1' &&
                !AdultFilter.isAdult(c['name'].toString()))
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
        title: const Text('ÃƒÂrea Restrita',
            style: TextStyle(color: Colors.white)),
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
    return ChannelList(
      channels: filteredChannels.cast<Map<String, dynamic>>(),
      favoriteIds: favoriteIds,
      loading: loadingChannels,
      searchController: _searchController,
      onFilterChanged: _filterChannels,
      onChannelTap: _selectChannel,
      onToggleFavorite: (streamId) async {
        await FavoritesService.toggleFavorite('live', streamId);
        await _loadFavorites();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // DETECÃƒâ€¡ÃƒÆ’O ROBUSTA DE MOBILE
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
        drawer: CategoryDrawer(
          categories: categories,
          selectedCategoryId: selectedCategoryId,
          loading: loadingCategories,
          onSelect: _selectCategory,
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
          CategorySidebar(
            categories: categories,
            selectedCategoryId: selectedCategoryId,
            loading: loadingCategories,
            onSelect: _selectCategory,
          ),
          Expanded(child: _buildChannelList()),
        ],
      ),
    );
  }
}
