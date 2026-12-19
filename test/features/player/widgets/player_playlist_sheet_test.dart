import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/features/player/widgets/player_playlist_sheet.dart';

void main() {
  testWidgets('scrolls the current channel near the top when opened',
      (tester) async {
    final playlist = List.generate(
      12,
      (index) => <String, dynamic>{
        'stream_id': '$index',
        'name': 'Canal $index',
        'stream_icon': '',
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerPlaylistSheet(
            playlist: playlist,
            currentIndex: 8,
            onChannelSelected: (_, __) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final currentChannel = find.text('Canal 8');
    expect(currentChannel, findsOneWidget);
    expect(tester.getTopLeft(currentChannel).dy, lessThan(220));
  });
}
