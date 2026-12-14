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
              fillColor: const Color(0xFF662E00),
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

