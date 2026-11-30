import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/epg_repository.dart';
import '../../player/screens/player_screen.dart';

class EpgScreen extends StatefulWidget {
  const EpgScreen({super.key});
  @override
  State<EpgScreen> createState() => _EpgScreenState();
}

class _EpgScreenState extends State<EpgScreen> {
  final epgRepo = EpgRepository();
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> channels = [];
  bool loadingCats = true;
  bool loadingEpg = false;
  String selectedCategory = '';

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await epgRepo.getCategories();
    if (!mounted) return;
    setState(() {
      categories = cats;
      loadingCats = false;
    });
    if (categories.isNotEmpty) {
      _selectCategory(categories[0]['category_id'].toString());
    }
  }

  Future<void> _selectCategory(String id) async {
    setState(() {
      selectedCategory = id;
      channels = []; // Limpa a lista
      loadingEpg = true; // Mostra o loading
    });

    final chans = await epgRepo.getChannelsByCategory(id);

    // Prepara a lista vazia primeiro com os canais
    final List<Map<String, dynamic>> initialChans = chans
        .map(
          (c) => {
            'channel': c,
            'currentShow': 'Carregando...',
            'nextShow': '...',
            'currentTime': '',
          },
        )
        .toList();

    if (!mounted) return;
    setState(() {
      channels = initialChans;
      loadingEpg = false; // Tira o loading geral
    });

    // Agora busca os EPGs em background (sequencial para não bloquear o servidor)
    for (int i = 0; i < chans.length; i++) {
      final channel = chans[i];
      final epgList = await epgRepo.getShortEpg(
        channel['stream_id'].toString(),
      );

      String currentShow = 'Sem informação';
      String nextShow = 'Sem informação';
      String currentTime = '';

      if (epgList.isNotEmpty) {
        currentShow = epgList[0]['title'];
        String startStr = epgList[0]['start'] ?? '';
        String endStr = epgList[0]['end'] ?? '';
        if (startStr.contains(' ')) {
          try {
            currentTime =
                '${startStr.split(' ')[1].substring(0, 5)} - ${endStr.split(' ')[1].substring(0, 5)}';
          } catch (_) {}
        }
        if (epgList.length > 1) nextShow = epgList[1]['title'];
      }

      // Atualiza APENAS este canal na tela, sem recarregar a lista inteira
      if (mounted) {
        setState(() {
          channels[i] = {
            'channel': channel,
            'currentShow': currentShow,
            'nextShow': nextShow,
            'currentTime': currentTime,
          };
        });
      }
    }
  }

  void _playChannel(Map<String, dynamic> channel) async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: channel['name'] ?? '',
          server: prefs.getString('url') ?? '',
          username: prefs.getString('username') ?? '',
          password: prefs.getString('password') ?? '',
          streamId: channel['stream_id'].toString(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Guia de Programação (EPG)')),
      body: loadingCats
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (categories.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedCategory.isEmpty
                          ? null
                          : selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Filtrar por Categoria',
                        border: OutlineInputBorder(),
                      ),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c['category_id'].toString(),
                              child: Text(c['category_name'] ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null && val != selectedCategory)
                          _selectCategory(val);
                      },
                    ),
                  ),

                Expanded(
                  child: loadingEpg
                      ? const Center(child: CircularProgressIndicator())
                      : channels.isEmpty
                      ? const Center(child: Text('Nenhum canal encontrado.'))
                      : ListView.builder(
                          itemCount: channels.length,
                          itemBuilder: (ctx, i) {
                            final item = channels[i];
                            final ch = item['channel'];
                            final isLoaded =
                                item['currentShow'] != 'Carregando...';

                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: ListTile(
                                onTap: () => _playChannel(ch),
                                leading: Image.network(
                                  ch['stream_icon'] ?? '',
                                  width: 50,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.live_tv),
                                ),
                                title: Text(
                                  ch['name'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 6),
                                    Text(
                                      'Agora: ${item['currentShow']} ${item['currentTime'].isNotEmpty ? "(${item['currentTime']})" : ""}',
                                      style: TextStyle(
                                        color: isLoaded
                                            ? Colors.green
                                            : Colors.grey,
                                        fontWeight: FontWeight.w600,
                                        fontStyle: isLoaded
                                            ? FontStyle.normal
                                            : FontStyle.italic,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (isLoaded)
                                      Text(
                                        'A seguir: ${item['nextShow']}',
                                        style: TextStyle(
                                          color: Colors.grey[400],
                                          fontSize: 13,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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
    );
  }
}
