class ChannelRanker {
  /// Ordena os canais por qualidade (FHD > HD > SD > resto) e
  /// devolve no máximo [max] itens. Regra de negócio única para
  /// "quais canais mostrar para um jogo".
  static List<Map<String, dynamic>> rank(
    List<Map<String, dynamic>> channels, {
    int max = 3,
  }) {
    final sorted = List<Map<String, dynamic>>.from(channels)
      ..sort((a, b) {
        return _score(b['name'].toString())
            .compareTo(_score(a['name'].toString()));
      });
    return sorted.take(max).toList();
  }

  static int _score(String name) {
    final upper = name.toUpperCase();
    if (upper.contains('FHD')) return 3;
    if (upper.contains('HD')) return 2;
    if (upper.contains('SD')) return 1;
    return 0;
  }
}
