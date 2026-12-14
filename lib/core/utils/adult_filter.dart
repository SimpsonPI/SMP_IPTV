/// Filtro centralizado de conteúdo adulto.
/// Antes estava duplicado em live_tv_screen, movies_screen,
/// series_screen e football_repository.
class AdultFilter {
  static const List<String> keywords = [
    'adulto', 'xxx', 'porn', 'sex', 'sexy', '18+', 'erotic',
    'brazzers', 'playboy', 'for man', 'redtraffic', 'blowjob',
    'milf', 'hentai', 'shemale', 'fetish', 'bdsm', 'hardcore',
    'onlyfans', 'sextreme', 'venus',
  ];

  /// Detecta se o texto contém palavra-chave adulta.
  static bool isAdult(String text) {
    final lower = text.toLowerCase();
    return keywords.any((k) => lower.contains(k));
  }
}
