import 'package:flutter/material.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';

class FutebolHojeScreen extends StatelessWidget {
  const FutebolHojeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final jogos = [
      {
        'jogo': 'Flamengo x Palmeiras',
        'canal': 'ESPN HD',
        'streamUrl': 'https://teste1.com/live.m3u8',
      },
      {
        'jogo': 'Real Madrid x Barcelona',
        'canal': 'ESPN 2 HD',
        'streamUrl': 'https://teste2.com/live.m3u8',
      },
      {
        'jogo': 'Liverpool x Arsenal',
        'canal': 'TNT Sports',
        'streamUrl': 'https://teste3.com/live.m3u8',
      },
      {
        'jogo': 'Inter x Juventus',
        'canal': 'Sportv',
        'streamUrl': 'https://teste4.com/live.m3u8',
      },
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('⚽ Futebol Hoje')),
      body: ListView.builder(
        itemCount: jogos.length,
        itemBuilder: (context, index) {
          final jogo = jogos[index];

          return Card(
            child: ListTile(
              leading: const Icon(Icons.sports_soccer, color: Colors.green),
              title: Text(jogo['jogo']!),
              subtitle: Text('Canal: ${jogo['canal']}'),
              trailing: const Icon(Icons.play_arrow),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlayerScreen(
                      channelName: jogo['canal']!,
                      streamId: '0',
                      server: '',
                      username: '',
                      password: '',
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
