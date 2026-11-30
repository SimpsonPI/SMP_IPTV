import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/movies_repository.dart';
import '../../../core/storage/parental_control_service.dart';
import '../../player/screens/player_screen.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});
  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final repo = MoviesRepository();
  final parental = ParentalControlService();
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> movies = [];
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

  Future<void> _selectCategory(String id, String name) async {
    final isEnabled = await parental.isEnabled();
    if (isEnabled) {
      final blocked = await parental.getBlockedCategories('movies');
      if (blocked.contains(id)) {
        final pinOk = await _askPin();
        if (!pinOk) return;
      }
    }
    setState(() => loading = true);
    final list = await repo.getMoviesByCategory(id);
    setState(() {
      movies = list;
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
          decoration: const InputDecoration(
            labelText: 'Digite o PIN de 4 dígitos',
          ),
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

  void _playMovie(Map<String, dynamic> m) async {
    final prefs = await SharedPreferences.getInstance();
    final server = prefs.getString('url') ?? '';
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: m['name'] ?? '',
          server: server,
          username: username,
          password: password,
          streamId: m['stream_id'].toString(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Filmes')),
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
                        categories[i]['category_name'],
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(),
                Expanded(
                  child: movies.isEmpty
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
                          itemCount: movies.length,
                          itemBuilder: (ctx, i) {
                            final m = movies[i];
                            return InkWell(
                              onTap: () => _playMovie(m),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Image.network(
                                      m['stream_icon'] ?? '',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.movie),
                                    ),
                                  ),
                                  Text(
                                    m['name'] ?? '',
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
