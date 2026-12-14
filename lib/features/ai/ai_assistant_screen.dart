import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'role': 'model',
      'text':
          'Olá! Sou o Assistente SMP. Posso te ajudar a encontrar jogos, filmes ou canais. O que você procura hoje?'
    }
  ];
  bool _isLoading = false;

  // FUNÇÃO QUE BUSCA OS JOGOS NA ESPN (MÚLTIPLAS LIGAS)
  Future<String> _buscarJogosNaEspn({DateTime? data}) async {
    try {
      final dataAlvo = data ?? DateTime.now();
      final dataFormatada =
          "${dataAlvo.year}${dataAlvo.month.toString().padLeft(2, '0')}${dataAlvo.day.toString().padLeft(2, '0')}";

      // Lista de ligas para buscar de uma vez
      final ligas = [
        'bra.1', // Brasileirão Série A
        'bra.2', // Brasileirão Série B
        'bra.copa_do_brasil', // Copa do Brasil
        'conmebol.libertadores', // Libertadores
        'conmebol.sudamericana', // Sul-Americana
        'uefa.champions', // Champions League
        'all' // Fallback para outras ligas
      ];

      String listaJogos = "JOGOS PARA ${dataAlvo.day}/${dataAlvo.month}:\n";
      bool encontrouJogo = false;

      for (String liga in ligas) {
        final url = Uri.parse(
            'https://site.api.espn.com/apis/site/v2/sports/soccer/$liga/scoreboard?dates=$dataFormatada');
        final res = await http.get(url);

        if (res.statusCode == 200) {
          final dataJson = json.decode(res.body);
          final events = dataJson['events'] as List? ?? [];

          for (var e in events) {
            final name = e['name'] ?? '';
            final status = e['status']['type']['state'] ?? 'pre';
            final broadcasts =
                e['competitions'][0]['broadcasts'] as List? ?? [];

            String canais = "";
            for (var b in broadcasts) {
              final names = b['names'] as List? ?? [];
              canais += "${names.join(', ')} ";
            }

            String statusTexto = status == 'in'
                ? 'AO VIVO'
                : (status == 'post' ? 'FINALIZADO' : 'AGENDADO');

            // Adiciona à lista apenas se não for duplicado
            String linhaJogo =
                "- $name ($statusTexto) - Transmissão: ${canais.isNotEmpty ? canais : 'Não informado'}\n";
            if (!listaJogos.contains(linhaJogo)) {
              listaJogos += linhaJogo;
              encontrouJogo = true;
            }
          }
        }
      }

      if (!encontrouJogo)
        return "Não há jogos de futebol programados para a data ${dataAlvo.day}/${dataAlvo.month}.";

      return listaJogos;
    } catch (e) {
      return "Erro ao buscar jogos: $e";
    }
  }

  // --- FUNÇÃO PRINCIPAL: CHAMA A API DO GEMINI ---
  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty || _isLoading) return;

    final userText = _controller.text.trim();
    final apiKey = dotenv.env['GEMINI_API_KEY'];

    if (apiKey == null || apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Chave da API não configurada no .env'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      _messages.add({'role': 'user', 'text': userText});
      _controller.clear();
      _isLoading = true;
    });

    try {
      // LÓGICA PARA DETECTAR "AMANHÃ" OU "ONTEM"
      DateTime dataBusca = DateTime.now();
      final lowerText = userText.toLowerCase();

      if (lowerText.contains('amanhã') || lowerText.contains('amanha')) {
        dataBusca = DateTime.now().add(const Duration(days: 1));
      } else if (lowerText.contains('ontem')) {
        dataBusca = DateTime.now().subtract(const Duration(days: 1));
      }

      // CHAMA A FUNÇÃO AUXILIAR CORRETA
      final jogosDoDia = await _buscarJogosNaEspn(data: dataBusca);

      final dataFormatada =
          "${dataBusca.day.toString().padLeft(2, '0')}/${dataBusca.month.toString().padLeft(2, '0')}/${dataBusca.year}";

      final promptFinal = """
Você é o Assistente do aplicativo SMP IPTV. A data consultada é $dataFormatada.
O usuário perguntou: "$userText".

Aqui estão os dados REAIS e ATUALIZADOS dos jogos para essa data (obtidos da ESPN agora):
$jogosDoDia

REGRAS OBRIGATÓRIAS:
1. Responda APENAS com base na lista de jogos fornecida acima.
2. NÃO use seu conhecimento interno.
3. Se o jogo não estiver na lista, diga: "Não encontrei esse jogo na programação de $dataFormatada. Verifique a aba Futebol do app."
4. Se o jogo estiver na lista, diga o canal e o horário.
5. Seja curto e direto.
""";

      final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key=$apiKey');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': promptFinal}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final aiText = data['candidates'][0]['content']['parts'][0]['text'];

        if (!mounted) return;
        setState(() {
          _messages.add({'role': 'model', 'text': aiText});
          _isLoading = false;
        });
      } else {
        throw Exception('Erro ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages
            .add({'role': 'model', 'text': 'Desculpe, ocorreu um erro: $e'});
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color bg = const Color(0xFF3F1D00);
    final Color panel = const Color(0xFF552700);
    final Color orange = Colors.deepOrange;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: panel,
        iconTheme: IconThemeData(color: orange),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.deepOrange),
            SizedBox(width: 8),
            Text('Assistente SMP', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final msg = _messages[i];
                final isAi = msg['role'] == 'model';
                return Align(
                  alignment:
                      isAi ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isAi ? panel : orange,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(12),
                        topRight: const Radius.circular(12),
                        bottomLeft:
                            isAi ? Radius.zero : const Radius.circular(12),
                        bottomRight:
                            isAi ? const Radius.circular(12) : Radius.zero,
                      ),
                    ),
                    child: Text(
                      msg['text']!,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: orange, strokeWidth: 2)),
                  const SizedBox(width: 10),
                  Text('Assistente buscando jogos...',
                      style: TextStyle(color: Colors.grey[400])),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(8),
            color: panel,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white),
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Ex: Onde passa o jogo do Flamengo?',
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF662E00),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: orange,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: _isLoading ? null : _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

