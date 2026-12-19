import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';
import 'package:iptv_player/features/live_tv/widgets/channel_list.dart';

void main() {
  testWidgets('resolution picker reports the selected stream', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final group = ChannelGrouper.group(
      [
        {'stream_id': 'hd-id', 'name': 'AMC HD'},
        {'stream_id': 'fhd-id', 'name': 'AMC FHD'},
      ],
      {},
    ).single;
    String? selectedStreamId;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 600,
            child: ChannelList(
              channels: [group],
              favoriteIds: const [],
              loading: false,
              searchController: controller,
              onFilterChanged: (_) {},
              onChannelTap: (_, __) {},
              onToggleFavorite: (_) {},
              onResolutionChanged: (_, streamId) {
                selectedStreamId = streamId;
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Escolher resolução'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AMC HD'));
    await tester.pumpAndSettle();

    expect(selectedStreamId, 'hd-id');
  });
}
