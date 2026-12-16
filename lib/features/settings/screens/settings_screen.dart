import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/features/settings/screens/parental_control_screen.dart';
import 'package:iptv_player/features/dashboard/screens/main_layout_screen.dart';

class SettingsScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const SettingsScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final serverController = TextEditingController();
  final userController = TextEditingController();
  final passwordController = TextEditingController();
  final m3uController = TextEditingController();

  String _loginType = 'xtream';
  final Color orange = const Color(0xFFFF6D1A);
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _loginType = prefs.getString('login_type') ?? 'xtream';
      serverController.text =
          prefs.getString('server') ?? prefs.getString('url') ?? '';
      userController.text = prefs.getString('username') ?? '';
      passwordController.text = prefs.getString('password') ?? '';
      m3uController.text = prefs.getString('m3u_url') ?? '';
    });
  }

  Future<void> _salvar() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isLoading = true);

    await prefs.setString('login_type', _loginType);

    if (_loginType == 'm3u') {
      await prefs.setString('m3u_url', m3uController.text.trim());
      await prefs.remove('server');
      await prefs.remove('url');
    } else {
      await prefs.setString('server', serverController.text.trim());
      await prefs.setString('url', serverController.text.trim());
      await prefs.setString('username', userController.text.trim());
      await prefs.setString('password', passwordController.text.trim());
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Configurações salvas!'), backgroundColor: Colors.green));

    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (_) => MainLayoutScreen(
                server: serverController.text,
                username: userController.text,
                password: passwordController.text)),
        (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070503),
      appBar: AppBar(
          backgroundColor: const Color(0xFF16110D),
          iconTheme: const IconThemeData(color: Color(0xFFFF8A00)),
          title: const Text('AJUSTES',
              style: TextStyle(color: Color(0xFFF5F1EA)))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('Xtream Codes'),
                selected: _loginType == 'xtream',
                selectedColor: orange,
                onSelected: (val) => setState(() => _loginType = 'xtream'),
              ),
              const SizedBox(width: 10),
              ChoiceChip(
                label: const Text('M3U Playlist'),
                selected: _loginType == 'm3u',
                selectedColor: orange,
                onSelected: (val) => setState(() => _loginType = 'm3u'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_loginType == 'xtream') ...[
            TextField(
                controller: serverController,
                style: const TextStyle(color: Color(0xFFF5F1EA)),
                decoration:
                    _inputDeco('Servidor (URL)', 'http://servidor.com')),
            const SizedBox(height: 12),
            TextField(
                controller: userController,
                style: const TextStyle(color: Color(0xFFF5F1EA)),
                decoration: _inputDeco('Usuário', '')),
            const SizedBox(height: 12),
            TextField(
                controller: passwordController,
                obscureText: true,
                style: const TextStyle(color: Color(0xFFF5F1EA)),
                decoration: _inputDeco('Senha', '')),
          ] else ...[
            TextField(
                controller: m3uController,
                style: const TextStyle(color: Color(0xFFF5F1EA)),
                decoration:
                    _inputDeco('Link M3U', 'http://servidor.com/get.php?...')),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: const Color(0xFFF5F1EA)),
              onPressed: _isLoading ? null : _salvar,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('SALVAR E CONECTAR',
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 32),
          const Divider(color: Color(0xFF2A211C)),
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFF16110D),
            child: ListTile(
              leading: Icon(Icons.lock, color: orange),
              title: const Text('Controle dos Pais',
                  style: TextStyle(color: Color(0xFFF5F1EA))),
              trailing: const Icon(Icons.chevron_right,
                  color: Color(0xFF7C6E61)),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ParentalControlScreen())),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF7C6E61)),
      labelStyle: const TextStyle(color: Color(0xFFB9A995)),
      filled: true,
      fillColor: const Color(0xFF211A15),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    );
  }
}

