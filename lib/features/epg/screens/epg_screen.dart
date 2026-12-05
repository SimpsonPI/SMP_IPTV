import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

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
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};
  final Color orangeColor = Colors.deepOrange;

  // A MESMA LISTA NEGRA DA TV AO VIVO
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
      final res = await http.get(
          Uri.parse(
              '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams'),
          headers: headers);

      if (res.statusCode == 200) {
        final data = json.decode(res.body) as List;

        // FILTRO DE SEGURANÇA AQUI
        List<dynamic> safeChannels = data.where((c) {
          bool isAdultFlag = c['is_adult']?.toString() == '1';
          bool isAdultName = _isAdultContent(c['name'].toString());
          return !isAdultFlag && !isAdultName;
        }).toList();

        // Limita aos primeiros 30 canais seguros para não travar o carregamento do EPG
        List<dynamic> limit = safeChannels.take(30).toList();

        for (var ch in limit) {
          final epgRes = await http.get(
              Uri.parse(
                  '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_simple_data_table&stream_id=${ch['stream_id']}'),
              headers: headers);

          if (epgRes.statusCode == 200) {
            final epgData = json.decode(epgRes.body);
            List listings = epgData['epg_listings'] ?? [];
            ch['epg'] = listings.map((e) {
              String t = e['title'] ?? '';
              try {
                t = utf8.decode(base64.decode(t));
              } catch (_) {}

              String time = '00:00';
              if (e['start'].toString().contains(' '))
                time = e['start'].toString().split(' ')[1].substring(0, 5);

              return {'title': t, 'time': time};
            }).toList();
          } else {
            ch['epg'] = [];
          }
        }
        setState(() {
          channels = limit;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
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
