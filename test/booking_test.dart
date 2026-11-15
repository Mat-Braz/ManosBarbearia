import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manosbarbearia/model/servico_model.dart';
import 'package:manosbarbearia/screens/agendamentos.dart';
import 'package:manosbarbearia/services/agendamento_service.dart';

class FakeAgenda extends AgendamentoService {
  final calls = <String>[];
  Map<String, dynamic>? booking;
  @override
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    calls.add(name);
    if (name == 'availableSlots') {
      return {
        'slots': [600, 630],
        'total': 65,
        'duration': 50,
      };
    }
    booking = data;
    return {
      'id': 'reserva',
      'payment': {
        'simulated': true,
        'method': data['payment']['method'],
        'status': 'aprovado',
        'amount': 65,
        'reference': 'SIM-reserva',
      },
    };
  }
}

void main() {
  testWidgets(
    'Carrinho combina serviços, escolhe dia/horário e confirma os valores',
    (tester) async {
      final agenda = FakeAgenda();
      final corte = ServicoModel(
        id: 'corte',
        userId: 'admin',
        nome: 'Corte',
        descricao: '',
        preco: 40,
        tempoMinutos: 30,
      );
      final barba = ServicoModel(
        id: 'barba',
        userId: 'admin',
        nome: 'Barba',
        descricao: '',
        preco: 25,
        tempoMinutos: 20,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingScreen(
                      initialService: corte,
                      service: agenda,
                      services: Stream.value([corte, barba]),
                    ),
                  ),
                ),
                child: const Text('Reservar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Reservar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Resumo: 1 serviço(s) • 30 min • R\$ 40,00'),
        findsOneWidget,
      );
      await tester.tap(find.text('Barba'));
      await tester.pumpAndSettle();
      expect(
        find.text('Resumo: 2 serviço(s) • 50 min • R\$ 65,00'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Continuar para pagamento'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Escolher dia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selecionar'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('10:00'));
      await tester.tap(find.text('10:00'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continuar para pagamento'));
      await tester.tap(find.text('Continuar para pagamento'));
      await tester.pumpAndSettle();
      expect(agenda.booking, isNull);
      await tester.ensureVisible(find.text('Simular pagamento de R\$ 65,00'));
      await tester.tap(find.text('Simular pagamento de R\$ 65,00'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Agendamento confirmado'), findsOneWidget);
      expect(agenda.booking?['payment'], {'simulated': true, 'method': 'pix'});
      await tester.ensureVisible(find.text('Concluir'));
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(agenda.booking?['serviceIds'], ['corte', 'barba']);
      expect(agenda.booking?['minute'], 600);
      expect(agenda.booking?['expectedTotal'], 65);
      expect(agenda.booking?['expectedDuration'], 50);
      expect(find.text('Reservar'), findsOneWidget);
    },
  );
}
