import 'package:flutter/material.dart';
import '../../../services/xtream_service.dart';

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
  List<dynamic> channels = [];
  bool loading = true;
  final Color orangeColor = Colors.deepOrange;

  // Lista negra (mesma da TV ao vivo)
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
    _loadChannels();
  }

  bool _isAdultContent(String text) {
    final lower = text.toLowerCase();
    return adultKeywords.any((keyword) => lower.contains(keyword));
  }

  Future<void> _loadChannels() async {
    try {
      // 🔹 Busca canais via XtreamService (já com headers)
      final allChannels = await XtreamService.getLiveStreams(
        server: widget.server,
        username: widget.username,
        password: widget.password,
        categoryId: '', // vazio = todos
      );

      // Filtra conteúdo adulto
      List<dynamic> safeChannels = allChannels.where((c) {
        final isAdultFlag = c['is_adult']?.toString() == '1';
        final isAdultName = _isAdultContent(c['name'].toString());
        return !isAdultFlag && !isAdultName;
      }).toList();

      // Limita para não travar (60 canais)
      List<dynamic> limit = safeChannels.take(60).toList();

      // Busca EPG de cada canal
      for (var ch in limit) {
        ch['epg'] = await _fetchEpgForChannel(ch['stream_id'].toString());
      }

      if (mounted) {
        setState(() {
          channels = limit;
          loading = false;
        });
      }
    } catch (e) {
      print('Erro ao carregar canais do EPG: $e');
      if (mounted) setState(() => loading = false);
    }
  }

  // 🔹 Busca EPG de um canal usando o XtreamService (centralizado)
  Future<List<Map<String, dynamic>>> _fetchEpgForChannel(
      String streamId) async {
    final listings = await XtreamService.getEpg(
      server: widget.server,
      username: widget.username,
      password: widget.password,
      streamId: streamId,
    );

    return listings.whereType<Map>().map((e) {
      final title = XtreamService.decodeEpgTitle(e['title']?.toString() ?? '');
      String time = '00:00';
      final startStr = e['start']?.toString() ?? '';
      if (startStr.contains(' ')) {
        final parts = startStr.split(' ');
        if (parts.length > 1 && parts[1].length >= 5) {
          time = parts[1].substring(0, 5);
        }
      }
      return <String, dynamic>{'title': title, 'time': time};
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
          backgroundColor: const Color(0xFF1E1E1E),
          iconTheme: IconThemeData(color: orangeColor),
          title: const Text('GUIA DE PROGRAMAÇÃO',
              style: TextStyle(color: Colors.white))),
      body: loading
          ? Center(child: CircularProgressIndicator(color: orangeColor))
          : ListView.builder(
              itemCount: channels.length,
              itemBuilder: (ctx, i) {
                final ch = channels[i];
                final List epgList = ch['epg'] ?? [];

                return Container(
                  decoration: const BoxDecoration(
                      border:
                          Border(bottom: BorderSide(color: Colors.white12))),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // COLUNA FIXA DO CANAL
                      Container(
                        width: 160,
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            Image.network(ch['stream_icon'] ?? '',
                                height: 40,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.tv, color: Colors.grey)),
                            const SizedBox(height: 4),
                            Text(ch['name'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 11)),
                          ],
                        ),
                      ),
                      // ÁREA DE PROGRAMAÇÃO ROLÁVEL
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: epgList.isEmpty
                                ? [
                                    const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: Text('Sem EPG',
                                            style:
                                                TextStyle(color: Colors.grey)))
                                  ]
                                : epgList.map((epg) {
                                    return Container(
                                      width: 130,
                                      margin: const EdgeInsets.all(4),
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                          color: const Color(0xFF1E1E1E),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                              color: orangeColor
                                                  .withOpacity(0.3))),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(epg['time'],
                                              style: TextStyle(
                                                  color: orangeColor,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 4),
                                          Text(epg['title'],
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12)),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
