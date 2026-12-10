import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/services/xtream_service.dart';
import 'package:iptv_player/features/settings/screens/parental_control_screen.dart';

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
  final Color orange = Colors.deepOrange;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Preenche os campos com os dados salvos, se existirem
    serverController.text = widget.server;
    userController.text = widget.username;
    passwordController.text = widget.password;
  }

  Future<void> _salvarLogin() async {
    final server = serverController.text.trim();
    final user = userController.text.trim();
    final pass = passwordController.text.trim();

    if (server.isEmpty || user.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Preencha todos os campos!'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    final ok = await XtreamService.login(
        server: server, username: user, password: pass);
    if (!mounted) return;

    if (ok) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('server', server);
      await prefs.setString('url', server);
      await prefs.setString('username', user);
      await prefs.setString('password', pass);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Login salvo com sucesso!'),
            backgroundColor: Colors.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Falha no login. Verifique os dados.'),
            backgroundColor: Colors.red),
      );
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: IconThemeData(color: orange),
        title: const Text('AJUSTES', style: TextStyle(color: Colors.white)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Dados de Acesso',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),

          // CAMPO SERVIDOR
          TextField(
            controller: serverController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Servidor (URL)',
              hintText: 'http://servidor.com:8080',
              hintStyle: const TextStyle(color: Colors.grey),
              labelStyle: TextStyle(color: orange),
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),

          // CAMPO USUÁRIO
          TextField(
            controller: userController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Usuário',
              labelStyle: TextStyle(color: orange),
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),

          // CAMPO SENHA
          TextField(
            controller: passwordController,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Senha',
              labelStyle: TextStyle(color: orange),
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),

          // BOTÃO DE SALVAR
          SizedBox(
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _isLoading ? null : _salvarLogin,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('SALVAR / CONECTAR',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),

          const SizedBox(height: 32),
          const Divider(color: Colors.white12),
          const SizedBox(height: 16),

          // SEGURANÇA (CONTROLE DOS PAIS)
          const Text('Segurança',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFF1E1E1E),
            child: ListTile(
              leading: Icon(Icons.lock, color: orange),
              title: const Text('Controle dos Pais',
                  style: TextStyle(color: Colors.white)),
              trailing: const Icon(Icons.chevron_right, color: Colors.grey),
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
}
