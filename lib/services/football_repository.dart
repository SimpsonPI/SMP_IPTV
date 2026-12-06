import 'package:shared_preferences/shared_preferences.dart';
import 'package:iptv_player/features/football/data/models/match_model.dart';
import 'xtream_service.dart';

class FootballRepository {
  Future<List<MatchModel>> fetchMatchesFromEpg() async {
    print('🔍 [DEBUG] Iniciando busca de jogos via MeuGuia...');

    // 1. Busca os jogos que estão rolando hoje no MeuGuia
    final rawMatches = await XtreamService.fetchMatchesFromMeuGuia();
    print('📦 [DEBUG] MeuGuia retornou ${rawMatches.length} jogos.');

    if (rawMatches.isEmpty) {
      return [];
    }

    // 2. Pega as credenciais do usuário para buscar os canais no provedor
    final prefs = await SharedPreferences.getInstance();
    String server = prefs.getString('url') ?? prefs.getString('server') ?? '';
    if (server.endsWith('/')) server = server.substring(0, server.length - 1);
    final username = prefs.getString('username') ?? '';
    final password = prefs.getString('password') ?? '';

    if (server.isEmpty || username.isEmpty || password.isEmpty) {
      return [];
    }

    // 3. Busca os canais de esporte do provedor
    final sportChannels = await XtreamService.getSportChannels(
      server: server,
      username: username,
      password: password,
    );
    print(
        '📺 [DEBUG] Encontrados ${sportChannels.length} canais de esporte no provedor.');

    // 4. Agrupa os jogos e tenta achar um canal compatível
    final List<MatchModel> matches = [];
    for (var rawMatch in rawMatches) {
      final title = rawMatch['title'] ?? 'Jogo';
      final time = rawMatch['time'] ?? '--:--';

      // Tenta achar um canal do provedor que tenha o nome da competição (ex: "SporTV", "Premiere")
      // Como o MeuGuia não diz o canal, vamos apenas listar os canais de esporte como opções
      List<Map<String, String>> channelsOptions = [];

      for (var ch in sportChannels) {
        final chName = ch['name'].toString().toLowerCase();
        // Ex: Se o jogo for "Flamengo x Palmeiras", e o canal for "Premiere", adicionamos
        // Aqui é só um exemplo. O ideal é ter uma tabela de jogos x canais.
        if (chName.contains('premiere') ||
            chName.contains('sportv') ||
            chName.contains('espn')) {
          channelsOptions.add({
            'name': ch['name'],
            'stream_id': ch['stream_id'].toString(),
          });
        }
      }

      if (channelsOptions.isNotEmpty) {
        matches.add(MatchModel(
          title: title,
          time: time,
          channels: channelsOptions,
        ));
      }
    }

    return matches;
  }
}
