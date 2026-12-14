import 'package:iptv_player/core/utils/adult_filter.dart';

class MatchDetector {
  /// Retorna true se o tÃ­tulo do programa Ã© um jogo (ex: "Flamengo x Vasco")
  /// e nÃ£o Ã© conteÃºdo adulto.
  static bool isMatch(String title) {
    final lower = title.toLowerCase();
    final hasSeparator = lower.contains(' x ') || lower.contains(' vs ');
    return hasSeparator && !AdultFilter.isAdult(title);
  }

  /// Remove o sufixo de campeonato do tÃ­tulo:
  /// "Flamengo x Vasco - Campeonato Carioca" -> "Flamengo x Vasco"
  static String cleanTitle(String title) {
    if (title.contains(' - ')) {
      return title.split(' - ').first.trim();
    }
    if (title.contains(':')) {
      return title.split(':').first.trim();
    }
    return title.trim();
  }
}
