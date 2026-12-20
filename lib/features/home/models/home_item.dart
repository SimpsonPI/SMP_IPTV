class HomeItem {
  final String id;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String type; // 'live' | 'movie' | 'series'
  final String? streamUrl;

  HomeItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.imageUrl,
    required this.type,
    this.streamUrl,
  });
}
