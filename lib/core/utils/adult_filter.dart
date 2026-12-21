/// Filtro centralizado de conteúdo adulto.
class AdultFilter {
  static const List<String> keywords = [
    'brazzers',
    'playboy',
    'for man',
    'redtraffic',
    'blowjob',
    'onlyfans',
    'sextreme',
    'venus',
    'adult swim',
    'adultswim',
    'adult',
    'xxx',
    'porn',
    'erotic',
    'erótico',
  ];

  static bool isAdult(String text) {
    final lower = text.toLowerCase();
    return keywords.any((k) => lower.contains(k));
  }
}
