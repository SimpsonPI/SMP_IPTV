import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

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
  List<dynamic> epgData = [];

  String selectedCategoryId = 'all';
  Map<String, dynamic>? selectedChannel;

  bool loadingCategories = true;
  bool loadingChannels = false;
  bool loadingEpg = false;
  final EpgXmlRepository _epgXmlRepo = EpgXmlRepository();
  bool _xmlEpgReady = false;

  late final Player player = Player();
  late final VideoController controller = VideoController(player);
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
    _loadCategories();
    _initXmlEpg();
  }

  Future<void> _initXmlEpg({bool force = false}) async {
    final ok = await _epgXmlRepo.loadEpg(
        forceRefresh: force); // <--- ADICIONADO forceRefresh
    if (!mounted) return;
    setState(() {
      _xmlEpgReady = ok;
    });
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  bool _isAdultContent(String text) {
    final lower = text.toLowerCase();
    return adultKeywords.any((keyword) => lower.contains(keyword));
  }

  Future<void> _loadCategories() async {
    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;

      // Filtra as categorias adultas (não mostra elas na lista normal)
      List<dynamic> safeCats = data
          .where((cat) => !_isAdultContent(cat['category_name'].toString()))
          .toList();

      // Cria a lista na ordem correta
      List<dynamic> finalCategories = [
        {'category_id': 'all', 'category_name': 'Todos os Canais'},
        ...safeCats,
        {
          'category_id': 'adultos',
          'category_name': '🔞 Canais Adultos'
        }, // <--- MOVIDO PARA O FINAL
      ];

      setState(() {
        categories = finalCategories;
        loadingCategories = false;
      });
      _selectCategory('all');
    }
  }

  Future<void> _selectCategory(String catId) async {
    if (catId == 'adultos') {
      final allowed = await _pedirPin();
      if (!allowed) return; // Se errar o PIN, não faz nada
    }

    setState(() {
      selectedCategoryId = catId;
      loadingChannels = true;
      channels = [];
      filteredChannels = [];
      _searchController.clear();
    });

    if (catId == 'adultos') {
      // Lógica para carregar TODOS os canais e filtrar SÓ os adultos
      final res = await http.get(Uri.parse(
          '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams'));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;
        List<dynamic> adultChannels = data.where((c) {
          return c['is_adult']?.toString() == '1' ||
              _isAdultContent(c['name'].toString());
        }).toList();
        setState(() {
          channels = adultChannels;
          filteredChannels = adultChannels;
          loadingChannels = false;
        });
      }
      return;
    }

    // Lógica para categorias normais (todos ou específica)
    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all') urlStr += '&category_id=$catId';

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;

      // BLOQUEIO TOTAL: Remove qualquer canal adulto da lista normal
      List<dynamic> safeChannels = data.where((c) {
        bool isAdultFlag = c['is_adult']?.toString() == '1';
        bool isAdultName = _isAdultContent(c['name'].toString());
        return !isAdultFlag && !isAdultName;
      }).toList();

      safeChannels.sort((a, b) {
        final nameA = a['name'].toString().toLowerCase();
        final nameB = b['name'].toString().toLowerCase();
        if (nameA.contains('globo') && !nameB.contains('globo')) return -1;
        if (!nameA.contains('globo') && nameB.contains('globo')) return 1;
        return nameA.compareTo(nameB);
      });

      setState(() {
        channels = safeChannels;
        filteredChannels = safeChannels;
        loadingChannels = false;
      });
    }
  }

  void _filterChannels(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredChannels = channels;
      } else {
        filteredChannels = channels
            .where((c) => c['name']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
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

  Future<void> _selectChannel(Map<String, dynamic> channel) async {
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
            streamId: channel['stream_id'].toString(),
            isLive: true, // <--- ADICIONADO AQUI
          ),
        ),
      );
      return;
    }

    setState(() {
      selectedChannel = channel;
      loadingEpg = true;
      epgData = [];
    });
    player.open(Media(
        '${widget.server}/live/${widget.username}/${widget.password}/${channel['stream_id']}.ts'));
// 1. Tenta primeiro carregar a programação do EpgXmlRepository
    final xmlPrograms = _epgXmlRepo.getProgramsForChannel(
      epgChannelId: channel['epg_channel_id']?.toString(),
      channelName: channel['name']?.toString(),
    );

    if (xmlPrograms.isNotEmpty) {
      final parsed = xmlPrograms
          .map((p) => {
                'title': p.title,
                'start': p.startFormatted,
              })
          .toList();
      if (mounted) {
        setState(() {
          epgData = parsed;
          loadingEpg = false;
        });
      }
      return;
    }
    final res = await http.get(
        Uri.parse(
            '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_short_epg&stream_id=${channel['stream_id']}'),
        headers: {'User-Agent': 'Mozilla/5.0'});
    if (res.statusCode == 200) {
      List listings = json.decode(res.body)['epg_listings'] ?? [];
      List parsed = listings.map((i) {
        String t = i['title'] ?? '';
        try {
          t = utf8.decode(base64.decode(t));
        } catch (_) {}
        return {'title': t, 'start': i['start'] ?? ''};
      }).toList();
      if (mounted)
        setState(() {
          epgData = parsed;
          loadingEpg = false;
        });
    } else {
      if (mounted) setState(() => loadingEpg = false);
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
                  borderSide: BorderSide.none),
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
                    final isSelected =
                        selectedChannel?['stream_id'] == ch['stream_id'];

                    final EpgProgramItem? currentProgram = _xmlEpgReady
                        ? _epgXmlRepo.getCurrentProgram(
                            epgChannelId: ch['epg_channel_id']?.toString(),
                            channelName: ch['name']?.toString(),
                          )
                        : null;

                    return ListTile(
                      leading: Image.network(
                        ch['stream_icon'] ?? '',
                        width: 40,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.tv, color: Colors.grey),
                      ),
                      title: Text(
                        ch['name'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isSelected ? orangeColor : Colors.white,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        currentProgram != null
                            ? '${currentProgram.startFormatted} - ${currentProgram.title}'
                            : 'Sem EPG',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: currentProgram != null
                              ? orangeColor
                              : Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                      onTap: () => _selectChannel(ch),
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
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      drawer: isMobile
          ? Drawer(
              backgroundColor: panelColor,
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
                                  color:
                                      isSel ? orangeColor : Colors.grey[400])),
                          selected: isSel,
                          selectedTileColor: orangeColor.withOpacity(0.15),
                          onTap: () {
                            Navigator.pop(ctx);
                            _selectCategory(cat['category_id'].toString());
                          },
                        );
                      },
                    ),
            )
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
                            },
                          )),
                Container(
                    width: 350,
                    decoration: const BoxDecoration(
                        border: Border(
                            left: BorderSide(color: Colors.black),
                            right: BorderSide(color: Colors.black))),
                    child: channelList),
                Expanded(
                  child: Column(
                    children: [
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                                                color: Colors
                                                                    .grey)))
                                                    : ListView.builder(
                                                        itemCount:
                                                            epgData.length,
                                                        itemBuilder: (ctx, i) => ListTile(
                                                            title: Text(
                                                                epgData[i]
                                                                    ['title'],
                                                                style: const TextStyle(
                                                                    color: Colors
                                                                        .white)),
                                                            subtitle: Text(
                                                                epgData[i]['start']
                                                                    .toString()
                                                                    .split(' ')
                                                                    .last
                                                                    .substring(
                                                                        0, 5),
                                                                style: TextStyle(
                                                                    color:
                                                                        orangeColor))),
                                                      )),
                                      ],
                                    ))),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
