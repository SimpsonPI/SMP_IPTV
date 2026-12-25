class SearchNormalizer {
  static String normalize(String text) {
    const accented = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const plain = 'aaaaaeeeeiiiiooooouuuucn';

    var result = text.toLowerCase().trim();

    for (var i = 0; i < accented.length; i++) {
      result = result.replaceAll(accented[i], plain[i]);
    }

    return result;
  }
}
