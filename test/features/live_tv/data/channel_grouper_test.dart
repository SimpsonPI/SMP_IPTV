import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/core/storage/channel_resolution_service.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('groups quality variants and selects the highest quality by default',
      () {
    final groups = ChannelGrouper.group(
      [
        {'stream_id': 'hd', 'name': 'AMC HD'},
        {'stream_id': 'sd', 'name': 'AMC SD H265'},
        {'stream_id': 'fhd', 'name': 'AMC FHD [Alt]'},
      ],
      {},
    );

    expect(groups, hasLength(1));
    expect(groups.single.displayName, 'AMC');
    expect(groups.single.versions, hasLength(3));
    expect(groups.single.selectedStreamId, 'fhd');
  });

  test('uses a saved version and falls back when it is unavailable', () {
    final channels = [
      {'stream_id': 'hd', 'name': 'News HD'},
      {'stream_id': 'sd', 'name': 'News SD'},
    ];

    final savedGroup = ChannelGrouper.group(channels, {'news': 'sd'}).single;
    expect(savedGroup.selectedStreamId, 'sd');

    final fallbackGroup =
        ChannelGrouper.group(channels, {'news': 'removed'}).single;
    expect(fallbackGroup.selectedStreamId, 'hd');
  });

  test('persists and clears resolution choices', () async {
    await ChannelResolutionService.saveChoice('amc', 'stream-123');
    expect(
      await ChannelResolutionService.loadChoices(),
      {'amc': 'stream-123'},
    );

    await ChannelResolutionService.clear();
    expect(await ChannelResolutionService.loadChoices(), isEmpty);
  });
}
