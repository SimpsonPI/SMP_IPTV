import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/my_list_row.dart';
import '../widgets/category_row.dart';
import '../../dashboard/screens/main_layout_screen.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/storage/history_service.dart';
import '../../../core/widgets/hero_banner.dart';
import '../../../services/xtream_service.dart';
import '../models/home_item.dart';
import '../widgets/continue_watching_row.dart';
import '../widgets/releases_carousel.dart';
import '../../epg/data/epg_xml_repository.dart';
import '../../player/screens/player_screen.dart';
import '../widgets/now_on_tv_row.dart';
import '../../../core/utils/channel_filter.dart';

class HomeScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;

  const HomeScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _history = HistoryService();
  int _tabIndex = 0;

  List<HomeItem> _continueWatching = [];
  List<HomeItem> _releases = [];
  List<HomeItem> _myList = [];
  List<HomeItem> _featuredList = [];
  List<Map<String, dynamic>> _categories = [];
  final _epgRepository = EpgXmlRepository();
  StreamSubscription<void>? _epgUpdateSubscription;
  List<Map<String, dynamic>> _liveChannels = [];
  List<NowOnTvItem> _nowOnTv = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    MainLayoutScreen.tabIndex.addListener(_syncTabIndex);
    _epgUpdateSubscription = _epgRepository.updates.listen((_) {
      _refreshNowOnTv();
    });
    _load();
    _loadEpg();
  }

  @override
  void dispose() {
    MainLayoutScreen.tabIndex.removeListener(_syncTabIndex);
    _epgUpdateSubscription?.cancel();
    super.dispose();
  }

  void _syncTabIndex() {
    final index = MainLayoutScreen.tabIndex.value;
    if (mounted && index != _tabIndex) {
      setState(() => _tabIndex = index);
    }
  }

  void _selectTab(int index) {
    setState(() => _tabIndex = index);
    MainLayoutScreen.tabIndex.value = index;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        XtreamService.getVodStreams(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        XtreamService.getLiveCategories(
          server: widget.server,
          username: widget.username,
          password: widget.password,
        ),
        _history.getContinueWatching(),
        _history.getMyList(),
      ]);

      final vod = results[0] as List<Map<String, dynamic>>;
      final liveCats = results[1]
          .map((category) => Map<String, dynamic>.from(category as Map))
          .toList();
      final cont = results[2] as List<HomeItem>;
      final myList = results[3] as List<HomeItem>;

      final releases = vod.take(20).map((v) {
        return HomeItem(
          id: (v['stream_id'] ?? v['num'] ?? '').toString(),
          title: (v['name'] ?? 'Sem tÃ­tulo').toString(),
          subtitle: (v['year']?.toString().isNotEmpty ?? false)
              ? v['year'].toString()
              : null,
          imageUrl: v['stream_icon']?.toString(),
          type: 'movie',
          streamUrl: v['stream_id']?.toString(),
        );
      }).toList();

      final sortedReleases = List<HomeItem>.from(releases)
        ..sort((a, b) {
          final yearA = double.tryParse(a.subtitle ?? '') ?? 0;
          final yearB = double.tryParse(b.subtitle ?? '') ?? 0;
          return yearB.compareTo(yearA);
        });
      final featuredList = sortedReleases.take(5).toList();

      if (!mounted) return;
      setState(() {
        _releases = releases;
        _featuredList = featuredList;
        _categories = liveCats;
        _continueWatching = cont;
        _myList = myList;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _loadEpg() async {
    try {
      await _epgRepository.loadEpg(forceRefresh: false);
      await _buildNowOnTv();
    } catch (error, stackTrace) {
      debugPrint('Failed to load Home EPG: $error\n$stackTrace');
    }
  }

  Future<void> _buildNowOnTv() async {
    try {
      final liveStreams = await XtreamService.getLiveStreams(
        server: widget.server,
        username: widget.username,
        password: widget.password,
        categoryId: '',
      );

      final categories = await XtreamService.getLiveCategories(
        server: widget.server,
        username: widget.username,
        password: widget.password,
      );
      final catNameById = <String, String>{
        for (final c in categories)
          (c['category_id'] ?? '').toString():
              (c['category_name'] ?? '').toString(),
      };

      final favIds = <String>{
        ..._continueWatching.map((item) => item.id),
        ..._myList.map((item) => item.id),
      };

      // 1. Filtra adulto/rÃ¡dio + exige EPG
      final valid = <Map<String, dynamic>>[];
      for (final stream in liveStreams) {
        final channel = Map<String, dynamic>.from(stream as Map);
        final name = (channel['name'] ?? '').toString();
        final catId = (channel['category_id'] ?? '').toString();
        final catName = catNameById[catId] ?? '';

        if (channel['is_adult']?.toString() == '1') continue;
        if (ChannelFilter.isBlocked(name, categoryName: catName)) continue;

        final program = _epgRepository.getCurrentProgram(
          epgChannelId: channel['epg_channel_id']?.toString(),
          channelName: name,
        );
        if (program == null) continue;

        valid.add(channel);
      }

      // 2. Deduplica ANTES de montar as categorias
      final unique = ChannelFilter.uniqueChannels(valid);

      final byCategory = <String, Map<String, dynamic>>{};
      final favored = <Map<String, dynamic>>[];
      final others = <Map<String, dynamic>>[];

      for (final channel in unique) {
        final name = (channel['name'] ?? '').toString();
        final catId = (channel['category_id'] ?? '').toString();
        final catName = catNameById[catId] ?? '';
        final id = (channel['stream_id'] ?? '').toString();

        final cat = ChannelFilter.categoryOf(name, categoryName: catName);
        if (cat != null && !byCategory.containsKey(cat)) {
          byCategory[cat] = channel;
          continue;
        }

        if (favIds.contains(id)) {
          favored.add(channel);
        } else {
          others.add(channel);
        }
      }

      // 3. Junta e deduplica DE NOVO (garante que byCategory nÃ£o repita com others)
      final combined = <Map<String, dynamic>>[
        ...byCategory.values,
        ...favored,
        ...others,
      ];
      final finalList =
          ChannelFilter.uniqueChannels(combined).take(12).toList();

      if (!mounted) return;
      _liveChannels = finalList;
      _refreshNowOnTv();
    } catch (error, stackTrace) {
      debugPrint('Failed to build Home EPG row: $error\n$stackTrace');
    }
  }

  void _refreshNowOnTv() {
    if (!mounted || _liveChannels.isEmpty) return;

    final nowOnTv = _liveChannels.map((channel) {
      final channelName = channel['name']?.toString() ?? '';
      return NowOnTvItem(
        channelName: channelName,
        channelLogo: channel['stream_icon']?.toString(),
        streamId: channel['stream_id']?.toString(),
        program: _epgRepository.getCurrentProgram(
          epgChannelId: channel['epg_channel_id']?.toString(),
          channelName: channelName,
        ),
      );
    }).toList();

    setState(() => _nowOnTv = nowOnTv);
  }

  void _openItem(HomeItem item) {
    _history.addContinueWatching(item);
    if (item.type == 'movie') {
      _selectTab(2);
    } else if (item.type == 'series') {
      _selectTab(3);
    } else {
      _selectTab(1);
    }
  }

  void _openCategory(Map<String, dynamic> cat) {
    _selectTab(1);
  }

  void _openNowOnTv(NowOnTvItem item) {
    final streamId = item.streamId;
    if (streamId == null || streamId.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: item.channelName,
          server: widget.server,
          username: widget.username,
          password: widget.password,
          streamId: streamId,
          isLive: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070503),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopMenu(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 32),
                        children: [
                          HeroBanner(
                            items: _featuredList,
                            onPlay: _openItem,
                            onDetails: _openItem,
                          ),
                          NowOnTvRow(
                            items: _nowOnTv,
                            onTap: _openNowOnTv,
                          ),
                          ContinueWatchingRow(
                            items: _continueWatching,
                            onTap: _openItem,
                          ),
                          ReleasesCarousel(
                            items: _releases,
                            onTap: _openItem,
                          ),
                          MyListRow(
                            items: _myList,
                            onTap: _openItem,
                          ),
                          CategoryRow(
                            categories: _categories,
                            onTap: _openCategory,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopMenu() {
    final tabs = [
      'InÃ­cio',
      'TV Ao Vivo',
      'Filmes',
      'SÃ©ries',
      'Futebol',
      'Guia'
    ];
    return Container(
      height: 56,
      color: const Color(0xFF070503),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 18),
            child: Text(
              'SMP IPTV',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final selected = i == _tabIndex;
                return TextButton(
                  onPressed: () => _selectTab(i),
                  style: TextButton.styleFrom(
                    foregroundColor:
                        selected ? AppColors.primary : Colors.white70,
                    textStyle: TextStyle(
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  child: Text(tabs[i]),
                );
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              // Abrir busca existente (se houver)
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () => _selectTab(6),
          ),
        ],
      ),
    );
  }
}
