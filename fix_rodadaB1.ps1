$screenPath = "lib\features\live_tv\screens\live_tv_screen.dart"
$widgetPath = "lib\features\live_tv\widgets\channel_list.dart"

New-Item -ItemType Directory -Force -Path "lib\features\live_tv\widgets" | Out-Null

$widgetContent = @'
import 'package:flutter/material.dart';

class ChannelList extends StatelessWidget {
  final List<Map<String, dynamic>> channels;
  final List<String> favoriteIds;
  final bool loading;
  final TextEditingController searchController;
  final ValueChanged<String> onFilterChanged;
  final void Function(Map<String, dynamic> channel, int index) onChannelTap;
  final void Function(String streamId) onToggleFavorite;

  const ChannelList({
    super.key,
    required this.channels,
    required this.favoriteIds,
    required this.loading,
    required this.searchController,
    required this.onFilterChanged,
    required this.onChannelTap,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: searchController,
            onChanged: onFilterChanged,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Pesquisar canal...',
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              filled: true,
              fillColor: const Color(0xFF2A2A2A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        Expanded(
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.deepOrange))
              : ListView.builder(
                  itemCount: channels.length,
                  itemBuilder: (ctx, i) {
                    final ch = channels[i];
                    final streamId = ch['stream_id'].toString();
                    final isFav = favoriteIds.contains(streamId);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      leading: SizedBox(
                        width: 45,
                        height: 45,
                        child: Image.network(
                          ch['stream_icon'] ?? '',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.tv, color: Colors.grey),
                        ),
                      ),
                      title: Text(
                        ch['name'] ?? '',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: Icon(
                          isFav ? Icons.star : Icons.star_border,
                          color: isFav ? Colors.amber : Colors.grey,
                          size: 22,
                        ),
                        onPressed: () => onToggleFavorite(streamId),
                      ),
                      onTap: () => onChannelTap(ch, i),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
'@
Set-Content -Path $widgetPath -Value $widgetContent -Encoding utf8
Write-Host "channel_list.dart criado" -ForegroundColor Green

Copy-Item $screenPath "$screenPath.bak" -Force
$lines = Get-Content $screenPath

$startIdx = -1
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'Widget _buildChannelList\(\)') { $startIdx = $i; break }
}
if ($startIdx -lt 0) {
    Write-Host "ERRO: Widget _buildChannelList() nao encontrado" -ForegroundColor Red
    return
}

$depth = 0; $endIdx = -1
for ($i = $startIdx; $i -lt $lines.Length; $i++) {
    foreach ($ch in $lines[$i].ToCharArray()) {
        if ($ch -eq '{') { $depth++ }
        elseif ($ch -eq '}') { $depth-- }
    }
    if ($depth -eq 0 -and $i -ge $startIdx) { $endIdx = $i; break }
}
if ($endIdx -lt 0) {
    Write-Host "ERRO: fechamento nao encontrado" -ForegroundColor Red
    return
}

$indent = ([regex]::Match($lines[$startIdx], '^(\s*)')).Groups[1].Value

$replacement = @(
    $indent + 'Widget _buildChannelList() {',
    $indent + '  return ChannelList(',
    $indent + '    channels: filteredChannels.cast<Map<String, dynamic>>(),',
    $indent + '    favoriteIds: favoriteIds,',
    $indent + '    loading: loadingChannels,',
    $indent + '    searchController: _searchController,',
    $indent + '    onFilterChanged: _filterChannels,',
    $indent + '    onChannelTap: _selectChannel,',
    $indent + '    onToggleFavorite: (streamId) async {',
    $indent + '      await FavoritesService.toggleFavorite(''live'', streamId);',
    $indent + '      await _loadFavorites();',
    $indent + '    },',
    $indent + '  );',
    $indent + '}'
)

$new = @()
if ($startIdx -gt 0) { $new += $lines[0..($startIdx-1)] }
$new += $replacement
if ($endIdx -lt ($lines.Length - 1)) { $new += $lines[($endIdx+1)..($lines.Length-1)] }

$imp = "import 'package:iptv_player/features/live_tv/widgets/channel_list.dart';"
$new = ($new | Where-Object { $_.Trim() -ne $imp })
$new = @($imp) + $new

Set-Content -Path $screenPath -Value $new -Encoding utf8
Write-Host "OK: ChannelList extraido (linhas $startIdx..$endIdx substituidas)" -ForegroundColor Green