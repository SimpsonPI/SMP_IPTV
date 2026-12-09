import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../data/epg_xml_repository.dart';

class EpgScreen extends StatefulWidget {
  final String server; final String username; final String password;
  const EpgScreen({super.key, required this.server, required this.username, required this.password});
  @override State<EpgScreen> createState() => _EpgScreenState();
}

class _EpgScreenState extends State<EpgScreen> {
  List<dynamic> channels = []; 
  Map<String, List<Map<String, dynamic>>> epgData = {};
  bool loading = true;
  final Map<String, String> headers = {'User-Agent': 'Mozilla/5.0'};
  final Color orange = Colors.deepOrange;
  final Color bg = const Color(0xFF121212);
  final Color panel = const Color(0xFF1E1E1E);
  final List<String> adultKeywords = ['adulto', 'xxx', 'porn', 'sex', 'sexy', '18+', '18 ', 'erotic', 'brazzers', 'playboy', 'hot', 'for man', 'redtraffic', 'anal', 'ass', 'blowjob', 'blonde', 'brunette', 'milf', 'hentai', 'gay'];

  @override void initState() { super.initState(); _loadData(); }
  bool _isAdultContent(String text) => adultKeywords.any((k) => text.toLowerCase().contains(k));

  Future<void> _loadData() async {
    setState(() => loading = true);
    final repo = EpgXmlRepository();
    final xmlEpg = await repo.fetchEpgXml();
    final res = await http.get(Uri.parse('${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams'), headers: headers);
    
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeChannels = data.where((c) => c['is_adult']?.toString() != '1' && !_isAdultContent(c['name'].toString())).toList();
      setState(() {
        channels = safeChannels.take(40).toList();
        epgData = xmlEpg;
        loading = false;
      });
    }
  }

  String _cleanName(String name) {
    return name.replaceAll(RegExp(r'\[.*?\]'), '').replaceAll(RegExp(r'\b(HD|FHD|SD|4K)\b', caseSensitive: false), '').trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(backgroundColor: panel, iconTheme: IconThemeData(color: orange), title: const Text('GUIA DE PROGRAMAÇÃO', style: TextStyle(color: Colors.white))),
      body: loading 
        ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircularProgressIndicator(color: orange), const SizedBox(height: 16), const Text('Baixando grade XMLTV...', style: TextStyle(color: Colors.grey))]))
        : ListView.builder(
          itemCount: channels.length,
          itemBuilder: (ctx, i) {
            final ch = channels[i];
            final nameClean = _cleanName(ch['name']);
            List<Map<String, dynamic>> programs = [];
            
            if (epgData.containsKey(nameClean)) programs = epgData[nameClean]!;
            else if (epgData.containsKey(ch['name'])) programs = epgData[ch['name']]!;
            else {
              final key = epgData.keys.firstWhere((k) => nameClean.toLowerCase().contains(k.toLowerCase()) || k.toLowerCase().contains(nameClean.toLowerCase()), orElse: () => '');
              if (key.isNotEmpty) programs = epgData[key]!;
            }

            return Container(
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white12))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 160, padding: const EdgeInsets.all(8), color: panel, child: Column(children: [Image.network(ch['stream_icon'] ?? '', height: 40, errorBuilder: (_, __, ___) => const Icon(Icons.tv, color: Colors.grey)), const SizedBox(height: 4), Text(ch['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11))])),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: programs.isEmpty 
                          ? [const Padding(padding: EdgeInsets.all(16), child: Text('Sem EPG disponível', style: TextStyle(color: Colors.grey)))]
                          : programs.map((p) => Container(
                              width: 140, margin: const EdgeInsets.all(4), padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(6), border: Border.all(color: orange.withOpacity(0.3))),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p['start'], style: TextStyle(color: orange, fontSize: 10, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(p['title'], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12))]),
                            )).toList(),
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
