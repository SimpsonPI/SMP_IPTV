import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

class EpgScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const EpgScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<EpgScreen> createState() => _EpgScreenState();
}

class _EpgScreenState extends State<EpgScreen> {
  List<dynamic> categories = [];
  List<dynamic> channels = [];
  List<dynamic> filteredChannels = [];

  bool loading = true;
  String selectedCategoryId = 'all';

  final EpgXmlRepository _epgXmlRepo = EpgXmlRepository();
  bool _xmlEpgReady = false;

  final Color orangeColor = Colors.deepOrange;
  final Color bgColor = const Color(0xFF121212);
  final Color panelColor = const Color(0xFF1E1E1E);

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
    _initData();
  }

  bool _isAdultContent(String text) {
    final lower = text.toLowerCase();
    return adultKeywords.any((keyword) => lower.contains(keyword));
  }

  Future<void> _initData() async {
    // 1. Carrega o EPG XML em background
    final ok = await _epgXmlRepo.loadEpg();

    // 2. Carrega as categorias
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));

    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeCats = data
          .where((cat) => !_isAdultContent(cat['category_name'].toString()))
          .toList();

      if (!mounted) return;
      setState(() {
        _xmlEpgReady = ok;
        categories = [
          {'category_id': 'all', 'category_name': 'Todos os Canais'},
          ...safeCats
        ];
        loading = false;
      });
      _loadChannels('all');
    }
  }

  Future<void> _loadChannels(String catId) async {
    setState(() {
      selectedCategoryId = catId;
      loading = true;
      channels = [];
      filteredChannels = [];
    });

    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all') urlStr += '&category_id=$catId';

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;

      List<dynamic> safeChannels = data.where((c) {
        bool isAdultFlag = c['is_adult']?.toString() == '1';
        bool isAdultName = _isAdultContent(c['name'].toString());
        return !isAdultFlag && !isAdultName;
      }).toList();

      if (!mounted) return;
      setState(() {
        channels = safeChannels;
        filteredChannels = safeChannels;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: panelColor,
        iconTheme: const IconThemeData(color: Colors.deepOrange),
        title: const Text('GUIA DE PROGRAMAÇÃO',
            style: TextStyle(color: Colors.white)),
        bottom: isMobile
            ? PreferredSize(
                preferredSize: const Size.fromHeight(50),
                child: SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) {
                      bool isSel =
                          selectedCategoryId == categories[i]['category_id'];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                        child: ChoiceChip(
                          label: Text(categories[i]['category_name']),
                          selected: isSel,
                          selectedColor: orangeColor,
                          labelStyle: TextStyle(
                              color: isSel ? Colors.white : Colors.grey),
                          onSelected: (_) => _loadChannels(
                              categories[i]['category_id'].toString()),
                        ),
                      );
                    },
                  ),
                ),
              )
            : null,
      ),
      // No PC, usa menu lateral de categorias
      body: isMobile
          ? _buildMobileGrid()
          : Row(
              children: [
                Container(
                  width: 220,
                  color: panelColor,
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) {
                      bool isSel =
                          selectedCategoryId == categories[i]['category_id'];
                      return ListTile(
                        title: Text(categories[i]['category_name'],
                            style: TextStyle(
                                color: isSel ? orangeColor : Colors.grey)),
                        selected: isSel,
                        selectedTileColor: orangeColor.withOpacity(0.15),
                        onTap: () => _loadChannels(
                            categories[i]['category_id'].toString()),
                      );
                    },
                  ),
                ),
                Expanded(child: _buildDesktopGrid()),
              ],
            ),
    );
  }

  // --- LAYOUT MOBILE (Lista Vertical) ---
  Widget _buildMobileGrid() {
    if (loading)
      return Center(child: CircularProgressIndicator(color: orangeColor));
    return ListView.builder(
      itemCount: filteredChannels.length,
      itemBuilder: (ctx, i) {
        final ch = filteredChannels[i];
        final program = _xmlEpgReady
            ? _epgXmlRepo.getCurrentProgram(
                epgChannelId: ch['epg_channel_id']?.toString(),
                channelName: ch['name']?.toString())
            : null;

        return Card(
          color: panelColor,
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: ListTile(
            leading: Image.network(ch['stream_icon'] ?? '',
                width: 40,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.tv, color: Colors.grey)),
            title: Text(ch['name'] ?? '',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            subtitle: Text(
              program != null
                  ? '${program.startFormatted} - ${program.title}'
                  : 'Sem EPG',
              style: TextStyle(
                  color: program != null ? orangeColor : Colors.grey,
                  fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  // --- LAYOUT DESKTOP (Timeline Horizontal) ---
  Widget _buildDesktopGrid() {
    if (loading)
      return Center(child: CircularProgressIndicator(color: orangeColor));

    return ListView.builder(
      itemCount: filteredChannels.length,
      itemBuilder: (ctx, i) {
        final ch = filteredChannels[i];
        final programs = _xmlEpgReady
            ? _epgXmlRepo.getProgramsForChannel(
                epgChannelId: ch['epg_channel_id']?.toString(),
                channelName: ch['name']?.toString())
            : [];

        return Container(
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.white12))),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Coluna Esquerda (Canal)
              Container(
                width: 180,
                padding: const EdgeInsets.all(8),
                color: panelColor,
                child: Row(
                  children: [
                    Image.network(ch['stream_icon'] ?? '',
                        height: 30,
                        width: 30,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.tv, color: Colors.grey, size: 30)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(ch['name'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11))),
                  ],
                ),
              ),
              // Timeline de Programas
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: programs.isEmpty
                        ? [
                            const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('Sem EPG',
                                    style: TextStyle(color: Colors.grey)))
                          ]
                        : programs
                            .take(10)
                            .map((p) => Container(
                                  // Pega os próximos 10 programas
                                  width: 140, margin: const EdgeInsets.all(4),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                      color: const Color(0xFF2A2A2A),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                          color: orangeColor.withOpacity(0.3))),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(p.startFormatted,
                                          style: TextStyle(
                                              color: orangeColor,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Text(p.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ))
                            .toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
