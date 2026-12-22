import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiFutebolService {
  static Future<List<Map<String, dynamic>>> fetchBrasileiraoTable(
      String apiKey) async {
    final url =
        Uri.parse('https://api.api-futebol.com.br/v1/campeonatos/10/tabela');
    final res = await http.get(url, headers: {
      'Authorization': 'Bearer $apiKey',
    });
    if (res.statusCode != 200) return [];
    final data = json.decode(res.body) as Map<String, dynamic>;
    final list = data['value'] as List? ?? [];
    return list.map((e) {
      final time = e['time'] as Map<String, dynamic>? ?? {};
      return {
        'position': e['posicao'] ?? 0,
        'team': time['nome_popular']?.toString() ?? '',
        'logo': time['escudo']?.toString() ?? '',
        'points': e['pontos'] ?? 0,
        'played': e['jogos'] ?? 0,
        'wins': e['vitorias'] ?? 0,
        'draws': e['empates'] ?? 0,
        'losses': e['derrotas'] ?? 0,
        'gd': e['saldo_gols'] ?? 0,
        'zone': e['faixa_classificacao']?.toString() ?? '',
      };
    }).toList();
  }
}
