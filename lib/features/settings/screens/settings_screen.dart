import 'package:flutter/material.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/core/storage/credentials_service.dart';
import 'package:iptv_player/features/settings/screens/parental_control_screen.dart';
import 'package:iptv_player/features/dashboard/screens/main_layout_screen.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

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
  bool _hasCredentials = false;
  bool _unlocked = false;
  final ParentalControlService _parental = ParentalControlService();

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
      final s = prefs.getString('server') ?? prefs.getString('url') ?? '';
      final m = prefs.getString('m3u_url') ?? '';
      _hasCredentials = s.isNotEmpty || m.isNotEmpty;
    });
  }

  Future<void> _pedirPinParaAjustes() async {
    final hasPin = await _parental.hasPin();
    if (!hasPin) {
      setState(() => _unlocked = true);
      return;
    }

    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16110D),
        title: const Text('PIN do Controle dos Pais',
            style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Digite o PIN',
            labelStyle: TextStyle(color: Colors.white70),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final valid = await _parental.checkPin(controller.text);
    if (!mounted) return;
    if (valid) {
      setState(() => _unlocked = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('PIN incorreto!'), backgroundColor: Colors.red),
      );
    }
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

  Future<void> _trocarConta() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF552700),
        title: const Text('Trocar de conta',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'Tem certeza? As credenciais atuais serão apagadas. Você precisará digitar as novas credenciais de IPTV.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apagar e trocar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await CredentialsService.clearAll();
    if (!mounted) return;

    serverController.clear();
    userController.clear();
    passwordController.clear();
    m3uController.clear();
    setState(() {
      _loginType = 'xtream';
      _hasCredentials = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Credenciais removidas. Digite as novas.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070503),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070503),
        iconTheme: const IconThemeData(color: Color(0xFFFF8A00)),
        title: const Row(
          children: [
            SizedBox(width: 4),
            Text(
              'AJUSTES',
              style: TextStyle(
                color: Color(0xFFFF6D1A),
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!_unlocked) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  const Icon(Icons.lock_outline,
                      size: 64, color: Color(0xFFFF6D1A)),
                  const SizedBox(height: 16),
                  const Text(
                    'Dados protegidos por PIN',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _pedirPinParaAjustes,
                    icon: const Icon(Icons.lock_open),
                    label: const Text('Digitar PIN'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TvFocusable(
                  onTap: () => setState(() => _loginType = 'xtream'),
                  child: ChoiceChip(
                    label: const Text('Xtream Codes'),
                    selected: _loginType == 'xtream',
                    selectedColor: orange,
                    onSelected: (val) => setState(() => _loginType = 'xtream'),
                  ),
                ),
                const SizedBox(width: 10),
                TvFocusable(
                  onTap: () => setState(() => _loginType = 'm3u'),
                  child: ChoiceChip(
                    label: const Text('M3U Playlist'),
                    selected: _loginType == 'm3u',
                    selectedColor: orange,
                    onSelected: (val) => setState(() => _loginType = 'm3u'),
                  ),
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
                  decoration: _inputDeco(
                      'Link M3U', 'http://servidor.com/get.php?...')),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: TvFocusable(
                onTap: _isLoading ? () {} : _salvar,
                autofocus: true,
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
            ),
            if (_hasCredentials) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: TvFocusable(
                  onTap: _isLoading ? () {} : _trocarConta,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _trocarConta,
                    icon: const Icon(Icons.logout, color: Colors.redAccent),
                    label: const Text(
                      'Trocar de conta',
                      style: TextStyle(
                          color: Colors.redAccent, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),
            const Divider(color: Color(0xFF2A211C)),
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFF16110D),
              child: TvFocusable(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ParentalControlScreen()),
                ),
                child: ListTile(
                  leading: Icon(Icons.lock, color: orange),
                  title: const Text('Controle dos Pais',
                      style: TextStyle(color: Color(0xFFF5F1EA))),
                  trailing:
                      const Icon(Icons.chevron_right, color: Color(0xFF7C6E61)),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ParentalControlScreen())),
                ),
              ),
            ),
          ],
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
