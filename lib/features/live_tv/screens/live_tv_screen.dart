import 'package:flutter/material.dart';
import 'package:iptv_player/services/xtream_service.dart';
import 'channels_screen.dart';

class LiveTvScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;

  const LiveTvScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
  });

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  List<dynamic> categories = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      final result = await XtreamService.getLiveCategories(
        server: widget.server,
        username: widget.username,
        password: widget.password,
      );

      print(result);

      setState(() {
        categories = result;
        loading = false;
      });
    } catch (e) {
      print(e);

      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TV AO VIVO')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];

                return ListTile(
                  leading: const Icon(Icons.folder),
                  title: Text(category['category_name'] ?? ''),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChannelsScreen(
                          server: widget.server,
                          username: widget.username,
                          password: widget.password,
                          categoryId: category['category_id'].toString(),
                          categoryName: category['category_name'].toString(),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
