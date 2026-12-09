import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';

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
  String selectedCategoryId = 'all';
  Map<String, dynamic>? selectedChannel;
  bool loading = true;

  late final Player player = Player();
  late final VideoController controller = VideoController(player);

  final Color bg = const Color(0xFF0F1115);
  final Color panel = const Color(0xFF1E1E24);
  final Color cyan = const Color(0xFF00D2FF);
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
    _loadData();
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  bool _isAdultContent(String text) =>
      adultKeywords.any((k) => text.toLowerCase().contains(k));

  Future<void> _loadData() async {
    setState(() => loading = true);
    final resCats = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (resCats.statusCode == 200) {
      final catData = json.decode(resCats.body) as List;
      setState(() {
        categories = [
          {'category_id': 'all', 'category_name': 'Todos'},
          ...catData
              .where((c) => !_isAdultContent(c['category_name'].toString()))
        ];
      });
    }
    await _loadChannels('all');
  }

  Future<void> _loadChannels(String catId) async {
    setState(() {
      selectedCategoryId = catId;
      loading = true;
      channels = [];
      filteredChannels = [];
    });
    String url =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all') url += '&category_id=$catId';

    final res = await http.get(Uri.parse(url));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safe = data
          .where((c) =>
              c['is_adult']?.toString() != '1' &&
              !_isAdultContent(c['name'].toString()))
          .toList();
      setState(() {
        channels = safe;
        filteredChannels = safe;
        loading = false;
      });
    }
  }

  void _play(Map<String, dynamic> ch) {
    if (MediaQuery.of(context).size.width < 800) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PlayerScreen(
                  channelName: ch['name'] ?? '',
                  server: widget.server,
                  username: widget.username,
                  password: widget.password,
                  streamId: ch['stream_id'].toString())));
    } else {
      setState(() => selectedChannel = ch);
      player.open(Media(
          '${widget.server}/live/${widget.username}/${widget.password}/${ch['stream_id']}.ts'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;
    if (isMobile) return _buildMobile();
    return _buildDesktop();
  }

  // --- LAYOUT MOBILE ---
  Widget _buildMobile() {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: const Text('Live TV',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (ctx, i) {
                final isSel =
                    selectedCategoryId == categories[i]['category_id'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(categories[i]['category_name']),
                    selected: isSel,
                    onSelected: (_) =>
                        _loadChannels(categories[i]['category_id'].toString()),
                    selectedColor: cyan,
                    backgroundColor: panel,
                    labelStyle:
                        TextStyle(color: isSel ? Colors.black : Colors.white),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: cyan))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredChannels.length,
                    itemBuilder: (ctx, i) {
                      final ch = filteredChannels[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                            color: panel,
                            borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Image.network(ch['stream_icon'] ?? '',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.tv,
                                      color: Colors.grey))),
                          title: Text(ch['name'] ?? '',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text('Canal ao vivo',
                              style: TextStyle(color: cyan, fontSize: 12)),
                          trailing:
                              const Icon(Icons.star_border, color: Colors.grey),
                          onTap: () => _play(ch),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- LAYOUT DESKTOP ---
  Widget _buildDesktop() {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
          backgroundColor: panel,
          title:
              const Text('TV AO VIVO', style: TextStyle(color: Colors.white))),
      body: Row(
        children: [
          Container(
            width: 220,
            color: panel,
            child: loading
                ? Center(child: CircularProgressIndicator(color: cyan))
                : ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) {
                      final isSel =
                          selectedCategoryId == categories[i]['category_id'];
                      return ListTile(
                        title: Text(categories[i]['category_name'],
                            style: TextStyle(
                                color: isSel ? cyan : Colors.grey[400])),
                        selected: isSel,
                        selectedTileColor: cyan.withOpacity(0.1),
                        onTap: () => _loadChannels(
                            categories[i]['category_id'].toString()),
                      );
                    },
                  ),
          ),
          Container(
            width: 350,
            decoration: const BoxDecoration(
                border: Border(
                    left: BorderSide(color: Colors.black),
                    right: BorderSide(color: Colors.black))),
            child: loading
                ? Center(child: CircularProgressIndicator(color: cyan))
                : ListView.builder(
                    itemCount: filteredChannels.length,
                    itemBuilder: (ctx, i) {
                      final ch = filteredChannels[i];
                      final isSel =
                          selectedChannel?['stream_id'] == ch['stream_id'];
                      return ListTile(
                        leading: Image.network(ch['stream_icon'] ?? '',
                            width: 40,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.tv, color: Colors.grey)),
                        title: Text(ch['name'] ?? '',
                            style:
                                TextStyle(color: isSel ? cyan : Colors.white)),
                        selected: isSel,
                        selectedTileColor: cyan.withOpacity(0.1),
                        onTap: () => _play(ch),
                      );
                    },
                  ),
          ),
          Expanded(
            child: Container(
              color: Colors.black,
              child: selectedChannel == null
                  ? const Center(
                      child: Text('Selecione um canal',
                          style: TextStyle(color: Colors.grey)))
                  : Video(controller: controller),
            ),
          ),
        ],
      ),
    );
  }
}
