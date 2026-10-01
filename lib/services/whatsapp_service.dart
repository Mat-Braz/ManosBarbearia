import 'dart:convert';
import 'package:http/http.dart' as http;

class WhatsappService {
  static const String baseUrl = 'http://localhost:8085';
  static const String instanceName = 'ManosBarbearia';
  static const String apiKey =
      '57d5b9e6892bc53c5a48657d33a8bc421eed689b4c7e70bfd18c28fea43c35b4';

  static Future<bool> enviarMensagemPersonalizada({
    required String telefone,
    required String nomeCliente,
    required String servico,
    required double preco,
  }) async {
    try {
      // 1. Limpa o número: remove parênteses, traços, espaços ou símbolos
      String numeroLimpo = telefone.replaceAll(RegExp(r'[^0-9]'), '');

      // 2. Garante que o DDI do Brasil (55) está presente no início
      if (!numeroLimpo.startsWith('55')) {
        numeroLimpo = '55$numeroLimpo';
      }

      final url = Uri.parse('$baseUrl/message/sendText/$instanceName');

      // Mensagem personalizada com variáveis dinâmicas
      final mensagem = '''
      💈 *MANOS BARBEARIA* 💈
      ----------------------------------
      ✨ *Novo Serviço Disponível!* ✨
      
      Olá, *${nomeCliente}*! 
      Temos uma novidade incrível para ti no nosso catálogo:
      
      📌 *Serviço:* $servico
      💰 *Valor:* R\$ ${preco.toStringAsFixed(2)}
      
      Não perca tempo e garanta já o seu horário! 
      👉 _Responda a esta mensagem para agendar._
      ----------------------------------
      ''';

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json", "apikey": apiKey},
        body: jsonEncode({
          "number": numeroLimpo, // Usa o número limpo e formatado corretamente
          "text": mensagem,
          "options": {"delay": 1200, "presence": "composing"},
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print("Erro ao enviar mensagem: ${response.body}");
        return false;
      }
    } catch (e) {
      print("Exceção ao conectar com a Evolution API: $e");
      return false;
    }
  }
}