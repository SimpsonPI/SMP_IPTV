import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:iptv_player/core/utils/adult_filter.dart';
import 'package:iptv_player/core/utils/tv_detector.dart';
import 'package:iptv_player/core/storage/channel_resolution_service.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/epg/data/epg_time_parser.dart';
import 'package:iptv_player/features/live_tv/data/channel_grouper.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

class EpgScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const EpgScreen(
      {super.key,
      required this.server,
      required this.username,
      required this.password});
  @override
  State<EpgScreen> createState() => _EpgScreenState();
}

class _EpgScreenState extends State<EpgScreen> {
  static const int _visibleHours = 24;
  static const double _hourWidth = 120;
  static const double _channelRowHeight = 76;
  static const double _timelineHeaderHeight = 42;

  List<dynamic> categories = [];
  List<dynamic> channels = [];
  List<dynamic> _availableChannels = [];
  Map<String, String> _resolutionChoices = {};
  Map<String, String> _catMap = {};
  bool loading = true;
  String selectedCategoryId = 'all';

  final EpgXmlRepository _epgXmlRepo = EpgXmlRepository();
  final ScrollController _channelScrollController = ScrollController();
  final ScrollController _programScrollController = ScrollController();
  final ScrollController _timelineScrollController = ScrollController();
  final Color bg = const Color(0xFF070503);
  final Color panel = const Color(0xFF16110D);
  final Color card = const Color(0xFF211A15);
  final Color orange = const Color(0xFFFF6D1A);
  late DateTime _now;
  late DateTime _timelineStart;
  Timer? _clockTimer;
  bool _syncingVerticalScroll = false;

  static const _radioKeywords = [
    'radio',
    'rádio',
    ' fm',
    ' am',
    'chedam',
    'rock to you',
    'flash disco',
    'cidade das aguas',
    'cidade fm',
    'music',
    'som ao vivo'
  ];

  bool _isRadio(String name, String categoryName) {
    final lower = '${name.toLowerCase()} ${categoryName.toLowerCase()}';
    return _radioKeywords.any((k) => lower.contains(k));
  }

  bool _isBlocked(String name, String categoryName) {
    if (AdultFilter.isAdult(name) || AdultFilter.isAdult(categoryName)) {
      return true;
    }
    if (_isRadio(name, categoryName)) {
      return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _now = DateTime.now().toLocal();
    _timelineStart = _startOfHour(_now);
    _channelScrollController.addListener(_syncFromChannels);
    _programScrollController.addListener(_syncFromPrograms);
    _clockTimer = Timer.periodic(
      const Duration(minutes: 1),
      _updateClock,
    );
    _initData();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _channelScrollController
      ..removeListener(_syncFromChannels)
      ..dispose();
    _programScrollController
      ..removeListener(_syncFromPrograms)
      ..dispose();
    _timelineScrollController.dispose();
    super.dispose();
  }

  DateTime _startOfHour(DateTime dateTime) =>
      DateTime(dateTime.year, dateTime.month, dateTime.day, dateTime.hour);

  DateTime get _timelineEnd =>
      _timelineStart.add(const Duration(hours: _visibleHours));

  double get _timelineWidth => _visibleHours * _hourWidth;

  double? get _currentTimeOffset {
    if (_now.isBefore(_timelineStart) || !_now.isBefore(_timelineEnd)) {
      return null;
    }
    return _now.difference(_timelineStart).inMicroseconds /
        const Duration(hours: 1).inMicroseconds *
        _hourWidth;
  }

  void _syncFromChannels() {
    _syncVerticalScroll(_channelScrollController, _programScrollController);
  }

  void _syncFromPrograms() {
    _syncVerticalScroll(_programScrollController, _channelScrollController);
  }

  void _syncVerticalScroll(
    ScrollController source,
    ScrollController target,
  ) {
    if (_syncingVerticalScroll || !source.hasClients || !target.hasClients) {
      return;
    }

    _syncingVerticalScroll = true;
    try {
      final targetPosition = target.position;
      final offset = source.offset
          .clamp(
            targetPosition.minScrollExtent,
            targetPosition.maxScrollExtent,
          )
          .toDouble();
      target.jumpTo(offset);
    } finally {
      _syncingVerticalScroll = false;
    }
  }

  void _updateClock(Timer timer) {
    if (!mounted) return;

    final currentTime = DateTime.now().toLocal();
    final nextTimelineStart = _startOfHour(currentTime);
    final shiftHours =
        nextTimelineStart.difference(_timelineStart).inMicroseconds /
            const Duration(hours: 1).inMicroseconds;

    setState(() {
      _now = currentTime;
      _timelineStart = nextTimelineStart;
    });

    if (shiftHours != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_timelineScrollController.hasClients) return;
        final position = _timelineScrollController.position;
        final offset =
            (_timelineScrollController.offset - shiftHours * _hourWidth)
                .clamp(position.minScrollExtent, position.maxScrollExtent)
                .toDouble();
        _timelineScrollController.jumpTo(offset);
      });
    }
  }

  String _formatHour(DateTime dateTime) =>
      EpgTimeParser.formatHour(dateTime.toLocal());

  Future<void> _initData() async {
    setState(() => loading = true);

    if (!TvDetector.isTv) {
      await _epgXmlRepo.loadEpg(forceRefresh: false);
    }

    final catRes = await http.get(Uri.parse(
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_categories'));
    if (catRes.statusCode == 200) {
      final data = json.decode(catRes.body) as List;
      _catMap = {};
      final safeCats = <dynamic>[];
      for (final cat in data) {
        final id = cat['category_id'].toString();
        final name = cat['category_name'].toString();
        _catMap[id] = name;
        if (!_isBlocked(name, name)) {
          safeCats.add(cat);
        }
      }
      setState(() {
        categories = [
          {'category_id': 'all', 'category_name': 'Todos'},
          ...safeCats,
        ];
      });
    }

    await _loadChannels('all');
  }

  Future<void> _loadChannels(String catId) async {
    setState(() {
      selectedCategoryId = catId;
      loading = true;
    });

    String urlStr =
        '${widget.server}/player_api.php?username=${widget.username}&password=${widget.password}&action=get_live_streams';
    if (catId != 'all') urlStr += '&category_id=$catId';

    final res = await http.get(Uri.parse(urlStr));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as List;
      final safeChannels = data.where((c) {
        final chName = c['name']?.toString() ?? '';
        final catName = _catMap[c['category_id']?.toString() ?? ''] ?? '';
        if (c['is_adult']?.toString() == '1') return false;
        if (_isBlocked(chName, catName)) return false;
        return true;
      }).toList();
      if (!mounted) return;
      final resolutionChoices = await ChannelResolutionService.loadChoices();
      final groupedChannels = _groupChannels(safeChannels, resolutionChoices);
      if (!mounted) return;
      setState(() {
        _availableChannels = safeChannels;
        _resolutionChoices = resolutionChoices;
        channels = groupedChannels;
        loading = false;
      });
    } else {
      if (mounted) setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> _groupChannels(
    List<dynamic> source,
    Map<String, String> choices,
  ) {
    return ChannelGrouper.group(source, choices).map((group) {
      final raw = group.selectedVersion['raw'];
      final selectedChannel =
          raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      return {
        'baseKey': group.baseKey,
        'stream_id': group.selectedStreamId,
        'name': group.displayName,
        'stream_icon': group.icon,
        'versions': group.versions,
        'epg_channel_id': selectedChannel['epg_channel_id'] ?? '',
        'name_raw': group.selectedVersion['name'],
      };
    }).toList();
  }

  void _showChannelVersions(
    BuildContext context,
    Map<String, dynamic> channel,
  ) {
    final versions = channel['versions'] as List;
    final baseKey = channel['baseKey']?.toString() ?? '';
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
            for (final version in versions)
              if (version is Map)
                ListTile(
                  leading: Icon(
                    version['stream_id']?.toString() ==
                            channel['stream_id']?.toString()
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: version['stream_id']?.toString() ==
                            channel['stream_id']?.toString()
                        ? const Color(0xFFFF6D1A)
                        : const Color(0xFF7C6E61),
                  ),
                  title: const Row(
            children: [
              SizedBox(width: 4),
              Text(
                'GUIA',
                style: TextStyle(
                  color: Color(0xFFFF6D1A),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
                  selected: version['stream_id']?.toString() ==
                      channel['stream_id']?.toString(),
                  selectedTileColor:
                      const Color(0xFFFF8A00).withValues(alpha: 0.12),
                  onTap: () async {
                    final streamId = version['stream_id']?.toString() ?? '';
                    await ChannelResolutionService.saveChoice(
                      baseKey,
                      streamId,
                    );
                    if (!sheetContext.mounted || !mounted) return;
                    final choices = Map<String, String>.of(_resolutionChoices)
                      ..[baseKey] = streamId;
                    final groupedChannels =
                        _groupChannels(_availableChannels, choices);
                    Navigator.pop(sheetContext);
                    setState(() {
                      _resolutionChoices = choices;
                      channels = groupedChannels;
                    });
                  },
                ),
          ],
        ),
      ),
    );
  }

  List<EpgProgramItem> _visibleProgramsForChannel(dynamic channel) {
    final programs = _epgXmlRepo
        .getProgramsForChannel(
      epgChannelId: channel['epg_channel_id']?.toString(),
      channelName:
          channel['name_raw']?.toString() ?? channel['name']?.toString(),
    )
        .where((program) {
      final start = program.start.toLocal();
      final stop = program.stop.toLocal();
      return stop.isAfter(start) &&
          stop.isAfter(_timelineStart) &&
          start.isBefore(_timelineEnd);
    }).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return programs;
  }

  Widget _buildChannelCell(dynamic channel, double columnWidth) {
    return Container(
      height: _channelRowHeight,
      width: columnWidth,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF16110D),
        border: Border(
          bottom: BorderSide(color: Color(0xFF2A211C)),
          right: BorderSide(color: Color(0xFF2A211C)),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            height: 38,
            child: Image.network(
              channel['stream_icon']?.toString() ?? '',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.tv,
                color: Color(0xFF7C6E61),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              channel['name']?.toString() ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFF5F1EA),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (channel['versions'] is List &&
              (channel['versions'] as List).length > 1)
            TvFocusable(
              onTap: () => _showChannelVersions(context, channel),
              child: IconButton(
                tooltip: 'Escolher resolução',
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 32,
                ),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.hd_outlined,
                  color: Color(0xFFB9A995),
                  size: 20,
                ),
                onPressed: () => _showChannelVersions(context, channel),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTimelineHeader() {
    return SizedBox(
      height: _timelineHeaderHeight,
      child: Row(
        children: List.generate(_visibleHours, (index) {
          final hour = _timelineStart.add(Duration(hours: index));
          return Container(
            width: _hourWidth,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              color: Color(0xFF16110D),
              border: Border(
                bottom: BorderSide(color: Color(0xFF2A211C)),
                right: BorderSide(color: Color(0xFF2A211C)),
              ),
            ),
            child: Text(
              _formatHour(hour),
              style: const TextStyle(
                color: Color(0xFFB9A995),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildProgramRow(dynamic channel, int channelIndex) {
    final programs = _visibleProgramsForChannel(channel);
    return SizedBox(
      width: _timelineWidth,
      height: _channelRowHeight,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFF070503),
          border: Border(
            bottom: BorderSide(color: Color(0xFF2A211C)),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: Row(
                children: List.generate(
                  _visibleHours,
                  (_) => SizedBox(
                    width: _hourWidth,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 1,
                        color: const Color(0xFF2A211C),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (final program in programs)
              _buildProgramBlock(channel, channelIndex, program),
          ],
        ),
      ),
    );
  }

  Widget _buildProgramBlock(
    dynamic channel,
    int channelIndex,
    EpgProgramItem program,
  ) {
    final start = program.start.toLocal();
    final stop = program.stop.toLocal();
    final visibleStart =
        start.isBefore(_timelineStart) ? _timelineStart : start;
    final visibleStop = stop.isAfter(_timelineEnd) ? _timelineEnd : stop;
    final left = visibleStart.difference(_timelineStart).inMicroseconds /
        const Duration(hours: 1).inMicroseconds *
        _hourWidth;
    final durationWidth = visibleStop.difference(visibleStart).inMicroseconds /
        const Duration(hours: 1).inMicroseconds *
        _hourWidth;
    final inset = durationWidth > 6 ? 2.0 : 0.0;
    final isCurrent = !_now.isBefore(start) && _now.isBefore(stop);

    return Positioned(
      left: left + inset,
      top: 4,
      bottom: 4,
      width: durationWidth - inset * 2,
      child: Material(
        color: isCurrent ? const Color(0xFF2A211C) : card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
            color: isCurrent ? orange : const Color(0xFF2A211C),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: TvFocusable(
          onTap: () => _onProgramSelected(channel, channelIndex, program),
          child: InkWell(
            onTap: () => _onProgramSelected(channel, channelIndex, program),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    program.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFF5F1EA),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_formatHour(start)} - ${_formatHour(stop)}',
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: const TextStyle(
                      color: Color(0xFFB9A995),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onProgramSelected(
    dynamic channel,
    int channelIndex,
    EpgProgramItem program,
  ) {
    if (!program.isCurrent) {
      _showProgramDetails(channel, program);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: channel['name']?.toString() ?? '',
          server: widget.server,
          username: widget.username,
          password: widget.password,
          streamId: channel['stream_id'].toString(),
          isLive: true,
          playlist: channels,
          initialIndex: channelIndex,
        ),
      ),
    );
  }

  Widget _buildChannelHeader(double columnWidth) {
    return Container(
      height: _timelineHeaderHeight,
      width: columnWidth,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        color: Color(0xFF16110D),
        border: Border(
          bottom: BorderSide(color: Color(0xFF2A211C)),
          right: BorderSide(color: Color(0xFF2A211C)),
        ),
      ),
      child: const Text(
        'CANAIS',
        style: TextStyle(
          color: Color(0xFFB9A995),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showProgramDetails(dynamic channel, EpgProgramItem program) {
    final start = program.start.toLocal();
    final stop = program.stop.toLocal();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF070503),
        title: const Row(
            children: [
              SizedBox(width: 4),
              Text(
                'GUIA',
                style: TextStyle(
                  color: Color(0xFFFF6D1A),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              channel['name']?.toString() ?? '',
              style: const TextStyle(color: Color(0xFFB9A995)),
            ),
            const SizedBox(height: 8),
            Text(
              'Horário local: ${_formatHour(start)} - ${_formatHour(stop)}',
              style: const TextStyle(color: Color(0xFFF5F1EA)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Fechar',
              style: TextStyle(color: Color(0xFFFF8A00)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700 ||
        MediaQuery.sizeOf(context).shortestSide < 600;
    final channelColumnWidth = isMobile ? 144.0 : 220.0;
    final currentTimeOffset = _currentTimeOffset;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF070503),
        iconTheme: IconThemeData(color: orange),
        title: const Row(
          children: [
            SizedBox(width: 4),
            Text(
              'GUIA',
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
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                itemCount: categories.length,
                itemBuilder: (ctx, i) {
                  final cat = categories[i];
                  final categoryId = cat['category_id'].toString();
                  final isSelected = selectedCategoryId == categoryId;
                  Future<void> selectCategory() => _loadChannels(categoryId);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: TvFocusable(
                      onTap: selectCategory,
                      child: ChoiceChip(
                        label: Text(
                          cat['category_name'] ?? '',
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFFF5F1EA)
                                : const Color(0xFFB9A995),
                            fontSize: 12,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: orange,
                        backgroundColor: const Color(0xFF070503),
                        showCheckmark: false,
                        onSelected: (_) => selectCategory(),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: loading
                  ? Center(child: CircularProgressIndicator(color: orange))
                  : Row(
                      children: [
                        SizedBox(
                          width: channelColumnWidth,
                          child: Column(
                            children: [
                              _buildChannelHeader(channelColumnWidth),
                              Expanded(
                                child: ListView.builder(
                                  controller: _channelScrollController,
                                  itemCount: channels.length,
                                  itemExtent: _channelRowHeight,
                                  itemBuilder: (ctx, i) => _buildChannelCell(
                                      channels[i], channelColumnWidth),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            controller: _timelineScrollController,
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: _timelineWidth,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Column(
                                    children: [
                                      _buildTimelineHeader(),
                                      Expanded(
                                        child: Stack(
                                          children: [
                                            ListView.builder(
                                              controller:
                                                  _programScrollController,
                                              itemCount: channels.length,
                                              itemExtent: _channelRowHeight,
                                              itemBuilder: (ctx, i) =>
                                                  _buildProgramRow(
                                                      channels[i], i),
                                            ),
                                            if (currentTimeOffset != null)
                                              Positioned(
                                                left: currentTimeOffset,
                                                top: 0,
                                                bottom: 0,
                                                child: IgnorePointer(
                                                  child: Container(
                                                    width: 2,
                                                    color:
                                                        const Color(0xFFFF3B30),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (currentTimeOffset != null)
                                    Positioned(
                                      left: (currentTimeOffset - 24)
                                          .clamp(0.0, _timelineWidth - 48)
                                          .toDouble(),
                                      top: 2,
                                      child: IgnorePointer(
                                        child: Container(
                                          width: 48,
                                          height: 18,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFF3B30),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            'AGORA',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
