import 'package:flutter/material.dart';
import 'package:iptv_player/features/football/data/football_repository.dart';
import 'package:iptv_player/features/football/data/football_models.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';
import 'package:flutter/services.dart'; // para Clipboard
import 'package:iptv_player/core/utils/stream_url_builder.dart';

class FutebolHojeScreen extends StatefulWidget {
  final String server;
  final String username;
  final String password;
  const FutebolHojeScreen({
    super.key,
    required this.server,
    required this.username,
    required this.password,
  });
  @override
  State<FutebolHojeScreen> createState() => _FutebolHojeScreenState();
}

class _FutebolHojeScreenState extends State<FutebolHojeScreen> {
  Map<String, List<FootballMatch>> _matchesByGroup = {};
  bool _loading = true;
  String? _selectedLeague;

  static const Color orange = Color(0xFFFF6D1A);
  static const Color bg = Color(0xFF070503);
  static const Color panel = Color(0xFF16110D);
  static const Color elevated = Color(0xFF211A15);
  static const Color primaryText = Color(0xFFF5F1EA);
  static const Color secondaryText = Color(0xFFB9A995);
  static const Color disabledText = Color(0xFF7C6E61);
  static const Color border = Color(0xFF2A211C);

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _copyStreamUrl(String streamId, String channelName) async {
    final url = await StreamUrlBuilder.buildLiveUrl(streamId);
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Link de $channelName copiado'),
        backgroundColor: const Color(0xFF211A15),
      ),
    );
  }

  Future<void> _loadMatches() async {
    setState(() => _loading = true);

    try {
      final repo = FootballRepository(
        server: widget.server,
        username: widget.username,
        password: widget.password,
      );

      final results = await repo.fetchMatches();

      if (!mounted) return;

      setState(() {
        _matchesByGroup = results;
        _selectedLeague = null;
        _loading = false;
      });

      debugPrint(
        '[FUTEBOL] ${results.values.fold<int>(0, (total, list) => total + list.length)} jogos carregados',
      );
    } catch (e, stack) {
      debugPrint('[FUTEBOL] ERRO: $e\n$stack');

      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao carregar jogos: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<MapEntry<String, List<FootballMatch>>> get _visibleGroups {
    final entries = _matchesByGroup.entries.toList();

    if (_selectedLeague == null) {
      return entries;
    }

    final filtered =
        entries.where((entry) => entry.key == _selectedLeague).toList();

    return filtered.isEmpty ? entries : filtered;
  }

  List<FootballMatch> _allMatchesSorted() {
    final all = <FootballMatch>[];
    for (final entry in _visibleGroups) {
      all.addAll(entry.value);
    }
    all.sort((a, b) {
      final da = a.matchDate ?? DateTime.now();
      final db = b.matchDate ?? DateTime.now();
      return da.compareTo(db);
    });
    return all;
  }

  void _assistir(String streamId, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          channelName: title,
          server: widget.server,
          username: widget.username,
          password: widget.password,
          streamId: streamId,
          isLive: true,
          playlist: _footballPlaylist(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    return Scaffold(
      backgroundColor: bg,
      drawer: _buildChampionshipDrawer(context),
      body: SafeArea(
        top: true,
        child: Column(
          children: [
            // Barra de titulo fixa no topo (largura total, acima de sidebar e cards)
            Container(
              width: double.infinity,
              color: bg,
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
              child: Row(
                children: [
                  Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(Icons.menu, color: Colors.white),
                      tooltip: 'Campeonatos',
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                  Container(
                    width: 4,
                    height: 22,
                    color: orange,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'FUTEBOL AO VIVO',
                      style: TextStyle(
                        color: orange,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: border, height: 1),
            Expanded(
              child: OverscanPadding(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: orange))
                    : Row(
                        children: [
                          if (!isMobile) _buildLeagueSidebar(),
                          Expanded(child: _buildMatchList()),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeagueSidebar() {
    final groups = _matchesByGroup.keys.toList();
    return Container(
      width: 240,
      decoration: const BoxDecoration(
        color: panel,
        border: Border(right: BorderSide(color: border, width: 1)),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        itemCount: groups.length + 1,
        itemBuilder: (_, i) {
          final isAll = i == 0;
          final league = isAll ? null : groups[i - 1];
          final selected = _selectedLeague == league;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: TvFocusable(
              onTap: () => setState(() => _selectedLeague = league),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? orange.withValues(alpha: 0.18) : elevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected ? orange : border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isAll ? Icons.sports_soccer : Icons.emoji_events,
                      color: selected ? orange : secondaryText,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isAll ? 'Todos os campeonatos' : league!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? primaryText : secondaryText,
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMatchList() {
    final matches = _allMatchesSorted();
    if (matches.isEmpty) {
      return const Center(
          child: Text('Nenhum jogo disponível',
              style: TextStyle(color: secondaryText)));
    }
    return RefreshIndicator(
      color: orange,
      onRefresh: _loadMatches,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: matches.length,
        itemBuilder: (_, i) => _buildMatchRow(matches[i]),
      ),
    );
  }

  Widget _buildMatchRow(FootballMatch m) {
    final date = m.matchDate ?? DateTime.now();
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
    final weekday = _weekday(date);
    final status = m.status == 'in'
        ? 'Ao Vivo'
        : (m.status == 'post' ? 'Encerrado' : 'Não começou');

    return TvFocusable(
      onTap: () {
        if (m.channels.isNotEmpty) {
          _assistir(m.channels.first['stream_id'].toString(), m.title);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: elevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Data + hora
                SizedBox(
                  width: MediaQuery.sizeOf(context).width < 700 ? 60 : 90,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$dateStr $weekday',
                          style: const TextStyle(
                              color: secondaryText,
                              fontSize: 10,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(m.time,
                          style: const TextStyle(
                              color: primaryText,
                              fontSize: 13,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Time casa
                Expanded(child: _teamRow(m.homeTeam ?? '', m.homeLogo)),
                // Placar / VS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        m.score ?? 'VS',
                        style: TextStyle(
                          color: m.isLive ? orange : primaryText,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(status,
                          style: TextStyle(
                              color: m.status == 'in'
                                  ? const Color(0xFFE53935)
                                  : disabledText,
                              fontSize: 9)),
                    ],
                  ),
                ),
                // Time visitante
                Expanded(
                    child:
                        _teamRow(m.awayTeam ?? '', m.awayLogo, reverse: true)),
                const SizedBox(width: 12),
                // Sino
                const Icon(Icons.notifications_none,
                    color: disabledText, size: 18),
              ],
            ),
            // Canais / links
            if (m.channels.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: m.channels.map((ch) {
                    final name = ch['name']?.toString() ?? '';
                    final streamId = ch['stream_id']?.toString() ?? '';
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TvFocusable(
                          onTap: () =>
                              _assistir(streamId, '${m.title} - $name'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: orange.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: orange, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.play_arrow,
                                    color: orange, size: 12),
                                const SizedBox(width: 3),
                                Text(name,
                                    style: const TextStyle(
                                        color: primaryText, fontSize: 10)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        TvFocusable(
                          onTap: () => _copyStreamUrl(streamId, name),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: elevated,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: border, width: 1),
                            ),
                            child: const Icon(Icons.copy,
                                color: secondaryText, size: 12),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              )
            else if (m.broadcasterNames.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Onde passa: ${m.broadcasterNames.join(', ')}',
                  style: const TextStyle(color: secondaryText, fontSize: 10),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _teamRow(String name, String? logo, {bool reverse = false}) {
    final children = [
      if (logo != null && logo.isNotEmpty)
        Image.network(logo,
            width: 32,
            height: 32,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.shield, color: disabledText, size: 32)),
      const SizedBox(width: 8),
      Flexible(
        child: Text(name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: reverse ? TextAlign.right : TextAlign.left,
            style: const TextStyle(
                color: primaryText, fontSize: 13, fontWeight: FontWeight.w500)),
      ),
    ];
    return Row(
      mainAxisAlignment:
          reverse ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: reverse ? children.reversed.toList() : children,
    );
  }

  String _weekday(DateTime d) {
    const days = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    return days[d.weekday - 1];
  }

  // ============================================================
  // Drawer lateral de campeonatos (funciona no vertical e horizontal)
  // ============================================================
  Widget _buildChampionshipDrawer(BuildContext context) {
    final groups = _matchesByGroup.keys.toList();
    return Drawer(
      backgroundColor: panel,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Campeonatos',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(color: border),
            Expanded(
              child: ListView.builder(
                itemCount: groups.length + 1,
                itemBuilder: (context, index) {
                  final isAll = index == 0;
                  final league = isAll ? null : groups[index - 1];
                  final selected = _selectedLeague == league;
                  return ListTile(
                    leading: Icon(
                      isAll ? Icons.sports_soccer : Icons.emoji_events,
                      color: selected ? orange : secondaryText,
                    ),
                    title: Text(
                      isAll ? 'Todos os campeonatos' : league!,
                      style: TextStyle(
                        color: selected ? primaryText : secondaryText,
                        fontSize: 13,
                      ),
                    ),
                    selected: selected,
                    selectedTileColor: orange.withValues(alpha: 0.15),
                    onTap: () {
                      setState(() => _selectedLeague = league);
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Monta playlist de canais a partir dos jogos visiveis.
  // Se o model FootballMatch tiver campos de canal (ex.: channelStreamId/channelName),
  // adapte aqui; caso contrario, retorna lista vazia.
  List<Map<String, dynamic>> _footballPlaylist() {
    final result = <Map<String, dynamic>>[];
    for (final entry in _visibleGroups) {
      for (final match in entry.value) {
        final dynamic m = match;
        try {
          final streamId = (m.channelStreamId ?? m.streamId ?? '').toString();
          final name = (m.channelName ?? m.title ?? entry.key).toString();
          if (streamId.isNotEmpty) {
            result.add({
              'stream_id': streamId,
              'name': name,
              'category': entry.key,
            });
          }
        } catch (_) {}
      }
    }
    return result;
  }
}
