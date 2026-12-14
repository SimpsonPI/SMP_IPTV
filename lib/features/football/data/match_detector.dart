import 'package:iptv_player/core/utils/adult_filter.dart';

class MatchDetector {
  static const List<String> _nonSoccerKeywords = [
    'nfl', 'futebol americano', 'super bowl',
    '49ers', 'rams', 'cowboys', 'chiefs', 'packers', 'patriots',
    'steelers', 'eagles', 'giants', 'jets', 'bears', 'lions',
    'saints', 'falcons', 'panthers', 'buccaneers', 'cardinals',
    'seahawks', 'ravens', 'bengals', 'browns', 'broncos', 'raiders',
    'chargers', 'dolphins', 'bills', 'texans', 'colts', 'jaguars',
    'titans', 'vikings',
    'boxe', 'boxing', 'ufc', 'mma', 'luta', 'wwe', 'aew',
    'nba', 'basquete', 'basquetebol', 'lakers', 'celtics', 'bulls',
    'warriors', 'heat', 'knicks', 'nets', 'bucks', '76ers',
    'clippers', 'mavericks', 'nuggets', 'suns',
    'vôlei', 'volei', 'tênis', 'tenis', 'beisebol', 'baseball', 'mlb',
    'hóquei', 'hockey', 'nhl', 'fórmula 1', 'formula 1', 'f1',
    'automobilismo', 'golfe', 'golf', 'rugby', 'surfe', 'surf',
    'skate', 'esports', 'e-sports', 'cblol', 'valorant', 'free fire',
  ];

  static const List<String> _replayKeywords = [
    'reprise', 'replay', 'gravado', 'gravada',
    'melhores momentos', 'highlights', 'compacto', 'resumo',
  ];

  static bool isSoccer(String title) {
    final lower = title.toLowerCase();
    return !_nonSoccerKeywords.any((k) => lower.contains(k));
  }

  static bool isReplay(String title) {
    final lower = title.toLowerCase();
    return _replayKeywords.any((k) => lower.contains(k));
  }

  static bool isMatch(String title) {
    final lower = title.toLowerCase();
    final hasSeparator = lower.contains(' x ') || lower.contains(' vs ');
    return hasSeparator &&
        isSoccer(title) &&
        !isReplay(title) &&
        !AdultFilter.isAdult(title);
  }

  static String cleanTitle(String title) {
    if (title.contains(' - ')) return title.split(' - ').first.trim();
    if (title.contains(':')) return title.split(':').first.trim();
    return title.trim();
  }
}