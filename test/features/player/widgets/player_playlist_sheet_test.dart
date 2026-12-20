import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/core/storage/channel_resolution_service.dart';
import 'package:iptv_player/features/player/widgets/player_playlist_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('selecting a version saves it and plays that stream',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    Map<String, dynamic>? selectedChannel;
    final playlist = [
      <String, dynamic>{
        'baseKey': 'channel',
        'stream_id': 'stream-hd',
        'name': 'Channel',
        'stream_icon': '',
        'versions': [
          <String, dynamic>{
            'stream_id': 'stream-fhd',
            'name': 'Channel FHD',
            'raw': <String, dynamic>{
              'stream_id': 'stream-fhd',
              'name': 'Channel FHD',
            },
          },
          <String, dynamic>{
            'stream_id': 'stream-hd',
            'name': 'Channel HD',
            'raw': <String, dynamic>{
              'stream_id': 'stream-hd',
              'name': 'Channel HD',
            },
          },
        ],
      },
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => PlayerPlaylistSheet(
                    playlist: playlist,
                    currentIndex: 0,
                    onChannelSelected: (_, channel) {
                      selectedChannel = channel;
                    },
                  ),
                );
              },
              child: const Text('Open playlist'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open playlist'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Escolher resolução'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Channel FHD'));
    await tester.pumpAndSettle();

    expect(selectedChannel?['stream_id'], 'stream-fhd');
    expect(
      (await ChannelResolutionService.loadChoices())['channel'],
      'stream-fhd',
    );
  });
}
