import 'package:iptv_player/core/utils/adult_filter.dart';

class MatchDetector {
  static const List<String> _nonSoccerKeywords = [
    'nfl',
    'futebol americano',
    'super bowl',
    'xfl',
    'usfl',
    'ufl',
    '49ers',
    'rams',
    'cowboys',
    'chiefs',
    'packers',
    'patriots',
    'steelers',
    'eagles',
    'giants',
    'jets',
    'bears',
    'lions',
    'saints',
    'falcons',
    'panthers',
    'buccaneers',
    'cardinals',
    'seahawks',
    'ravens',
    'bengals',
    'browns',
    'broncos',
    'raiders',
    'chargers',
    'dolphins',
    'bills',
    'texans',
    'colts',
    'jaguars',
    'titans',
    'vikings',
    'commanders',
    'nba',
    'wnba',
    'basquete',
    'basquetebol',
    'lakers',
    'celtics',
    'bulls',
    'warriors',
    'heat',
    'knicks',
    'nets',
    'bucks',
    '76ers',
    'clippers',
    'mavericks',
    'nuggets',
    'suns',
    'grizzlies',
    'pelicans',
    'thunder',
    'rockets',
    'spurs',
    'jazz',
    'timberwolves',
    'trail blazers',
    'pistons',
    'pacers',
    'cavaliers',
    'wizards',
    'hornets',
    'magic',
    'hawks',
    'raptors',
    'mlb',
    'beisebol',
    'baseball',
    'world series',
    'yankees',
    'dodgers',
    'astros',
    'red sox',
    'cubs',
    'braves',
    'mets',
    'padres',
    'phillies',
    'brewers',
    'mariners',
    'orioles',
    'rays',
    'twins',
    'white sox',
    'guardians',
    'tigers',
    'royals',
    'angels',
    'athletics',
    'rangers',
    'rockies',
    'diamondbacks',
    'nationals',
    'marlins',
    'pirates',
    'reds',
    'nhl',
    'hóquei',
    'hockey',
    'stanley cup',
    'boxe',
    'boxing',
    'ufc',
    'mma',
    'luta',
    'wwe',
    'aew',
    'bellator',
    'vôlei',
    'volei',
    'tênis',
    'tenis',
    'wimbledon',
    'roland garros',
    'atp',
    'wta',
    'fórmula 1',
    'formula 1',
    'f1',
    'automobilismo',
    'nascar',
    'indycar',
    'motogp',
    'golfe',
    'golf',
    'rugby',
    'surfe',
    'surf',
    'skate',
    'esports',
    'e-sports',
    'cblol',
    'valorant',
    'free fire',
  ];

  static const List<String> _replayKeywords = [
    'reprise',
    'replay',
    'gravado',
    'gravada',
    'melhores momentos',
    'highlights',
    'compacto',
    'resumo',
  ];

  static const List<String> _genericTitles = [
    'final',
    'semifinal',
    'quartas',
    'oitavas',
    'jogo',
    'partida',
    'ao vivo',
    'live',
    'hoje',
    'amanhã',
    'agora',
  ];

  static bool isSoccer(String title) {
    final lower = title.toLowerCase();
    return !_nonSoccerKeywords.any((k) => lower.contains(k));
  }

  static bool isReplay(String title) {
    final lower = title.toLowerCase();
    return _replayKeywords.any((k) => lower.contains(k));
  }

  /// Retorna "Time A x Time B" ou null se não for um jogo válido.
  static String? cleanTitle(String title) {
    final lower = title.toLowerCase();
    final xIdx = lower.indexOf(' x ');
    final vsIdx = lower.indexOf(' vs ');
    final idx = xIdx >= 0 ? xIdx : (vsIdx >= 0 ? vsIdx : -1);
    if (idx < 0) return null;

    String part1, part2;
    if (xIdx >= 0) {
      part1 = title.substring(0, xIdx).trim();
      part2 = title.substring(xIdx + 3).trim();
    } else {
      part1 = title.substring(0, vsIdx).trim();
      part2 = title.substring(vsIdx + 4).trim();
    }

    for (final sep in [': ', ' | ', ' - ', ' – ', '. ']) {
      final sepIdx = part1.lastIndexOf(sep);
      if (sepIdx >= 0) {
        final candidate = part1.substring(sepIdx + sep.length).trim();
        if (candidate.isNotEmpty) part1 = candidate;
      }
    }
    for (final sep in [' - ', ' – ', ' | ', ': ', ' (']) {
      final sepIdx = part2.indexOf(sep);
      if (sepIdx >= 0) {
        final candidate = part2.substring(0, sepIdx).trim();
        if (candidate.isNotEmpty) part2 = candidate;
      }
    }

    part1 = part1.replaceAll(RegExp(r'^[^\w]+|[^\w]+$'), '').trim();
    part2 = part2.replaceAll(RegExp(r'^[^\w]+|[^\w]+$'), '').trim();

    if (part1.length < 2 || part2.length < 2) return null;
    if (_genericTitles.contains(part1.toLowerCase())) return null;
    if (_genericTitles.contains(part2.toLowerCase())) return null;

    return '$part1 x $part2';
  }

  static bool isMatch(String title) {
    if (!isSoccer(title)) return false;
    if (isReplay(title)) return false;
    if (AdultFilter.isAdult(title)) return false;
    return cleanTitle(title) != null;
  }
}
