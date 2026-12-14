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
  final Color bgColor = const Color(0xFF3F1D00);
  final Color panelColor = const Color(0xFF552700);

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
    'onlyfans'
  ];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  bool _isAdultContent(String text) {
    final lower = text.toLowerCase();
    return adultKeywords.any(
        (k) => RegExp(r'\b' + k + r'\b', caseSensitive: false).hasMatch(lower));
  }

  Future<void> _initData() async {
    // 1. Carrega o EPG XML em background (se já tiver cache, é rápido)
    final ok = await _epgXmlRepo.loadEpg(forceRefresh: false);

    // 2. Carrega as categorias e canais para o guia
    final catRes = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (catRes.statusCode == 200) {
      final data = json.decode(catRes.body) as List;
      List<dynamic> safeCats = data
          .where((cat) => !_isAdultContent(cat['category_name'].toString()))
          .toList();
      setState(() {
        _xmlEpgReady = ok;
        categories = safeCats;
      });
      _loadChannels('all');
    }
  }

  Future<void> _loadChannels(String catId) async {
    setState(() {
      selectedCategoryId = catId;
      loading = true;
    });
    String url =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all') url += '&category_id=$catId';

    final res = await http.get(Uri.parse(url));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;

      // Aplica o filtro de adultos
      List<dynamic> safeChannels = data.where((c) {
        return c['is_adult']?.toString() != '1' &&
            !_isAdultContent(c['name'].toString());
      }).toList();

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
        iconTheme: IconThemeData(color: orangeColor),
        title: const Text('GUIA DE PROGRAMAÇÃO',
            style: TextStyle(color: Colors.white)),
      ),
      body: Row(
        children: [
          // MENU DE CATEGORIAS
          if (!isMobile)
            Container(
                width: 200,
                color: panelColor,
                child: ListView.builder(
                  itemCount: categories.length + 1,
                  itemBuilder: (ctx, i) {
                    if (i == 0)
                      return ListTile(
                          title: const Text('Todos',
                              style: TextStyle(color: Colors.white)),
                          onTap: () => _loadChannels('all'));
                    final cat = categories[i - 1];
                    bool isSel = selectedCategoryId == cat['category_id'];
                    return ListTile(
                      title: Text(cat['category_name'],
                          style: TextStyle(
                              color: isSel ? orangeColor : Colors.grey[400])),
                      selected: isSel,
                      selectedTileColor: orangeColor.withOpacity(0.1),
                      onTap: () => _loadChannels(cat['category_id'].toString()),
                    );
                  },
                )),

          // LISTA DE EPG
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: orangeColor))
                : ListView.builder(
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
                            border: Border(
                                bottom: BorderSide(color: Colors.white12))),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 140,
                              padding: const EdgeInsets.all(8),
                              color: panelColor,
                              child: Column(children: [
                                Image.network(ch['stream_icon'] ?? '',
                                    height: 30,
                                    width: 30,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Icon(
                                        Icons.tv,
                                        color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(ch['name'] ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 11)),
                              ]),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: programs.isEmpty
                                      ? [
                                          const Padding(
                                              padding: EdgeInsets.all(16),
                                              child: Text('Sem EPG',
                                                  style: TextStyle(
                                                      color: Colors.grey)))
                                        ]
                                      : programs
                                          .take(10)
                                          .map((p) => Container(
                                                width: 140,
                                                margin: const EdgeInsets.all(4),
                                                padding:
                                                    const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFF662E00),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    border: Border.all(
                                                        color: orangeColor
                                                            .withOpacity(0.3))),
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(p.startFormatted,
                                                          style: TextStyle(
                                                              color:
                                                                  orangeColor,
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold)),
                                                      const SizedBox(height: 4),
                                                      Text(p.title,
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                              const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize:
                                                                      12)),
                                                    ]),
                                              ))
                                          .toList(),
                                ),
                              ),
                            ),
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

