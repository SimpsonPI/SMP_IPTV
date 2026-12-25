/// Converte datas do formato XMLTV (UTC) para o horário local do aparelho.
/// É o único lugar que deve saber como o XMLTV representa tempo.
///
/// Formato: "20241213173000 +0000"
/// - 14 dígitos: YYYYMMDDHHMMSS
/// - opcionalmente, fuso (ex: +0000)
class EpgTimeParser {
  static DateTime parse(String dateStr) {
    try {
      String clean = dateStr.replaceAll(' ', '');
      if (clean.length >= 14) {
        String yyyy = clean.substring(0, 4);
        String mm = clean.substring(4, 6);
        String dd = clean.substring(6, 8);
        String hh = clean.substring(8, 10);
        String min = clean.substring(10, 12);
        String ss = clean.substring(12, 14);

        String offset = '+00:00';
        if (clean.length >= 19) {
          String rawOffset = clean.substring(14);
          offset = '${rawOffset.substring(0, 3)}:${rawOffset.substring(3)}';
        }

        final isoString = "${yyyy}-${mm}-${dd}T${hh}:${min}:${ss}${offset}";
        return DateTime.parse(isoString).toLocal();
      }
    } catch (_) {
      // fallback silencioso
    }
    return DateTime.now();
  }

  /// Formata "HH:mm" com zero à esquerda.
  static String formatHour(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
