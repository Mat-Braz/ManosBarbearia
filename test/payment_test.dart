import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manosbarbearia/screens/pagamento_simulado.dart';
import 'package:manosbarbearia/screens/agendamentos.dart';
import 'package:manosbarbearia/model/servico_model.dart';

Widget paymentApp(Future<Map<String, dynamic>> Function(String) confirm) =>
    MaterialApp(
      home: Builder(
        builder: (context) => Theme(
          data: agendaTheme(context),
          child: PagamentoSimuladoScreen(
            services: [
              ServicoModel(
                id: 'corte',
                userId: 'admin',
                nome: 'Corte',
                descricao: '',
                preco: 40,
                tempoMinutos: 30,
              ),
            ],
            appointmentLabel: '12/11/2026 às 10:00',
            total: 40,
            duration: 30,
            onConfirm: confirm,
          ),
        ),
      ),
    );

void main() {
  testWidgets(
    'Cartão recusado não cria reserva; trocar para Pix permite confirmar',
    (tester) async {
      final methods = <String>[];
      await tester.pumpWidget(
        paymentApp((method) async {
          methods.add(method);
          return {
            'id': 'nova',
            'payment': {
              'method': method,
              'amount': 40,
              'reference': 'SIM-nova',
            },
          };
        }),
      );
      await tester.tap(find.text('Cartão'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DropdownButtonFormField<bool>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('•••• 4242 — Aprovação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('•••• 0002 — Recusa').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simular pagamento de R\$ 40,00'));
      await tester.tap(find.text('Simular pagamento de R\$ 40,00'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(methods, isEmpty);
      expect(
        find.textContaining('Pagamento simulado recusado'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Pix'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pix'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simular pagamento de R\$ 40,00'));
      await tester.tap(find.text('Simular pagamento de R\$ 40,00'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(methods, ['pix']);
      expect(find.text('Agendamento confirmado'), findsOneWidget);
      expect(find.text('Comprovante: SIM-nova'), findsOneWidget);
    },
  );
  testWidgets(
    'Conflito na reserva não mostra comprovante aprovado e permite tentar novamente',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        paymentApp((_) async {
          calls++;
          throw Exception('Horário indisponível. Escolha outro horário.');
        }),
      );
      await tester.ensureVisible(find.text('Simular pagamento de R\$ 40,00'));
      await tester.tap(find.text('Simular pagamento de R\$ 40,00'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(
        find.text('Horário indisponível. Escolha outro horário.'),
        findsOneWidget,
      );
      expect(find.text('Agendamento confirmado'), findsNothing);
    },
  );
}
