import 'package:flutter/material.dart';
import 'package:iptv_player/features/auth/screens/login_screen.dart';
import 'package:media_kit/media_kit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  MediaKit.ensureInitialized();

  runApp(const IPTVPlayerApp());
}

class IPTVPlayerApp extends StatelessWidget {
  const IPTVPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IPTV Player',
      theme: ThemeData.dark(),
      home: const HomeScreen(),
    );
  }
}