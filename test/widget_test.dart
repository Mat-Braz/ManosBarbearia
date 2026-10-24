// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manosbarbearia/screens/home_user.dart';
import 'package:manosbarbearia/model/servico_model.dart';
import 'package:manosbarbearia/screens/login.dart';
import 'package:manosbarbearia/screens/signup.dart';

void main() {
  testWidgets('LoginScreen renders elements and toggles password visibility', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Bem-vindo'), findsOneWidget);
    expect(
      find.text('Acesse sua conta para agendar seu horário'),
      findsOneWidget,
    );
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Não possui uma conta?'), findsOneWidget);

    // Verifica presença do ícone de visibilidade de senha
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  testWidgets('SignUpScreen renders elements and inputs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));

    expect(find.text('Criar conta'), findsOneWidget);
    expect(find.text('Nome completo'), findsOneWidget);
    expect(find.text('Cadastrar'), findsOneWidget);
    expect(find.text('Já possui uma conta? Entrar'), findsOneWidget);
  });

  testWidgets(
    'LoginScreen redirects to SignUpScreen when clicking "Não possui uma conta?" and back',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      expect(find.text('Bem-vindo'), findsOneWidget);
      expect(find.text('Criar conta'), findsNothing);

      // Garante que o botão está visível no scroll e clica em "Não possui uma conta?"
      final signUpLinkFinder = find.text('Não possui uma conta?');
      await tester.ensureVisible(signUpLinkFinder);
      await tester.pumpAndSettle();
      await tester.tap(signUpLinkFinder);
      await tester.pumpAndSettle();

      // Confirma que redirecionou para SignUpScreen
      expect(find.text('Criar conta'), findsOneWidget);

      // Garante que o botão de voltar está visível no scroll e clica em "Já possui uma conta? Entrar"
      final loginLinkFinder = find.text('Já possui uma conta? Entrar');
      await tester.ensureVisible(loginLinkFinder);
      await tester.pumpAndSettle();
      await tester.tap(loginLinkFinder);
      await tester.pumpAndSettle();

      // Confirma que voltou para LoginScreen
      expect(find.text('Bem-vindo'), findsOneWidget);
    },
  );

  for (final admin in [false, true]) {
    testWidgets('Catálogo ${admin ? 'admin' : 'cliente'} respeita permissões', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeView(
              isAdmin: admin,
              userName: Future.value('João'),
              services: Stream.value([
                ServicoModel(
                  id: 'corte',
                  userId: 'admin',
                  nome: 'Corte',
                  descricao: 'Clássico',
                  preco: 40,
                  tempoMinutos: 30,
                ),
              ]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('OLÁ, JOÃO'), findsOneWidget);
      expect(find.text('Corte'), findsOneWidget);
      expect(
        find.text('CADASTRAR SERVIÇO'),
        admin ? findsOneWidget : findsNothing,
      );
      expect(
        find.byIcon(Icons.delete_outline),
        admin ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Editar Serviço'),
        admin ? findsOneWidget : findsNothing,
      );
      expect(find.text('Agendar'), admin ? findsNothing : findsOneWidget);
    });
  }
}
