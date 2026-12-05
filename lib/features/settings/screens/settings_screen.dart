import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iptv_player/features/settings/screens/parental_control_screen.dart';

class SettingsScreen extends StatelessWidget {
  final String server;
  final String username;
  final String password;
  const SettingsScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
          backgroundColor: const Color(0xFF1E1E1E),
          iconTheme: const IconThemeData(color: Colors.deepOrange),
          title: const Text('CONFIGURAÇÕES',
              style: TextStyle(color: Colors.white))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildTile(context, Icons.link, 'MEU LINK M3U (COMPLETO)', () {
            String urlBase = server.endsWith('/')
                ? server.substring(0, server.length - 1)
                : server;
            final m3uLink =
                '$urlBase/get.php?username=$username&password=$password&type=m3u_plus&output=ts';
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: const Color(0xFF1E1E1E),
                title: const Text('Seu Link M3U',
                    style: TextStyle(color: Colors.white)),
                content: SelectableText(m3uLink,
                    style: const TextStyle(color: Colors.blueAccent)),
                actions: [
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: m3uLink));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copiado!')));
                    },
                    child: const Text('Copiar',
                        style: TextStyle(color: Colors.deepOrange)),
                  )
                ],
              ),
            );
          }),
          _buildTile(
              context,
              Icons.lock,
              'CONTROLE DOS PAIS',
              () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ParentalControlScreen()))),
        ],
      ),
    );
  }

  Widget _buildTile(
      BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return Card(
      color: const Color(0xFF1E1E1E),
      child: ListTile(
        leading: Icon(icon, color: Colors.deepOrange),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
