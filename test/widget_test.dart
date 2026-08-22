// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
    expect(
      find.text('Preencha todos os campos para criar sua conta'),
      findsOneWidget,
    );
    expect(find.text('Cadastrar'), findsOneWidget);
    expect(find.text('Já possui uma conta? Entrar'), findsOneWidget);
  });
}
