import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/series_repository.dart';
import '../../../core/storage/parental_control_service.dart';
import '../../player/screens/player_screen.dart';

class SeriesScreen extends StatefulWidget {
  const SeriesScreen({super.key});
  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  final repo = SeriesRepository();
  final parental = ParentalControlService();
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> series = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await repo.getCategories();
    setState(() {
      categories = cats;
      loading = false;
    });
  }

  Future<void> _selectCategory(String id) async {
    final isEnabled = await parental.isEnabled();
    if (isEnabled) {
      final blocked = await parental.getBlockedCategories('series');
      if (blocked.contains(id)) {
        final pinOk = await _askPin();
        if (!pinOk) return;
      }
    }
    setState(() => loading = true);
    final list = await repo.getSeriesByCategory(id);
    setState(() {
      series = list;
      loading = false;
    });
  }

  Future<bool> _askPin() async {
    final controller = TextEditingController();
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Categoria Bloqueada'),
        content: TextField(
          controller: controller,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Digite o PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              if (await parental.checkPin(controller.text)) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Future<void> _openSeriesInfo(Map<String, dynamic> s) async {
    setState(() => loading = true);
    final info = await repo.getSeriesInfo(s['series_id'].toString());
    setState(() => loading = false);
    if (!mounted) return;

    final episodesMap = info['episodes'] as Map<String, dynamic>? ?? {};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, controller) => ListView(
          controller: controller,
          children: episodesMap.keys.map((season) {
            final eps = episodesMap[season] as List;
            return ExpansionTile(
              title: Text(
                'Temporada $season',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              children: eps.map((ep) {
                return ListTile(
                  leading: Text('E${ep['episode_num']}'),
                  title: Text(ep['title'] ?? ''),
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    final server = prefs.getString('url') ?? '';
                    final username = prefs.getString('username') ?? '';
                    final password = prefs.getString('password') ?? '';

                    if (!mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlayerScreen(
                          channelName: ep['title'] ?? '',
                          server: server,
                          username: username,
                          password: password,
                          streamId: ep['id'].toString(),
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Séries')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                SizedBox(
                  width: 250,
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) => ListTile(
                      title: Text(categories[i]['category_name']),
                      onTap: () => _selectCategory(
                        categories[i]['category_id'].toString(),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(),
                Expanded(
                  child: series.isEmpty
                      ? const Center(child: Text('Selecione uma categoria'))
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 150,
                                childAspectRatio: 0.7,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                          itemCount: series.length,
                          itemBuilder: (ctx, i) {
                            final s = series[i];
                            return InkWell(
                              onTap: () => _openSeriesInfo(s),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Image.network(
                                      s['cover'] ?? '',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.tv),
                                    ),
                                  ),
                                  Text(
                                    s['name'] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
