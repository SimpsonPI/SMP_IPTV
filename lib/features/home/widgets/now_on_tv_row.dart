import 'package:flutter/material.dart';
import '../../../core/widgets/auto_scroll_row.dart';
import '../../../core/widgets/section_header.dart';
import '../../epg/data/epg_models.dart';

/// Sanitiza a URL da logo:
/// - Troca http:// por https:// (evita bloqueio de mixed-content).
/// - Trata URLs vazias ou com caracteres invalidos.
/// - Detecta placeholders conhecidos (Imgur "does not exist", etc.)
///   e retorna null para o card cair no icone padrao.
String? sanitizeLogoUrl(String? raw) {
  if (raw == null) return null;
  var url = raw.trim();
  if (url.isEmpty) return null;

  final lower = url.toLowerCase();
  if (lower.contains('imgur.com') &&
      (lower.contains('removed') ||
       lower.contains('doesnotexist') ||
       lower.contains('not-exist') ||
       lower.contains('placeholder'))) {
    return null;
  }

  if (url.startsWith('http://')) {
    url = 'https://${url.substring('http://'.length)}';
  }

  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    return null;
  }

  return url;
}

class NowOnTvItem {
  final String channelName;
  final String? channelLogo;
  final String? streamId;
  final String? category;
  final EpgProgramItem? program;

  NowOnTvItem({
    required this.channelName,
    this.channelLogo,
    this.streamId,
    this.category,
    this.program,
  });
}

enum _NowOnTvCategory {
  todos('Todos'),
  noticias('Notícias'),
  filmes('Filmes'),
  esportes('Esportes'),
  documentarios('Documentário'),
  infantis('Infantil');

  final String label;
  const _NowOnTvCategory(this.label);
}

class NowOnTvRow extends StatefulWidget {
  final List<NowOnTvItem> items;
  final void Function(NowOnTvItem) onTap;
  final int minPerCategory;

  const NowOnTvRow({
    super.key,
    required this.items,
    required this.onTap,
    this.minPerCategory = 8,
  });

  @override
  State<NowOnTvRow> createState() => _NowOnTvRowState();
}

class _NowOnTvRowState extends State<NowOnTvRow> {
  _NowOnTvCategory _selected = _NowOnTvCategory.todos;

  static const List<_NowOnTvCategory> _highlightCategories = [
    _NowOnTvCategory.noticias,
    _NowOnTvCategory.filmes,
    _NowOnTvCategory.esportes,
    _NowOnTvCategory.documentarios,
    _NowOnTvCategory.infantis,
  ];

  // Keywords usadas APENAS como fallback quando o canal nao traz categoria.
  static const Map<_NowOnTvCategory, List<String>> _keywords = {
    _NowOnTvCategory.noticias: [
      'noticia', 'noticias', 'news', 'jornal', 'jornalismo',
      'globonews', 'globo news', 'bandnews', 'band news',
      'record news', 'recordnews', 'cnn', 'jovem pan', 'jp news',
      'cnbc', 'bbc', 'sbt news', 'times brasil', 'france 24',
      'dw', 'euronews', 'bloomberg', 'tv brasil', 'tv senado',
      'tv camara', 'canal gov', 'nbr', 'al jazeera',
    ],
    _NowOnTvCategory.filmes: [
      'filme', 'filmes', 'movie', 'movies', 'cinema', 'cine',
      'telecine', 'hbo', 'megapix', 'tnt', 'space', 'paramount',
      'warner', 'amc', 'axn', 'sony', 'star', 'studio universal',
      'universal', 'cinemax', 'syfy', 'tcm', 'a&e', 'fx', 'fxx',
      'eurochannel', 'curta', 'arte', 'mubi',
    ],
    _NowOnTvCategory.esportes: [
      'esporte', 'esportes', 'sport', 'sports', 'futebol',
      'sportv', 'espn', 'premiere', 'combate', 'band sports',
      'bandsports', 'dazn', 'caze', 'nosso futebol', 'ufc', 'nba',
      'goat', 'esporte interativo', 'fox sports', 'gol tv',
      'eurosport', 'beinsports', 'bein', 'formula 1', 'f1',
    ],
    _NowOnTvCategory.documentarios: [
      'documentario', 'documentarios', 'doc', 'docs', 'history',
      'natgeo', 'national geographic', 'nat geo', 'discovery',
      'animal planet', 'ciencia', 'agro', 'futura', 'investigacao',
      'home & health', 'h&h', 'tlc', 'hgtv', 'food network', 'travel',
      'investigation discovery', 'bio', 'canal rural', 'terraviva',
      'agrobrasil', 'agro+', 'agro plus',
    ],
    _NowOnTvCategory.infantis: [
      'infantil', 'infantis', 'kids', 'kid', 'desenho', 'desenhos',
      'cartoon', 'cartoonito', 'cartoon network', 'nickelodeon',
      'nick', 'nick jr', 'nickjr', 'disney', 'disney channel',
      'disney junior', 'disney xd', 'gloob', 'gloobinho',
      'discovery kids', 'tooncast', 'baby', 'babytv', 'baby tv',
      'junior', 'boomerang', 'zoomoo', 'tv ratimbum', 'ra tim bum',
      'turma da monica', 'pbs kids', 'sprout', 'universal kids',
      'dreamworks',
    ],
  };

  String _normalize(String input) {
    const accents = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
      'é': 'e', 'ê': 'e', 'ë': 'e',
      'í': 'i', 'î': 'i', 'ï': 'i',
      'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
      'ú': 'u', 'û': 'u', 'ü': 'u',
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

  String _channelKey(NowOnTvItem item) {
    final clean = _normalize(item.channelName)
        .replaceAll(RegExp(r'\b(fhd|uhd|4k|hd|sd|h265|hevc|vip|alt)\b'), ' ')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isNotEmpty) return clean;
    if (item.streamId != null && item.streamId!.isNotEmpty) {
      return 'id_${item.streamId!}';
    }
    return _normalize(item.channelName);
  }

  List<NowOnTvItem> _deduplicate(List<NowOnTvItem> source) {
    final seen = <String>{};
    final unique = <NowOnTvItem>[];
    for (final item in source) {
      final key = _channelKey(item);
      if (seen.add(key)) {
        unique.add(item);
      }
    }
    return unique;
  }

  /// Tenta classificar pela categoria real do provedor (campo [NowOnTvItem.category]).
  /// So cai nas keywords se a categoria nao existir ou nao reconhecer.
  _NowOnTvCategory? _categoryFor(NowOnTvItem item) {
    final cat = item.category;
    if (cat != null && cat.trim().isNotEmpty) {
      final norm = _normalize(cat);
      for (final highlight in _highlightCategories) {
        final labelNorm = _normalize(highlight.label);
        if (norm.contains(labelNorm) || labelNorm.contains(norm)) {
          return highlight;
        }
      }
      // Reconhece variacoes comuns de nome de categoria
      if (norm.contains('news') || norm.contains('notic') || norm.contains('jornal')) {
        return _NowOnTvCategory.noticias;
      }
      if (norm.contains('movie') || norm.contains('film') || norm.contains('cine')) {
        return _NowOnTvCategory.filmes;
      }
      if (norm.contains('sport') || norm.contains('esport') || norm.contains('futebol')) {
        return _NowOnTvCategory.esportes;
      }
      if (norm.contains('doc') || norm.contains('discovery') || norm.contains('history')) {
        return _NowOnTvCategory.documentarios;
      }
      if (norm.contains('kid') || norm.contains('infant') || norm.contains('cartoon') ||
          norm.contains('nick') || norm.contains('disney') || norm.contains('gloob')) {
        return _NowOnTvCategory.infantis;
      }
    }
    // Fallback: palavras-chave no nome do canal
    return _categoryByKeywords(item);
  }

  _NowOnTvCategory? _categoryByKeywords(NowOnTvItem item) {
    final nameNorm = _normalize(item.channelName);
    _NowOnTvCategory? bestCat;
    var bestScore = 0;
    for (final cat in _highlightCategories) {
      final terms = _keywords[cat] ?? const [];
      var score = 0;
      for (final term in terms) {
        final weight = term.contains(' ') ? 8 : 5;
        if (nameNorm.contains(term)) score += weight;
      }
      if (score > bestScore) {
        bestScore = score;
        bestCat = cat;
      }
    }
    return bestCat;
  }

  Map<_NowOnTvCategory, List<NowOnTvItem>> _buildBuckets(
    List<NowOnTvItem> uniqueItems,
  ) {
    final buckets = <_NowOnTvCategory, List<NowOnTvItem>>{
      for (final cat in _highlightCategories) cat: <NowOnTvItem>[],
    };

    for (final item in uniqueItems) {
      final cat = _categoryFor(item);
      if (cat != null) {
        buckets[cat]!.add(item);
      }
    }

    // Deduplica dentro de cada bucket e ordena por nome
    for (final cat in _highlightCategories) {
      final list = buckets[cat]!;
      final seen = <String>{};
      final uniqueInBucket = <NowOnTvItem>[];
      for (final item in list) {
        final key = _channelKey(item);
        if (seen.add(key)) {
          uniqueInBucket.add(item);
        }
      }
      uniqueInBucket.sort(
        (a, b) => _normalize(a.channelName).compareTo(_normalize(b.channelName)),
      );
      buckets[cat] = uniqueInBucket;
    }

    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    final uniqueItems = _deduplicate(widget.items);
    if (uniqueItems.isEmpty) return const SizedBox.shrink();

    final buckets = _buildBuckets(uniqueItems);
    final displayedItems = _selected == _NowOnTvCategory.todos
        ? uniqueItems
        : (buckets[_selected] ?? const <NowOnTvItem>[]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Agora na TV'),
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: _NowOnTvCategory.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = _NowOnTvCategory.values[index];
              final isSelected = cat == _selected;
              return ChoiceChip(
                label: Text(cat.label),
                selected: isSelected,
                showCheckmark: false,
                selectedColor: const Color(0xFFFF6D1A),
                backgroundColor: const Color(0xFF1E1E22),
                side: BorderSide(
                  color: isSelected
                      ? const Color(0xFFFF6D1A)
                      : Colors.white12,
                ),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.black : Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _selected = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        if (displayedItems.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Text(
              'Nenhum canal encontrado nesta categoria agora.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          )
        else
          AutoScrollRow(
            height: 240,
            itemCount: displayedItems.length,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemBuilder: (_, i) {
              final item = displayedItems[i];
              return _NowOnTvCard(
                item: item,
                onTap: () => widget.onTap(item),
              );
            },
          ),
      ],
    );
  }
}

// ============================================================
// Card do canal/programa
// - Logo SEM fundo branco (fica sobre o fundo escuro do card)
// ============================================================
class _NowOnTvCard extends StatelessWidget {
  final NowOnTvItem item;
  final VoidCallback onTap;

  const _NowOnTvCard({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final program = item.program;
    final hasProgram = program != null;

    double progress = 0;
    if (hasProgram) {
      final now = DateTime.now().toLocal();
      final start = program.localStart;
      final stop = program.localStop;
      final total = stop.difference(start).inSeconds;
      if (total > 0) {
        final elapsed = now.difference(start).inSeconds;
        progress = (elapsed / total).clamp(0.0, 1.0);
      }
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180,
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                // Logo sem faixa branca: fundo escuro do card
                Container(
                  height: 110,
                  width: double.infinity,
                  color: Colors.transparent,
                  padding: const EdgeInsets.all(12),
                  child: Builder(
                    builder: (_) {
                      final safeUrl = sanitizeLogoUrl(item.channelLogo);
                      if (safeUrl == null) {
                        return const Icon(Icons.live_tv, size: 48, color: Colors.grey);
                      }
                      return Image.network(
                        safeUrl,
                        fit: BoxFit.contain,
                        headers: const {
                          'User-Agent':
                              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36',
                          'Referer': 'https://www.google.com/',
                        },
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.live_tv,
                          size: 48,
                          color: Colors.grey,
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'AO VIVO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
              child: Text(
                item.channelName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                hasProgram ? program.title : 'Programação indisponível',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFF6D1A)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
              child: Text(
                hasProgram
                    ? '${program.startFormatted} - ${program.endFormatted}'
                    : '--:-- - --:--',
                style: const TextStyle(fontSize: 10, color: Colors.white54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}