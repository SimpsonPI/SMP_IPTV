import 'package:flutter/material.dart';

import 'package:iptv_player/services/xtream_service.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';

class ChannelsScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  final String categoryId;
  final String categoryName;

  const ChannelsScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
    required this.categoryId,
    required this.categoryName,
  });

  @override
  State<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends State<ChannelsScreen> {
  List<dynamic> channels = [];
  List<dynamic> filteredChannels = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadChannels();
  }

  Future<void> loadChannels() async {
    final result = await XtreamService.getLiveStreams(
      server: widget.server,
      username: widget.username,
      password: widget.password,
      categoryId: widget.categoryId,
    );

    setState(() {
      channels = result;
      filteredChannels = result;
      loading = false;
    });
  }

  void searchChannels(String query) {
    setState(() {
      filteredChannels = channels.where((channel) {
        final name = channel['name']?.toString().toLowerCase() ?? '';

        return name.contains(query.toLowerCase());
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.categoryName)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Pesquisar canal...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: searchChannels,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredChannels.length,
                    itemBuilder: (context, index) {
                      final channel = filteredChannels[index];

                      return Card(
                        child: ListTile(
                          leading: SizedBox(
                            width: 60,
                            height: 60,
                            child: Image.network(
                              channel['stream_icon'] ?? '',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(Icons.tv, size: 40);
                              },
                            ),
                          ),
                          title: Text(channel['name'] ?? ''),
                          subtitle: const Text('Canal ao vivo'),
                          onTap: () async {
                            final isAdult =
                                channel['is_adult']?.toString() == '1';

                            if (isAdult) {
                              final allowed = await showDialog<bool>(
                                context: context,
                                builder: (context) {
                                  final controller = TextEditingController();

                                  return AlertDialog(
                                    title: const Text('Controle dos Pais'),
                                    content: TextField(
                                      controller: controller,
                                      keyboardType: TextInputType.number,
                                      obscureText: true,
                                      decoration: const InputDecoration(
                                        labelText: 'PIN',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(context, false);
                                        },
                                        child: const Text('Cancelar'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.pop(
                                            context,
                                            controller.text == '1234',
                                          );
                                        },
                                        child: const Text('Entrar'),
                                      ),
                                    ],
                                  );
                                },
                              );

                              if (allowed != true) {
                                return;
                              }
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlayerScreen(
                                  channelName: channel['name'] ?? '',
                                  streamId: channel['stream_id'].toString(),
                                  server: widget.server,
                                  username: widget.username,
                                  password: widget.password,
                                ),
                              ),
                            );
                          },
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
