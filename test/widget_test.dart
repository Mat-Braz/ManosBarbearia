// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manosbarbearia/screens/dashboard_user.dart';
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

  testWidgets('HomeScreen renders black/gold UI and services in English', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MainScreen()));

    expect(find.text('Olá,'), findsOneWidget);
    expect(find.text('Usuário'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);

    expect(find.text('Hair Washing'), findsOneWidget);
    expect(find.text('Classic Shaving'), findsOneWidget);
    expect(find.text('Hair Care'), findsOneWidget);
    expect(find.text('Beard Trimming'), findsOneWidget);

    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.waves), findsOneWidget);
    expect(find.byIcon(Icons.cut_outlined), findsOneWidget);
    expect(find.byIcon(Icons.sanitizer_outlined), findsOneWidget);
    expect(find.byIcon(Icons.face_retouching_natural), findsOneWidget);
  });
}
