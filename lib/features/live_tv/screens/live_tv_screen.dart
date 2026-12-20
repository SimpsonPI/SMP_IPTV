import 'dart:async';
import 'package:iptv_player/features/live_tv/widgets/category_drawer.dart';
import 'package:iptv_player/features/live_tv/widgets/category_sidebar.dart';
import 'package:iptv_player/features/live_tv/widgets/channel_list.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/core/storage/channel_resolution_service.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/epg/data/epg_short_service.dart';
import 'package:iptv_player/features/epg/data/epg_time_parser.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/utils/tv_detector.dart';

class LiveTvScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;

  static void clearCache() {
    // Live TV data is kept in widget state; there is no static cache.
  }

  const LiveTvScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  List<dynamic> categories = [];
  List<dynamic> channels = [];
  List<ChannelGroup> _groups = [];
  List<ChannelGroup> _filteredGroups = [];
  List<String> favoriteIds = [];
  Map<String, String> _resolutionChoices = {};
  final Set<String> _notifiedUnavailableChoices = {};

  String selectedCategoryId = 'all';
  bool loadingCategories = true;
  bool loadingChannels = false;
  final TextEditingController _searchController = TextEditingController();
  final ParentalControlService _parental = ParentalControlService();
  final EpgXmlRepository _epgRepository = EpgXmlRepository();
  StreamSubscription<void>? _epgUpdateSubscription;

  final Color bgColor = const Color(0xFF070503);
  final Color panelColor = const Color(0xFF16110D);
  final Color orangeColor = const Color(0xFFFF6D1A);

  @override
  void initState() {
    super.initState();
    _epgUpdateSubscription = _epgRepository.updates.listen((_) {
      _refreshVisibleChannelsWithEpg();
    });
    _loadFavorites();
    _loadCategories();
  }

  @override
  void dispose() {
    _epgUpdateSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites('live');
    if (!mounted) return;
    setState(() => favoriteIds = favs);
    if (selectedCategoryId == 'favorites') {
      await _selectCategory('favorites');
    }
  }

  Future<void> _loadCategories() async {
    if (!TvDetector.isTv) {
      await _epgRepository.loadEpg(forceRefresh: false);
    }
    if (!mounted) return;

    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> safeCats = data
          .where((cat) => !AdultFilter.isAdult(cat['category_name'].toString()))
          .toList();

      setState(() {
        categories = [
          {'category_id': 'all', 'category_name': 'Todos'},
          {'category_id': 'favorites', 'category_name': 'Favoritos'},
          ...safeCats,
          {'category_id': 'adultos', 'category_name': 'Adultos'}
        ];
        loadingCategories = false;
      });
      _selectCategory('all');
    }
  }

  Future<void> _selectCategory(String catId) async {
    if (catId == 'adultos') {
      final allowed = await _pedirPin();
      if (!allowed) return;
    }

    setState(() {
      selectedCategoryId = catId;
      loadingChannels = true;
      _searchController.clear();
    });

    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all' && catId != 'adultos' && catId != 'favorites')
      urlStr += '&category_id=$catId';

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      List<dynamic> listToShow = [];

      if (catId == 'adultos') {
        listToShow = data
            .where((c) =>
                c['is_adult']?.toString() == '1' ||
                AdultFilter.isAdult(c['name'].toString()))
            .toList();
      } else if (catId == 'favorites') {
        listToShow = data
            .where((c) => favoriteIds.contains(c['stream_id'].toString()))
            .toList();
      } else {
        listToShow = data
            .where((c) =>
                c['is_adult']?.toString() != '1' &&
                !AdultFilter.isAdult(c['name'].toString()))
            .toList();
      }

      final now = DateTime.now().toLocal();
      final channelsWithEpg = TvDetector.isTv
          ? await Future.wait(listToShow.map((channel) async {
              final channelData = Map<String, dynamic>.from(channel);
              final programs = await fetchShortEpg(
                server: widget.server,
                username: widget.username,
                password: widget.password,
                streamId: channelData['stream_id']?.toString() ?? '',
              );
              return _attachCurrentProgram(
                channelData,
                now,
                programsForChannel: programs,
              );
            }))
          : listToShow
              .map((channel) => _attachCurrentProgram(
                    Map<String, dynamic>.from(channel),
                    now,
                  ))
              .toList();

      if (!mounted || selectedCategoryId != catId) return;
      channelsWithEpg.sort((a, b) => a['name']
          .toString()
          .toLowerCase()
          .compareTo(b['name'].toString().toLowerCase()));
      final resolutionChoices = await ChannelResolutionService.loadChoices();
      final groups = ChannelGrouper.group(channelsWithEpg, resolutionChoices);
      if (!mounted || selectedCategoryId != catId) return;
      setState(() {
        channels = channelsWithEpg;
        _resolutionChoices = resolutionChoices;
        _groups = groups;
        _filteredGroups = groups;
        loadingChannels = false;
      });
      _notifyUnavailableChoices(groups, resolutionChoices);
    }
  }

  Map<String, dynamic> _attachCurrentProgram(
    Map<String, dynamic> channel,
    DateTime now, {
    List<EpgProgramItem>? programsForChannel,
  }) {
    final programs = programsForChannel ??
        _epgRepository.getProgramsForChannel(
          epgChannelId: channel['epg_channel_id']?.toString(),
          channelName: channel['name']?.toString(),
        );

    String epgTitle = '';
    String epgStart = '';
    String epgEnd = '';
    double epgProgress = 0;

    for (final program in programs) {
      final start = program.localStart;
      final stop = program.localStop;
      if (!now.isBefore(start) && now.isBefore(stop)) {
        final duration = stop.difference(start).inMilliseconds;
        final elapsed = now.difference(start).inMilliseconds;
        epgTitle = program.title;
        epgStart = EpgTimeParser.formatHour(start);
        epgEnd = EpgTimeParser.formatHour(stop);
        epgProgress =
            duration > 0 ? (elapsed / duration).clamp(0.0, 1.0).toDouble() : 0;
        break;
      }
    }

    channel.addAll({
      'epg_title': epgTitle,
      'epg_start': epgStart,
      'epg_end': epgEnd,
      'epg_progress': epgProgress,
    });
    return channel;
  }

  void _refreshVisibleChannelsWithEpg() {
    if (!mounted || channels.isEmpty) return;
    final now = DateTime.now().toLocal();
    final updatedChannels = channels
        .map((channel) => _attachCurrentProgram(
              Map<String, dynamic>.from(channel),
              now,
            ))
        .toList();
    final groups = ChannelGrouper.group(updatedChannels, _resolutionChoices);
    final filteredGroups = _filterGroups(groups, _searchController.text);
    setState(() {
      channels = updatedChannels;
      _groups = groups;
      _filteredGroups = filteredGroups;
    });
  }

  List<ChannelGroup> _filterGroups(
    List<ChannelGroup> groups,
    String query,
  ) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return groups;
    return groups.where((group) {
      return group.displayName.toLowerCase().contains(normalizedQuery) ||
          group.versions.any(
            (version) => (version['name']?.toString() ?? '')
                .toLowerCase()
                .contains(normalizedQuery),
          );
    }).toList();
  }

  Future<bool> _pedirPin() async {
    final controller = TextEditingController();
    final allowed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: panelColor,
        title:
            const Text('Área Restrita', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
              labelText: 'Digite o PIN',
              labelStyle: TextStyle(color: Color(0xFFB9A995))),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar',
                  style: TextStyle(color: Color(0xFFB9A995)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (await _parental.checkPin(controller.text)) {
                Navigator.pop(ctx, true);
              } else {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                    content: Text('PIN Incorreto!'),
                    backgroundColor: Colors.red));
              }
            },
            child: const Text(
              'Entrar',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    return allowed ?? false;
  }

  Map<String, dynamic> _playlistChannel(ChannelGroup group) {
    final selected = group.selectedVersion;
    final raw = Map<String, dynamic>.from(selected['raw'] as Map);
    return {
      ...raw,
      'baseKey': group.baseKey,
      'stream_id': group.selectedStreamId,
      'name': group.displayName,
      'stream_icon': group.icon ?? raw['stream_icon'],
      'versions': group.versions,
    };
  }

  void _selectChannel(ChannelGroup group, int index) {
    final playlist = _filteredGroups.map(_playlistChannel).toList();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PlayerScreen(
                  channelName: group.displayName,
                  server: widget.server,
                  username: widget.username,
                  password: widget.password,
                  streamId: group.selectedStreamId,
                  isLive: true,
                  playlist: playlist,
                  initialIndex: index,
                )));
  }

  void _filterChannels(String query) {
    setState(() => _filteredGroups = _filterGroups(_groups, query));
  }

  Future<void> _onResolutionChanged(
    ChannelGroup group,
    String streamId,
  ) async {
    await ChannelResolutionService.saveChoice(group.baseKey, streamId);
    if (!mounted) return;

    final index = _groups.indexWhere((item) => item.baseKey == group.baseKey);
    setState(() {
      _resolutionChoices[group.baseKey] = streamId;
      if (index >= 0) _groups[index].selectedStreamId = streamId;
    });

    final selectedName = group.selectedVersion['name']?.toString() ?? '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Resolução alterada para $selectedName')),
    );
  }

  void _notifyUnavailableChoices(
    List<ChannelGroup> groups,
    Map<String, String> savedChoices,
  ) {
    for (final group in groups) {
      final savedStreamId = savedChoices[group.baseKey];
      if (savedStreamId == null ||
          group.versions.any(
            (version) => version['stream_id'] == savedStreamId,
          )) {
        continue;
      }

      final noticeKey = '${group.baseKey}:$savedStreamId';
      if (!_notifiedUnavailableChoices.add(noticeKey)) continue;

      final selectedName = group.selectedVersion['name']?.toString() ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Versão escolhida indisponível para ${group.displayName}; '
            'usando $selectedName',
          ),
        ),
      );
    }
  }

  Widget _buildChannelList() {
    return ChannelList(
      channels: _filteredGroups,
      favoriteIds: favoriteIds,
      loading: loadingChannels,
      searchController: _searchController,
      onFilterChanged: _filterChannels,
      onChannelTap: _selectChannel,
      onResolutionChanged: _onResolutionChanged,
      onToggleFavorite: (streamId) async {
        await FavoritesService.toggleFavorite('live', streamId);
        await _loadFavorites();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // DETECÇÃO ROBUSTA DE MOBILE
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < 700 || size.shortestSide < 600;

    if (isMobile) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: panelColor,
          iconTheme: const IconThemeData(color: Color(0xFFFF8A00)),
          title: const Text('TV AO VIVO',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        drawer: CategoryDrawer(
          categories: categories,
          selectedCategoryId: selectedCategoryId,
          loading: loadingCategories,
          onSelect: _selectCategory,
        ),
        body: OverscanPadding(child: _buildChannelList()),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: panelColor,
        iconTheme: const IconThemeData(color: Color(0xFFFF8A00)),
        title: const Text('TV AO VIVO',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: OverscanPadding(
        child: Row(
          children: [
            CategorySidebar(
              categories: categories,
              selectedCategoryId: selectedCategoryId,
              loading: loadingCategories,
              onSelect: _selectCategory,
            ),
            Expanded(child: _buildChannelList()),
          ],
        ),
      ),
    );
  }
}
