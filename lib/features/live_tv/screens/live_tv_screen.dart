import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../core/storage/parental_control_service.dart';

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

  String selectedCategoryId = '';
  Map<String, dynamic>? selectedChannel;

  bool loadingCategories = true;
  bool loadingChannels = false;
  bool loadingEpg = false;
  String epgMessage = '';
  final ParentalControlService _parental = ParentalControlService();
  final Set<String> _adultCategoryIds = {};
  static const String _adultCategoryId = '__adult__';
  static const List<String> _adultTerms = [
    'xxx',
    'porn',
    'porno',
    'pornography',
    'adult',
    'adults',
    'adulto',
    'adultos',
    'sex',
    'sexy',
    'erotic',
    'erotico',
    'erótica',
    '18+',
    '18 plus',
    'redtraffic',
    'for man',
    'playboy',
    'brazzers',
    'hustler',
    'naughty',
    'milf',
    'hentai',
    'xxx',
    'hot club',
    'private',
    'penthouse',
    'onlyfans',
    'vivid',
    'babe',
    'babes',
    'anal',
    'blowjob',
    'casting couch',
    'hardcore',
    'softcore',
    'erotica',
    'sexys',
    'adult channel',
    'adult tv',
    'blue movie',
    'blue film',
    'xxx channel',
    'xxx tv'
  ];

  late final Player player = Player();
  late final VideoController controller = VideoController(player);

  final Color bgColor = const Color(0xFF121212);
  final Color panelColor = const Color(0xFF1E1E1E);
  final Color orangeColor = Colors.deepOrange;

  bool _isAdultContent(String text) {
    final normalized =
        text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9+]+'), ' ').trim();
    return _adultTerms.any((term) => normalized.contains(term));
  }

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final uri = Uri.parse('${widget.server}/player_api.php')
          .replace(queryParameters: {
        'username': widget.username,
        'password': widget.password,
        'action': 'get_live_categories'
      });
      final res = await http.get(uri, headers: {'User-Agent': 'Mozilla/5.0'});
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      final data = json.decode(res.body) as List;
      final all = data.cast<Map<String, dynamic>>();
      final storedIds = await _parental.getAdultLiveCategoryIds();
      _adultCategoryIds
        ..clear()
        ..addAll(storedIds);
      for (final c in all) {
        if (_isAdultContent('${c['category_name'] ?? ''}'))
          _adultCategoryIds.add('${c['category_id']}');
      }
      await _parental.setAdultLiveCategoryIds(_adultCategoryIds);
      final safeCats = all
          .where((c) =>
              !_adultCategoryIds.contains('${c['category_id']}') &&
              !_isAdultContent('${c['category_name'] ?? ''}'))
          .toList();
      if (!mounted) return;
      setState(() {
        categories = [
          {'category_id': 'all', 'category_name': 'Todos os Canais'},
          ...safeCats,
          {
            'category_id': _adultCategoryId,
            'category_name': '🔞 Canais Adultos'
          }
        ];
        loadingCategories = false;
      });
      _selectCategory('all');
    } catch (_) {
      if (mounted) setState(() => loadingCategories = false);
    }
  }

  Future<bool> _requestAdultPin() async {
    if (!await _parental.hasPin()) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Cadastre um PIN no Controle dos Pais para abrir esta categoria.')));
      return false;
    }
    final ctrl = TextEditingController();
    final pin = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
                backgroundColor: panelColor,
                title: const Text('🔞 Canais Adultos'),
                content: TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Digite o PIN parental')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, ctrl.text),
                      child: const Text('Desbloquear'))
                ]));
    ctrl.dispose();
    if (pin == null) return false;
    final valid = await _parental.canOpenAdultCategory(pin);
    if (!valid && mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('PIN incorreto.')));
    return valid;
  }

  Future<void> _selectCategory(String catId) async {
    final adultMode = catId == _adultCategoryId;
    if (adultMode && !await _requestAdultPin()) return;
    setState(() {
      selectedCategoryId = catId;
      loadingChannels = true;
      channels = [];
      filteredChannels = [];
    });

    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (adultMode) {
      // Busca as categorias adultas detectadas pelo nome ou configuradas pelo serviço.
    } else if (catId != 'all') {
      urlStr += '&category_id=$catId';
    }

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      final List<dynamic> safeChannels = data.where((raw) {
        final c = raw as Map;
        final adultByCategory =
            _adultCategoryIds.contains('${c['category_id']}');
        final adultByFlag = c['is_adult']?.toString() == '1';
        final adultByName = _isAdultContent('${c['name'] ?? ''}') ||
            _isAdultContent('${c['category_name'] ?? ''}');
        return adultMode
            ? (adultByCategory || adultByFlag || adultByName)
            : !(adultByCategory || adultByFlag || adultByName);
      }).toList();

      // Coloca a Globo no topo
      safeChannels.sort((a, b) {
        final nameA = a['name'].toString().toLowerCase();
        final nameB = b['name'].toString().toLowerCase();
        bool isGloboA = nameA.contains('globo');
        bool isGloboB = nameB.contains('globo');
        if (isGloboA && !isGloboB) return -1;
        if (!isGloboA && isGloboB) return 1;
        return nameA.compareTo(nameB);
      });

      setState(() {
        channels = safeChannels;
        filteredChannels = safeChannels;
        loadingChannels = false;
      });
    }
  }

  Future<void> _selectChannel(Map<String, dynamic> channel) async {
    setState(() {
      selectedChannel = channel;
      loadingEpg = true;
      epgData = [];
      epgMessage = 'Buscando EPG...';
    });

    final streamUrl =
        '${widget.server}/live/${widget.username}/${widget.password}/${channel['stream_id']}.ts';
    player.open(Media(streamUrl));

    final epgUrl = Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_short_epg&stream_id=${channel['stream_id']}&limit=10');

    try {
      final res = await http.get(epgUrl, headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        'Accept': 'application/json',
      });

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        List listings = data['epg_listings'] ?? [];

        if (listings.isEmpty) {
          if (mounted)
            setState(() {
              epgMessage =
                  'O provedor respondeu, mas não enviou a programação (EPG vazio).';
              loadingEpg = false;
            });
          return;
        }

        List parsedEpg = listings.map((item) {
          String title = item['title'] ?? '';
          try {
            title = utf8.decode(base64.decode(title));
          } catch (_) {}
          return {'title': title, 'start': item['start'] ?? ''};
        }).toList();

        if (mounted)
          setState(() {
            epgData = parsedEpg;
            loadingEpg = false;
          });
      } else {
        if (mounted)
          setState(() {
            epgMessage =
                'ERRO ${res.statusCode}: O servidor bloqueou a leitura do EPG.';
            loadingEpg = false;
          });
      }
    } catch (e) {
      if (mounted)
        setState(() {
          epgMessage = 'Erro de conexão ao buscar EPG.';
          loadingEpg = false;
        });
    }
  }

  void _searchChannel(String query) {
    setState(() {
      filteredChannels = channels
          .where((c) =>
              c['name'].toString().toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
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
          // COLUNA 1: CATEGORIAS
          Container(
            width: 220,
            color: panelColor,
            child: loadingCategories
                ? Center(child: CircularProgressIndicator(color: orangeColor))
                : ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final isSelected =
                          selectedCategoryId == cat['category_id'];
                      return InkWell(
                        onTap: () =>
                            _selectCategory(cat['category_id'].toString()),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? orangeColor.withOpacity(0.15)
                                : Colors.transparent,
                            border: Border(
                                left: BorderSide(
                                    color: isSelected
                                        ? orangeColor
                                        : Colors.transparent,
                                    width: 4)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.folder,
                                  color: isSelected ? orangeColor : Colors.grey,
                                  size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  cat['category_name'] ?? '',
                                  style: TextStyle(
                                      color: isSelected
                                          ? orangeColor
                                          : Colors.grey[400],
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // COLUNA 2: CANAIS
          Container(
            width: 350,
            decoration: const BoxDecoration(
                border: Border(
                    left: BorderSide(color: Colors.black, width: 1),
                    right: BorderSide(color: Colors.black, width: 1))),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: TextField(
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Buscar TV ao vivo...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF2A2A2A),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none),
                    ),
                    onChanged: _searchChannel,
                  ),
                ),
                Expanded(
                  child: loadingChannels
                      ? Center(
                          child: CircularProgressIndicator(color: orangeColor))
                      : ListView.builder(
                          itemCount: filteredChannels.length,
                          itemBuilder: (context, index) {
                            final ch = filteredChannels[index];
                            final isSelected = selectedChannel?['stream_id'] ==
                                ch['stream_id'];
                            return InkWell(
                              onTap: () => _selectChannel(ch),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? orangeColor.withOpacity(0.2)
                                      : Colors.transparent,
                                  border: Border(
                                      bottom: BorderSide(
                                          color: Colors.grey[800]!,
                                          width: 0.5)),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 45,
                                      height: 45,
                                      decoration: BoxDecoration(
                                          color: const Color(0xFF2A2A2A),
                                          borderRadius:
                                              BorderRadius.circular(6)),
                                      child: ch['stream_icon'] != ''
                                          ? Image.network(ch['stream_icon'],
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(Icons.tv,
                                                      color: Colors.grey))
                                          : const Icon(Icons.tv,
                                              color: Colors.grey),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(ch['name'] ?? '',
                                          style: TextStyle(
                                              color: isSelected
                                                  ? orangeColor
                                                  : Colors.grey[300],
                                              fontWeight: FontWeight.bold),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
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

          // COLUNA 3: PLAYER E EPG
          Expanded(
            child: Column(
              children: [
                Expanded(
                  flex: 5,
                  child: Container(
                    color: Colors.black,
                    child: selectedChannel == null
                        ? Center(
                            child: Text('Selecione um canal',
                                style: TextStyle(color: Colors.grey)))
                        : Video(controller: controller),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    color: panelColor,
                    padding: const EdgeInsets.all(20),
                    child: selectedChannel == null
                        ? Center(
                            child: Text('Nenhum canal selecionado.',
                                style: TextStyle(color: Colors.grey)))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                        color: const Color(0xFF2A2A2A),
                                        borderRadius: BorderRadius.circular(8)),
                                    child: selectedChannel!['stream_icon'] != ''
                                        ? Image.network(
                                            selectedChannel!['stream_icon'],
                                            fit: BoxFit.contain)
                                        : const Icon(Icons.tv,
                                            color: Colors.grey),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(selectedChannel!['name'] ?? '',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 8),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                              backgroundColor: orangeColor),
                                          icon: const Icon(Icons.fullscreen,
                                              size: 18),
                                          label: const Text('Tela Cheia'),
                                          onPressed: () {},
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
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
                                        child: CircularProgressIndicator(
                                            color: orangeColor))
                                    : epgData.isEmpty
                                        ? Center(
                                            child: Text(epgMessage,
                                                style: const TextStyle(
                                                    color: Colors.red,
                                                    fontSize: 13)))
                                        : ListView.builder(
                                            itemCount: epgData.length,
                                            itemBuilder: (context, index) {
                                              final epg = epgData[index];
                                              final isNow = index == 0;
                                              String startTime = '';
                                              if (epg['start']
                                                  .toString()
                                                  .contains(' '))
                                                startTime = epg['start']
                                                    .toString()
                                                    .split(' ')[1]
                                                    .substring(0, 5);

                                              return Container(
                                                margin: const EdgeInsets.only(
                                                    bottom: 8),
                                                padding:
                                                    const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFF2A2A2A),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color: isNow
                                                          ? orangeColor
                                                          : Colors.transparent),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Text(startTime,
                                                        style: TextStyle(
                                                            color: isNow
                                                                ? orangeColor
                                                                : Colors.grey,
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold)),
                                                    const SizedBox(width: 16),
                                                    Expanded(
                                                      child: Text(epg['title'],
                                                          style: TextStyle(
                                                              color: isNow
                                                                  ? Colors.white
                                                                  : Colors.grey[
                                                                      400],
                                                              fontWeight: isNow
                                                                  ? FontWeight
                                                                      .bold
                                                                  : FontWeight
                                                                      .normal),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
