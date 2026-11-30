import 'package:flutter/material.dart';
import '../../../core/storage/parental_control_service.dart';
import '../../movies/data/movies_repository.dart';
import '../../series/data/series_repository.dart';

class ParentalControlScreen extends StatefulWidget {
  const ParentalControlScreen({super.key});
  @override
  State<ParentalControlScreen> createState() => _ParentalControlScreenState();
}

class _ParentalControlScreenState extends State<ParentalControlScreen> {
  final service = ParentalControlService();
  bool enabled = false;
  String type = 'movies';
  List<Map<String, dynamic>> categories = [];
  List<String> blocked = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    enabled = await service.isEnabled();
    await _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => loading = true);
    if (type == 'movies') {
      categories = await MoviesRepository().getCategories();
    } else {
      categories = await SeriesRepository().getCategories();
    }
    blocked = await service.getBlockedCategories(type);
    setState(() => loading = false);
  }

  Future<void> _setupPin() async {
    final controller = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Definir PIN de 4 dígitos'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (res != null && res.length == 4) {
      await service.setPin(res);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('PIN salvo com sucesso!')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controle dos Pais')),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Ativar Controle dos Pais'),
            value: enabled,
            onChanged: (v) async {
              await service.setEnabled(v);
              setState(() => enabled = v);
            },
          ),
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Alterar PIN'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _setupPin,
          ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('Filmes'),
                selected: type == 'movies',
                onSelected: (v) {
                  setState(() {
                    type = 'movies';
                    _loadCategories();
                  });
                },
              ),
              const SizedBox(width: 10),
              ChoiceChip(
                label: const Text('Séries'),
                selected: type == 'series',
                onSelected: (v) {
                  setState(() {
                    type = 'series';
                    _loadCategories();
                  });
                },
              ),
            ],
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (ctx, i) {
                      final c = categories[i];
                      final id = c['category_id'].toString();
                      return CheckboxListTile(
                        title: Text(c['category_name']),
                        value: blocked.contains(id),
                        onChanged: (v) async {
                          await service.toggleBlockedCategory(type, id);
                          setState(
                            () => blocked = (v == true)
                                ? [...blocked, id]
                                : (blocked..remove(id)),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
