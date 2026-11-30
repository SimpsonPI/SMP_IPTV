import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iptv_player/services/xtream_service.dart';
import 'package:iptv_player/features/dashboard/screens/dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final serverController = TextEditingController();
  final userController = TextEditingController();
  final passwordController = TextEditingController();

  Future<void> loadCredentials() async {
    final prefs = await SharedPreferences.getInstance();

    serverController.text = prefs.getString('server') ?? '';

    userController.text = prefs.getString('username') ?? '';

    passwordController.text = prefs.getString('password') ?? '';
  }

  @override
  void initState() {
    super.initState();

    loadCredentials();

    Future.delayed(const Duration(milliseconds: 500), autoLogin);
  }

  Future<void> autoLogin() async {
    final prefs = await SharedPreferences.getInstance();

    final server = prefs.getString('server') ?? '';

    final username = prefs.getString('username') ?? '';

    final password = prefs.getString('password') ?? '';

    if (server.isEmpty || username.isEmpty || password.isEmpty) {
      return;
    }

    final ok = await XtreamService.login(
      server: server,
      username: username,
      password: password,
    );

    if (!mounted) return;

    if (ok) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DashboardScreen(
            server: server,
            username: username,
            password: password,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('IPTV Player')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),

            TextField(
              controller: serverController,
              decoration: const InputDecoration(
                labelText: 'Servidor',
                hintText: 'http://servidor.com:8080',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: userController,
              decoration: const InputDecoration(
                labelText: 'Usuário',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Senha',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final ok = await XtreamService.login(
                    server: serverController.text.trim(),
                    username: userController.text.trim(),
                    password: passwordController.text.trim(),
                  );

                  if (!context.mounted) return;

                  if (ok) {
                    final prefs = await SharedPreferences.getInstance();

                    await prefs.setString(
                      'server',
                      serverController.text.trim(),
                    );

                    await prefs.setString(
                      'username',
                      userController.text.trim(),
                    );

                    await prefs.setString(
                      'password',
                      passwordController.text.trim(),
                    );

                    if (!context.mounted) {
                      return;
                    }

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DashboardScreen(
                          server: serverController.text.trim(),
                          username: userController.text.trim(),
                          password: passwordController.text.trim(),
                        ),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Falha no login')),
                    );
                  }
                },
                child: const Text('CONECTAR'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
