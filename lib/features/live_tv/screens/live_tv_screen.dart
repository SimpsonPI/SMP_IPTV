import 'dart:async';
import 'package:iptv_player/features/live_tv/widgets/category_drawer.dart';
import 'package:iptv_player/features/live_tv/widgets/category_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/storage/parental_control_service.dart';
import 'package:iptv_player/core/storage/favorites_service.dart';
import 'package:iptv_player/core/storage/channel_resolution_service.dart';
import 'package:iptv_player/core/utils/channel_filter.dart';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/epg/data/epg_short_service.dart';
import 'package:iptv_player/features/epg/data/epg_time_parser.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/utils/tv_detector.dart';
import 'package:iptv_player/features/live_tv/widgets/open_channels_row.dart';
import 'package:iptv_player/features/live_tv/widgets/movies_carousel.dart';
import 'package:iptv_player/core/api/tmdb_service.dart';
import 'package:iptv_player/features/live_tv/widgets/channel_card.dart';
import 'package:iptv_player/core/utils/search_normalizer.dart';

class LiveTvScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;

  static void clearCache() {}

  const LiveTvScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
  });

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  List<dynamic> categories = [];
  List<dynamic> channels = [];
  List<ChannelGroup> _groups = [];
  List<ChannelGroup> _filteredGroups = [];
  List<Map<String, dynamic>> _nowPlaying = [];
  Map<String, String> _categoryNameById = {};
  List<String> favoriteIds = [];
  Map<String, String> _resolutionChoices = {};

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
    FocusManager.instance.primaryFocus?.unfocus();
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
    await _epgRepository.loadEpg(forceRefresh: false);
    if (!mounted) return;

    final res = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      _categoryNameById = {
        for (final category in data)
          (category['category_id'] ?? '').toString():
              (category['category_name'] ?? '').toString(),
      };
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
    if (catId != 'all' && catId != 'adultos' && catId != 'favorites') {
      urlStr += '&category_id=$catId';
    }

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

      // NÃO exige EPG para o grid; só filtra adulto/rádio
      final filteredChannels = _filterBlocked(channelsWithEpg);
      filteredChannels.sort((a, b) => a['name']
          .toString()
          .toLowerCase()
          .compareTo(b['name'].toString().toLowerCase()));

      final resolutionChoices = await ChannelResolutionService.loadChoices();
      final unique = ChannelFilter.uniqueChannels(filteredChannels);
      final groups = ChannelGrouper.group(unique, resolutionChoices);

      if (!mounted || selectedCategoryId != catId) return;
      setState(() {
        channels = unique;
        _resolutionChoices = resolutionChoices;
        _groups = groups;
        _filteredGroups = groups;
        loadingChannels = false;
      });
      _buildNowPlaying();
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
    String epgImage = '';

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
        epgImage = program.imageUrl ?? '';
        break;
      }
    }

    channel.addAll({
      'epg_title': epgTitle,
      'epg_start': epgStart,
      'epg_end': epgEnd,
      'epg_progress': epgProgress,
      'epg_image': epgImage,
    });
    return channel;
  }

  /// Filtra apenas adulto/rádio (NÃO exige EPG).
  List<Map<String, dynamic>> _filterBlocked(
    List<Map<String, dynamic>> candidates,
  ) {
    final filtered = <Map<String, dynamic>>[];
    for (final channel in candidates) {
      final name = (channel['name'] ?? '').toString();
      final categoryName =
          _categoryNameById[(channel['category_id'] ?? '').toString()];

      if (channel['is_adult']?.toString() == '1') continue;
      if (ChannelFilter.isBlocked(name, categoryName: categoryName)) continue;
      filtered.add(channel);
    }
    return filtered;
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
    final filteredChannels = _filterBlocked(updatedChannels);
    final unique = ChannelFilter.uniqueChannels(filteredChannels);
    final groups = ChannelGrouper.group(unique, _resolutionChoices);
    final filteredGroups = _filterGroups(groups, _searchController.text);
    setState(() {
      channels = unique;
      _groups = groups;
      _filteredGroups = filteredGroups;
    });
    _buildNowPlaying();
  }

  List<ChannelGroup> _filterGroups(
    List<ChannelGroup> groups,
    String query,
  ) {
    final normalizedQuery = SearchNormalizer.normalize(query);
    if (normalizedQuery.isEmpty) return groups;
    return groups.where((group) {
      return SearchNormalizer.normalize(group.displayName)
              .contains(normalizedQuery) ||
          group.versions.any(
            (version) => SearchNormalizer.normalize(
              version['name']?.toString() ?? '',
            ).contains(normalizedQuery),
          );
    }).toList();
  }

  Future<bool> _pedirPin() async {
    final controller = TextEditingController();
    final allowed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF070503),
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
    String categoryOf(ChannelGroup g) {
      for (final version in g.versions) {
        final raw = version['raw'];
        final categoryId = raw is Map
            ? raw['category_id']?.toString()
            : version['category_id']?.toString();

        if (categoryId != null && categoryId.isNotEmpty) {
          return categoryId;
        }
      }
      return '';
    }

    final currentCategory = categoryOf(group);

    final visibleGroups = _groups.where((item) {
      if (currentCategory.isEmpty) {
        return item.baseKey == group.baseKey;
      }
      return categoryOf(item) == currentCategory;
    }).toList();
    final playlist = visibleGroups.map(_playlistChannel).toList();
    final selectedIndex =
        visibleGroups.indexWhere((item) => item.baseKey == group.baseKey);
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
                  initialIndex: selectedIndex >= 0 ? selectedIndex : index,
                )));
  }

  void _onMovieCarouselTap(Map<String, dynamic> item) {
    final streamId = item['streamId']?.toString();
    final channelName = item['channelName']?.toString() ?? '';
    if (streamId == null || streamId.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: channelName,
          server: widget.server,
          username: widget.username,
          password: widget.password,
          streamId: streamId,
          isLive: true,
        ),
      ),
    );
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

  Future<void> _buildNowPlaying() async {
    final items = <Map<String, dynamic>>[];
    final seen = <String>{};

    final candidates = <Map<String, dynamic>>[];
    for (final group in _groups) {
      final name = group.displayName;
      if (ChannelFilter.isBlocked(name)) continue;
      if (!ChannelFilter.isMovieChannel(name)) continue;
      final selected = group.selectedVersion;
      final raw = Map<String, dynamic>.from(selected['raw'] as Map);
      final epgTitle = raw['epg_title']?.toString() ?? '';
      if (epgTitle.trim().isEmpty) continue;

      final key = ChannelFilter.dedupKey(name);
      if (key.isEmpty || seen.contains(key)) continue;
      seen.add(key);

      candidates.add({
        'channelName': name,
        'programTitle': epgTitle,
        'programImage': raw['epg_image']?.toString() ?? '',
        'channelLogo': group.icon ?? '',
        'progress': (raw['epg_progress'] as num?)?.toDouble() ?? 0.0,
        'streamId': group.selectedStreamId,
        'priority': ChannelFilter.moviePriority(name),
      });
    }

    candidates
        .sort((a, b) => (a['priority'] as int).compareTo(b['priority'] as int));

    for (final c in candidates.take(12)) {
      var img = c['programImage']?.toString() ?? '';
      if (img.isEmpty) {
        final poster =
            await TmdbService.fetchPoster(c['programTitle']?.toString() ?? '');
        if (poster != null && poster.isNotEmpty) {
          img = poster;
        }
      }
      c['programImage'] = img;
      items.add(c);
    }

    if (!mounted) return;
    setState(() => _nowPlaying = items);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < 700 || size.shortestSide < 600;

    if (isMobile) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: const Color(0xFF070503),
          iconTheme: const IconThemeData(color: Color(0xFFFF8A00)),
          title: const Row(
            children: [
              SizedBox(width: 4),
              Text(
                'AO VIVO',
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
        drawer: CategoryDrawer(
          categories: categories,
          selectedCategoryId: selectedCategoryId,
          loading: loadingCategories,
          onSelect: _selectCategory,
        ),
        body: OverscanPadding(
          child: _buildScrollBody(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF070503),
        iconTheme: const IconThemeData(color: Color(0xFFFF8A00)),
        title: const Row(
          children: [
            SizedBox(width: 4),
            Text(
              'AO VIVO',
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
      body: OverscanPadding(
        child: Row(
          children: [
            CategorySidebar(
              categories: categories,
              selectedCategoryId: selectedCategoryId,
              loading: loadingCategories,
              onSelect: _selectCategory,
            ),
            Expanded(
              child: _buildScrollBody(),
            ),
          ],
        ),
      ),
    );
  }

  /// Corpo com rolagem única: busca no topo → carrosséis → grid.
  Widget _buildScrollBody() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF211A15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2A211C), width: 1),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _filterChannels,
                style: const TextStyle(color: Color(0xFFF5F1EA), fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Pesquisar canal...',
                  hintStyle: TextStyle(color: Color(0xFF7C6E61)),
                  prefixIcon: Icon(Icons.search, color: Color(0xFFFF8A00)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: OpenChannelsRow(
            title: selectedCategoryId == 'all'
                ? 'Todos'
                : selectedCategoryId == 'favorites'
                    ? 'Favoritos'
                    : (_categoryNameById[selectedCategoryId] ??
                        'Canais abertos'),
            channels: _groups,
            onTap: _selectChannel,
          ),
        ),
        SliverToBoxAdapter(
          child: MoviesCarousel(
            programs: _nowPlaying,
            onTap: _onMovieCarouselTap,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
          sliver: loadingChannels
              ? const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFFFF6D1A)),
                    ),
                  ),
                )
              : _filteredGroups.isEmpty
                  ? const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            'Nenhum canal encontrado',
                            style: TextStyle(color: Color(0xFFB9A995)),
                          ),
                        ),
                      ),
                    )
                  : SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            MediaQuery.sizeOf(context).width < 700 ? 2 : 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.4,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) {
                          final group = _filteredGroups[i];
                          final streamId = group.selectedStreamId;
                          final isFavorite = favoriteIds.contains(streamId);
                          final isAdult =
                              AdultFilter.isAdult(group.displayName);
                          return _buildChannelCard(
                            group,
                            isFavorite,
                            isAdult,
                            i,
                          );
                        },
                        childCount: _filteredGroups.length,
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildChannelCard(
    ChannelGroup group,
    bool isFavorite,
    bool isAdult,
    int index,
  ) {
    // Reaproveita o ChannelCard existente
    return ChannelCard(
      group: group,
      isFavorite: isFavorite,
      showLiveBadge: !isAdult,
      onTap: () => _selectChannel(group, index),
      onToggleFavorite: () async {
        await FavoritesService.toggleFavorite('live', group.selectedStreamId);
        await _loadFavorites();
      },
      onShowVersions: group.versions.length > 1
          ? () => _showVersions(context, group)
          : null,
    );
  }

  void _showVersions(BuildContext context, ChannelGroup group) {
    // Reaproveita o bottom sheet do ChannelList? Aqui faz inline simples.
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16110D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final version in group.versions)
              ListTile(
                leading: Icon(
                  version['stream_id'] == group.selectedStreamId
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: version['stream_id'] == group.selectedStreamId
                      ? const Color(0xFFFF6D1A)
                      : const Color(0xFF7C6E61),
                ),
                title: Text(
                  version['name']?.toString() ?? '',
                  style: const TextStyle(color: Color(0xFFF5F1EA)),
                ),
                selected: version['stream_id'] == group.selectedStreamId,
                selectedTileColor:
                    const Color(0xFFFF8A00).withValues(alpha: 0.12),
                onTap: () {
                  final streamId = version['stream_id'].toString();
                  Navigator.pop(sheetContext);
                  _onResolutionChanged(group, streamId);
                },
              ),
          ],
        ),
      ),
    );
  }
}
