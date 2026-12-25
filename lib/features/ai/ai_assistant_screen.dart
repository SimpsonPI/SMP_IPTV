import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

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

  Future<String> _buscarJogosNaEspn({DateTime? data}) async {
    try {
      final dataAlvo = data ?? DateTime.now();
      final dataFormatada =
          '${dataAlvo.year}${dataAlvo.month.toString().padLeft(2, '0')}${dataAlvo.day.toString().padLeft(2, '0')}';
      final url = Uri.parse(
          'https://site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=$dataFormatada');
      final res = await http.get(url);
      if (res.statusCode != 200) return 'Não foi possível buscar os jogos.';

      final dataJson = json.decode(res.body);
      final events = dataJson['events'] as List? ?? [];
      if (events.isEmpty)
        return 'Não há jogos de futebol para ${dataAlvo.day}/${dataAlvo.month}.';

      final buffer = StringBuffer();
      for (var e in events) {
        final status = e['status']['type']['state'] ?? 'pre';
        if (status == 'post') continue;
        final name = e['name'] ?? '';
        final comp = e['competitions'][0];
        final broadcasts = comp['broadcasts'] as List? ?? [];
        final canais = <String>[];
        for (var b in broadcasts) {
          final names = b['names'] as List? ?? [];
          for (var n in names) {
            canais.add(n.toString());
          }
        }
        final dateLocal =
            DateTime.tryParse(comp['date']?.toString() ?? '')?.toLocal();
        final hora = dateLocal != null
            ? '${dateLocal.hour.toString().padLeft(2, '0')}:${dateLocal.minute.toString().padLeft(2, '0')}'
            : '';
        final statusTxt = status == 'in' ? 'AO VIVO' : 'Hoje $hora';
        final score = status == 'in' && comp['competitors'] != null
            ? ' (${comp['competitors'][0]['score']} x ${comp['competitors'][1]['score']})'
            : '';
        buffer.writeln(
            '- $name$score [$statusTxt] — Canal: ${canais.isNotEmpty ? canais.join(', ') : 'não informado'}');
      }
      return buffer.toString().trim();
    } catch (_) {
      return 'Erro ao buscar jogos.';
    }
  }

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
      DateTime dataBusca = DateTime.now();
      final lower = userText.toLowerCase();
      if (lower.contains('amanhã') || lower.contains('amanha')) {
        dataBusca = DateTime.now().add(const Duration(days: 1));
      } else if (lower.contains('ontem')) {
        dataBusca = DateTime.now().subtract(const Duration(days: 1));
      }

      final jogosDoDia = await _buscarJogosNaEspn(data: dataBusca);
      final dataFormatada =
          '${dataBusca.day.toString().padLeft(2, '0')}/${dataBusca.month.toString().padLeft(2, '0')}/${dataBusca.year}';

      final promptFinal = '''
Você é o Assistente do SMP IPTV. Data consultada: $dataFormatada.
Pergunta do usuário: "$userText".
Jogos encontrados na ESPN para essa data:
$jogosDoDia

Responda em português do Brasil, direto e organizado.
Regras obrigatórias:
1. Use apenas os jogos listados acima.
2. NÃO use markdown (** ou ##).
3. Liste cada jogo em uma linha no formato:
   Time A x Time B — Canal: Nome do canal
   Se estiver AO VIVO, acrescente "(AO VIVO)" após os times.
4. Se o jogo perguntado não estiver na lista, diga em uma frase.
5. Seja curto.
''';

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

  Widget _buildAiContent(String text) {
    final clean = text.replaceAll('**', '').replaceAll('__', '');
    final lines = clean.split('\n');
    final children = <Widget>[];

    for (final raw in lines) {
      var line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('- ') || line.startsWith('• ')) {
        line = line.substring(2).trim();
      }

      final hasMatch = line.toLowerCase().contains(' x ') ||
          line.toLowerCase().contains(' vs ');
      if (hasMatch) {
        String matchPart = line;
        String channelPart = '';
        final sepIndex = line.indexOf(' — ');
        if (sepIndex >= 0) {
          matchPart = line.substring(0, sepIndex).trim();
          channelPart = line.substring(sepIndex + 3).trim();
        } else {
          final canalIndex = line.toLowerCase().indexOf('canal:');
          if (canalIndex >= 0) {
            matchPart = line.substring(0, canalIndex).trim();
            channelPart = line.substring(canalIndex).trim();
          }
        }
        channelPart = channelPart
            .replaceAll('Canal:', '')
            .replaceAll('Transmissão:', '')
            .trim();

        final isMissing = channelPart.isEmpty ||
            channelPart.toLowerCase().contains('não informado') ||
            channelPart.toLowerCase().contains('nao informado');

        children.add(Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF211A15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFF8A00).withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(matchPart,
                  style: const TextStyle(
                      color: Color(0xFFF5F1EA),
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.tv,
                      size: 14,
                      color: isMissing
                          ? const Color(0xFF7C6E61)
                          : const Color(0xFFFF8A00)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      isMissing ? 'Canal não informado' : channelPart,
                      style: TextStyle(
                          color: isMissing
                              ? const Color(0xFF7C6E61)
                              : const Color(0xFFFF8A00),
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ));
      } else {
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(line,
              style: const TextStyle(color: Color(0xFFF5F1EA), fontSize: 14)),
        ));
      }
    }

    if (children.isEmpty) {
      return Text(text,
          style: const TextStyle(color: Color(0xFFF5F1EA), fontSize: 15));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final bg = const Color(0xFF070503);
    final panel = const Color(0xFF16110D);
    final orange = const Color(0xFFFF6D1A);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: panel,
        iconTheme: IconThemeData(color: orange),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFFFF8A00)),
            SizedBox(width: 8),
            Text('Assistente SMP', style: TextStyle(color: Color(0xFFF5F1EA))),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final msg = _messages[i];
                final isAi = msg['role'] == 'model';
                return Align(
                  alignment:
                      isAi ? Alignment.centerLeft : Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.85),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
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
                      child: isAi
                          ? _buildAiContent(msg['text']!)
                          : Text(msg['text']!,
                              style: const TextStyle(
                                  color: Color(0xFFF5F1EA), fontSize: 15)),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: orange, strokeWidth: 2)),
                  const SizedBox(width: 8),
                  const Text('Buscando jogos...',
                      style: TextStyle(color: Color(0xFFB9A995))),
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
                    style: const TextStyle(color: Color(0xFFF5F1EA)),
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Ex: Onde passa o jogo do Flamengo?',
                      hintStyle: const TextStyle(color: Color(0xFF7C6E61)),
                      filled: true,
                      fillColor: const Color(0xFF211A15),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: orange,
                  child: IconButton(
                    icon: const Icon(Icons.send,
                        color: Color(0xFFF5F1EA), size: 20),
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
