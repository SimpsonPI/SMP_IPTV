import 'package:flutter/material.dart';
import 'package:iptv_player/features/football/data/football_repository.dart';
import 'package:iptv_player/features/player/screens/player_screen.dart';
import 'package:iptv_player/core/widgets/overscan_padding.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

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
  final FootballRepository _repo = FootballRepository();
  Map<String, List<FootballMatch>> _matchesByGroup = {};
  bool _loading = true;
  String? _selectedGroup;
  bool _sidebarCollapsed = false;

  List<MapEntry<String, List<FootballMatch>>> get _visibleGroups {
    final entries = _matchesByGroup.entries.toList();
    if (_selectedGroup == null) return entries;
    return entries.where((entry) => entry.key == _selectedGroup).toList();
  }

  void _selectGroup(String? group) {
    setState(() => _selectedGroup = group);
  }

  void _selectAndCloseGroup(BuildContext context, String? group) {
    Navigator.pop(context);
    _selectGroup(group);
  }

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() => _loading = true);
    final res = await _repo.fetchMatches();
    if (!mounted) return;
    setState(() {
      _matchesByGroup = res;
      _loading = false;
    });
  }

  Future<void> _assistir(String streamId, String title) async {
    if (!mounted) return;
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
        ),
      ),
    );
  }

  void _openGroupDrawer() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF552700),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            TvFocusable(
              onTap: () => _selectAndCloseGroup(ctx, null),
              child: ListTile(
                leading: const Icon(
                  Icons.sports_soccer,
                  color: Colors.deepOrange,
                ),
                title: Text(
                  'Todos os campeonatos',
                  style: TextStyle(
                    color: _selectedGroup == null
                        ? Colors.deepOrange
                        : Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () => _selectAndCloseGroup(ctx, null),
              ),
            ),
            const Divider(color: Colors.white12),
            ..._matchesByGroup.keys.map((group) {
              void selectGroup() => _selectAndCloseGroup(ctx, group);
              return TvFocusable(
                onTap: selectGroup,
                child: ListTile(
                  leading: const Icon(
                    Icons.emoji_events,
                    color: Colors.deepOrange,
                    size: 20,
                  ),
                  title: Text(
                    group,
                    style: TextStyle(
                      color: _selectedGroup == group
                          ? Colors.deepOrange
                          : Colors.white,
                    ),
                  ),
                  trailing: Text(
                    '${_matchesByGroup[group]!.length}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                  onTap: selectGroup,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupSidebar() {
    Widget buildGroupTile({
      required String title,
      required IconData icon,
      required bool selected,
      required VoidCallback onTap,
      String? count,
    }) {
      final tile = ListTile(
        contentPadding: EdgeInsets.symmetric(
          horizontal: _sidebarCollapsed ? 16 : 12,
        ),
        minLeadingWidth: 0,
        horizontalTitleGap: _sidebarCollapsed ? 0 : 12,
        selected: selected,
        leading: Icon(icon, color: Colors.deepOrange, size: 20),
        title: _sidebarCollapsed
            ? null
            : Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.deepOrange : Colors.white,
                  fontSize: 13,
                ),
              ),
        trailing: _sidebarCollapsed || count == null
            ? null
            : Text(
                count,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
        onTap: onTap,
      );

      return TvFocusable(
        onTap: onTap,
        child: _sidebarCollapsed ? Tooltip(message: title, child: tile) : tile,
      );
    }

    void toggleSidebar() {
      setState(() => _sidebarCollapsed = !_sidebarCollapsed);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: _sidebarCollapsed ? 56 : 220,
      color: const Color(0xFF552700),
      child: Column(
        children: [
          Row(
            children: [
              TvFocusable(
                onTap: toggleSidebar,
                child: IconButton(
                  icon: Icon(
                    _sidebarCollapsed
                        ? Icons.chevron_right
                        : Icons.chevron_left,
                    color: Colors.deepOrange,
                  ),
                  onPressed: toggleSidebar,
                ),
              ),
              if (!_sidebarCollapsed)
                const Expanded(
                  child: Text(
                    'Campeonatos',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                buildGroupTile(
                  title: 'Todos',
                  icon: Icons.sports_soccer,
                  selected: _selectedGroup == null,
                  onTap: () => _selectGroup(null),
                ),
                const Divider(color: Colors.white12),
                ..._matchesByGroup.keys.map(
                  (group) => buildGroupTile(
                    title: group,
                    icon: Icons.emoji_events,
                    selected: _selectedGroup == group,
                    count: '${_matchesByGroup[group]!.length}',
                    onTap: () => _selectGroup(group),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = const Color(0xFF3F1D00);
    final panel = const Color(0xFF552700);
    final orange = const Color(0xFFFF6D1A);
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final visibleGroups = _visibleGroups;

    late final Widget content;
    if (_loading) {
      content = Center(child: CircularProgressIndicator(color: orange));
    } else if (_matchesByGroup.isEmpty && _selectedGroup == null) {
      content = const Center(
        child: Text(
          'Nenhum jogo de futebol hoje.',
          style: TextStyle(color: Color(0xFFB9A995)),
        ),
      );
    } else {
      final filterBannerCount = _selectedGroup == null ? 0 : 1;
      final emptyStateCount = visibleGroups.isEmpty ? 1 : 0;
      content = RefreshIndicator(
        onRefresh: _loadMatches,
        color: orange,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
          itemCount: filterBannerCount + visibleGroups.length + emptyStateCount,
          itemBuilder: (ctx, index) {
            if (_selectedGroup != null && index == 0) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.deepOrange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.filter_alt,
                      size: 16,
                      color: Colors.deepOrange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Filtrando: $_selectedGroup',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _selectGroup(null),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.deepOrange,
                      ),
                      child: const Text('Limpar'),
                    ),
                  ],
                ),
              );
            }

            final groupIndex = index - filterBannerCount;
            if (groupIndex >= visibleGroups.length) {
              return SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.6,
                child: const Center(
                  child: Text(
                    'Nenhum jogo neste campeonato.',
                    style: TextStyle(color: Color(0xFFB9A995)),
                  ),
                ),
              );
            }

            final entry = visibleGroups[groupIndex];
            final groupName = entry.key;
            final matches = entry.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Row(
                    children: [
                      Container(width: 4, height: 18, color: orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          groupName.toUpperCase(),
                          style: TextStyle(
                            color: orange,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${matches.length}',
                          style: TextStyle(
                            color: orange,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ...matches.map((match) => _buildMatchCard(match, orange)),
              ],
            );
          },
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: panel,
        iconTheme: IconThemeData(color: orange),
        title: const Text('FUTEBOL HOJE',
            style: TextStyle(color: Color(0xFFF5F1EA))),
        actions: [
          if (isMobile)
            IconButton(
              icon: const Icon(Icons.menu, color: Colors.deepOrange),
              tooltip: 'Campeonatos',
              onPressed: _openGroupDrawer,
            ),
          IconButton(
            icon: Icon(Icons.refresh, color: orange),
            onPressed: _loading ? null : _loadMatches,
          ),
        ],
      ),
      body: OverscanPadding(
        child: isMobile
            ? content
            : Row(
                children: [
                  _buildGroupSidebar(),
                  Expanded(child: content),
                ],
              ),
      ),
    );
  }

  Widget _buildMatchCard(FootballMatch m, Color orange) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final cardColor = const Color(0xFF211A15);

    final parts = m.title.split(RegExp(r'\s+[xX]\s+'));
    final homeName =
        m.homeTeam ?? (parts.length >= 2 ? parts[0].trim() : m.title);
    final awayName = m.awayTeam ?? (parts.length >= 2 ? parts[1].trim() : '');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: m.isLive ? Colors.redAccent : const Color(0xFF2A211C),
          width: m.isLive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Topo: status (direita)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (m.isLive)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.circle,
                          color: Color(0xFFF5F1EA), size: 8),
                      const SizedBox(width: 4),
                      Text(
                        m.score != null ? 'AO VIVO  ${m.score}' : 'AO VIVO',
                        style: const TextStyle(
                            color: Color(0xFFF5F1EA),
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time, color: orange, size: 14),
                    const SizedBox(width: 4),
                    Text('Hoje, ${m.time}',
                        style: TextStyle(
                            color: orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          // Times + logos + VS/score
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                  child: _buildTeamBlock(homeName, m.homeLogo, isMobile, orange,
                      alignEnd: true)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 14),
                child: Text(
                  m.isLive && m.score != null ? m.score! : 'VS',
                  style: TextStyle(
                    color: m.isLive
                        ? const Color(0xFFF5F1EA)
                        : const Color(0xFFB9A995),
                    fontSize: isMobile ? 16 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                  child: _buildTeamBlock(awayName, m.awayLogo, isMobile, orange,
                      alignEnd: false)),
            ],
          ),
          const SizedBox(height: 12),
          // Canais
          if (m.channels.isEmpty && m.broadcasterNames.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2A211C),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Canal não encontrado na sua lista.',
                style: const TextStyle(
                    color: Color(0xFFB9A995),
                    fontStyle: FontStyle.italic,
                    fontSize: 12),
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...m.channels.map((ch) {
                  Future<void> watchChannel() =>
                      _assistir(ch['stream_id'].toString(), m.title);
                  return TvFocusable(
                    onTap: watchChannel,
                    child: InkWell(
                      onTap: watchChannel,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: orange.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: const Color(0xFFFF8A00).withOpacity(0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.play_arrow,
                                color: Color(0xFFFF8A00), size: 16),
                            const SizedBox(width: 4),
                            Text(
                              ch['name'] ?? '',
                              style: const TextStyle(
                                  color: Color(0xFFFF8A00),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (m.broadcasterNames.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Text(
                      'Transmissão oficial: ${m.broadcasterNames.join(', ')}',
                      style: const TextStyle(
                        color: Color(0xFFB9A995),
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTeamBlock(
      String name, String? logoUrl, bool isMobile, Color orange,
      {required bool alignEnd}) {
    final logoSize = isMobile ? 38.0 : 46.0;
    final logoWidget = _buildLogo(logoUrl, logoSize, orange);
    final text = Flexible(
      child: Text(
        name,
        textAlign: alignEnd ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          color: const Color(0xFFF5F1EA),
          fontWeight: FontWeight.bold,
          fontSize: isMobile ? 13 : 15,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
    return Row(
      mainAxisAlignment:
          alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: alignEnd
          ? [text, const SizedBox(width: 8), logoWidget]
          : [logoWidget, const SizedBox(width: 8), text],
    );
  }

  Widget _buildLogo(String? logoUrl, double size, Color orange) {
    if (logoUrl == null || logoUrl.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.black26,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2A211C)),
        ),
        child: Icon(Icons.sports_soccer,
            color: orange.withOpacity(0.7), size: size * 0.55),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: Colors.black45, blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Image.network(
        logoUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(Icons.sports_soccer,
            color: orange.withOpacity(0.7), size: size * 0.55),
      ),
    );
  }
}
