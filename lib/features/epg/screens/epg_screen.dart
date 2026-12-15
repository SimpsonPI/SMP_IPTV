import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

class EpgScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const EpgScreen({super.key, required this.server, required this.username, required this.password});
  @override
  State<EpgScreen> createState() => _EpgScreenState();
}

class _EpgScreenState extends State<EpgScreen> {
  List<dynamic> categories = [];
  List<dynamic> channels = [];
  Map<String, String> _catMap = {};
  bool loading = true;
  String selectedCategoryId = 'all';

  final EpgXmlRepository _epgXmlRepo = EpgXmlRepository();
  final Color bg = const Color(0xFF3F1D00);
  final Color panel = const Color(0xFF552700);
  final Color card = const Color(0xFF662E00);
  final Color orange = Colors.deepOrange;

  static const _radioKeywords = [
    'radio', 'rádio', ' fm', ' am', 'chedam', 'rock to you',
    'flash disco', 'cidade das aguas', 'cidade fm', 'music', 'som ao vivo'
  ];

  bool _isRadio(String name, String categoryName) {
    final lower = '${name.toLowerCase()} ${categoryName.toLowerCase()}';
    return _radioKeywords.any((k) => lower.contains(k));
  }

  bool _isBlocked(String name, String categoryName) {
    if (AdultFilter.isAdult(name) || AdultFilter.isAdult(categoryName)) return true;
    if (_isRadio(name, categoryName)) return true;
    return false;
  }

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    setState(() => loading = true);

    await _epgXmlRepo.loadEpg(forceRefresh: false);

    final catRes = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (catRes.statusCode == 200) {
      final data = json.decode(catRes.body) as List;
      _catMap = {};
      final safeCats = <dynamic>[];
      for (final cat in data) {
        final id = cat['category_id'].toString();
        final name = cat['category_name'].toString();
        _catMap[id] = name;
        if (!_isBlocked(name, name)) {
          safeCats.add(cat);
        }
      }
      setState(() {
        categories = [
          {'category_id': 'all', 'category_name': 'Todos'},
          ...safeCats,
        ];
      });
    }

    await _loadChannels('all');
  }

  Future<void> _loadChannels(String catId) async {
    setState(() {
      selectedCategoryId = catId;
      loading = true;
    });

    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all') urlStr += '&category_id=$catId';

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      final safeChannels = data.where((c) {
        final chName = c['name']?.toString() ?? '';
        final catName = _catMap[c['category_id']?.toString() ?? ''] ?? '';
        if (c['is_adult']?.toString() == '1') return false;
        if (_isBlocked(chName, catName)) return false;
        return true;
      }).toList();
      if (!mounted) return;
      setState(() {
        channels = safeChannels;
        loading = false;
      });
    } else {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget _buildPrograms(dynamic ch) {
    final programs = _epgXmlRepo.getProgramsForChannel(
      epgChannelId: ch['epg_channel_id']?.toString(),
      channelName: ch['name']?.toString(),
    );
    if (programs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Sem EPG', style: TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic)),
      );
    }

    final now = DateTime.now();
    return SizedBox(
      height: 68,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: programs.length,
        itemBuilder: (ctx, i) {
          final p = programs[i];
          final isNow = now.isAfter(p.start) && now.isBefore(p.stop);
          return Container(
            width: 140,
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: isNow ? orange : Colors.white12, width: isNow ? 1.5 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(p.startFormatted, style: TextStyle(color: orange, fontSize: 10, fontWeight: FontWeight.bold)),
                const SizedBox(height: 3),
                Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11)),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700 || MediaQuery.sizeOf(context).shortestSide < 600;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: panel,
        iconTheme: IconThemeData(color: orange),
        title: const Text('GUIA DE PROGRAMAÇÃO', style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          if (isMobile)
            SizedBox(
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                itemCount: categories.length,
                itemBuilder: (ctx, i) {
                  final cat = categories[i];
                  final isSel = selectedCategoryId == cat['category_id'].toString();
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(cat['category_name'] ?? '', style: TextStyle(color: isSel ? Colors.white : Colors.white70, fontSize: 12)),
                      selected: isSel,
                      selectedColor: orange,
                      backgroundColor: panel,
                      showCheckmark: false,
                      onSelected: (_) => _loadChannels(cat['category_id'].toString()),
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: orange))
                : isMobile
                    ? ListView.builder(
                        padding: const EdgeInsets.all(10),
                        itemCount: channels.length,
                        itemBuilder: (ctx, i) {
                          final ch = channels[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Image.network(ch['stream_icon'] ?? '', width: 36, height: 36, errorBuilder: (_, __, ___) => const Icon(Icons.tv, color: Colors.grey)),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(ch['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _buildPrograms(ch),
                              ],
                            ),
                          );
                        },
                      )
                    : Row(
                        children: [
                          Container(
                            width: 200,
                            color: panel,
                            child: ListView.builder(
                              itemCount: categories.length,
                              itemBuilder: (ctx, i) {
                                final cat = categories[i];
                                final isSel = selectedCategoryId == cat['category_id'].toString();
                                return ListTile(
                                  title: Text(cat['category_name'] ?? '', style: TextStyle(color: isSel ? orange : Colors.white70, fontSize: 13)),
                                  selected: isSel,
                                  selectedTileColor: orange.withOpacity(0.15),
                                  onTap: () => _loadChannels(cat['category_id'].toString()),
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              itemCount: channels.length,
                              itemBuilder: (ctx, i) {
                                final ch = channels[i];
                                return Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white12))),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 150,
                                        color: panel,
                                        padding: const EdgeInsets.all(8),
                                        child: Column(
                                          children: [
                                            Image.network(ch['stream_icon'] ?? '', height: 32, width: 32, errorBuilder: (_, __, ___) => const Icon(Icons.tv, color: Colors.grey)),
                                            const SizedBox(height: 4),
                                            Text(ch['name'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                      Expanded(child: Padding(padding: const EdgeInsets.only(left: 8), child: _buildPrograms(ch))),
                                    ],
                                  ),
                                );
                              },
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