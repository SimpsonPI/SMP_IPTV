enum HomeHighlightCategory {
  noticias('Notícias', 'NOTÍCIAS'),
  filmes('Filmes', 'FILMES'),
  esportes('Esportes', 'ESPORTES'),
  documentarios('Documentário', 'DOCUMENTÁRIO'),
  infantis('Infantil', 'INFANTIL');

  final String label;
  final String badge;
  const HomeHighlightCategory(this.label, this.badge);
}

class CategoryHighlightsService {
  static const Map<HomeHighlightCategory, List<String>> _keywords = {
    HomeHighlightCategory.noticias: [
      'noticia',
      'noticias',
      'news',
      'jornal',
      'jornalismo',
      'globonews',
      'bandnews',
      'record news',
      'cnn',
      'jovem pan news',
    ],
    HomeHighlightCategory.filmes: [
      'filme',
      'filmes',
      'movie',
      'movies',
      'cinema',
      'cine',
      'telecine',
      'megapix',
      'tnt',
      'space',
      'paramount',
      'warner',
    ],
    HomeHighlightCategory.esportes: [
      'esporte',
      'esportes',
      'sport',
      'sports',
      'futebol',
      'sportv',
      'espn',
      'premiere',
      'combate',
      'band sports',
      'dazn',
    ],
    HomeHighlightCategory.documentarios: [
      'documentario',
      'documentarios',
      'doc',
      'docs',
      'history',
      'natgeo',
      'national geographic',
      'discovery',
      'animal planet',
    ],
    HomeHighlightCategory.infantis: [
      'infantil',
      'infantis',
      'kids',
      'kid',
      'desenho',
      'desenhos',
      'cartoon',
      'nickelodeon',
      'nick',
      'disney',
      'gloob',
    ],
  };

  static String _normalize(String input) {
    const accents = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    final lower = input.toLowerCase().trim();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(accents[ch] ?? ch);
    }
    return buffer.toString();
  }

  /// Recebe a lista já deduplicada e filtrada (sem adulto/rádio).
  static Map<HomeHighlightCategory, List<dynamic>> groupChannels(
    List<dynamic> channels, {
    int maxPerCategory = 15,
  }) {
    final result = <HomeHighlightCategory, List<dynamic>>{
      for (final cat in HomeHighlightCategory.values) cat: [],
    };

    for (final channel in channels) {
      // Adapte os getters abaixo para o seu modelo real de canal (ex.: LiveChannel)
      final name = _normalize((channel.name ?? '').toString());
      final group = _normalize((channel.categoryName ?? '').toString());
      final haystack = '$group $name';

      // Evita que canais esportivos entrem em filmes por falso positivo em "cine/premiere"
      if (_matches(haystack, HomeHighlightCategory.esportes)) {
        _addIfSpace(
            result[HomeHighlightCategory.esportes]!, channel, maxPerCategory);
        continue;
      }

      for (final category in HomeHighlightCategory.values) {
        if (category == HomeHighlightCategory.esportes) continue;
        if (_matches(haystack, category)) {
          _addIfSpace(result[category]!, channel, maxPerCategory);
          break;
        }
      }
    }

    return result;
  }

  static bool _matches(String haystack, HomeHighlightCategory category) {
    final terms = _keywords[category] ?? const [];
    return terms.any((term) => haystack.contains(term));
  }

  static void _addIfSpace(List<dynamic> list, dynamic item, int max) {
    if (list.length < max) list.add(item);
  }
}
