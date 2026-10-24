import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manosbarbearia/model/user_model.dart';
import 'package:manosbarbearia/screens/perfil.dart';
import 'package:manosbarbearia/services/user_service.dart';

class FakeProfileService extends UserService {
  bool signedOut = false;
  bool failSignOut = false;
  @override
  Stream<UserModel?> streamUserProfile() => Stream.value(
    UserModel(
      id: 'uid',
      name: 'Manos Barbearia',
      phone: '17996392288',
      email: 'admin@example.com',
    ),
  );
  @override
  Future<void> signOut() async {
    if (failSignOut) throw Exception('falha');
    signedOut = true;
  }
}

void main() {
  for (final admin in [true, false]) {
    testWidgets(
      'Perfil identifica admin=$admin e logout remove a navegação anterior',
      (tester) async {
        final service = FakeProfileService();
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProfileScreen(isAdmin: admin, userService: service),
                    ),
                  ),
                  child: const Text('Abrir perfil'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir perfil'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            admin ? 'Administrador Manos Barbearia' : 'Cliente Manos Barbearia',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            admin ? 'Cliente Manos Barbearia' : 'Administrador Manos Barbearia',
          ),
          findsNothing,
        );
        await tester.ensureVisible(find.text('Sair da conta'));
        await tester.tap(find.text('Sair da conta'));
        await tester.pumpAndSettle();
        expect(service.signedOut, isTrue);
        expect(find.text('Bem-vindo'), findsOneWidget);
        expect(find.text('Abrir perfil'), findsNothing);
      },
    );
  }
  testWidgets('Falha de logout preserva o perfil e permite tentar novamente', (
    tester,
  ) async {
    final service = FakeProfileService()..failSignOut = true;
    await tester.pumpWidget(
      MaterialApp(home: ProfileScreen(userService: service)),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sair da conta'));
    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível sair da conta. Tente novamente.'),
      findsOneWidget,
    );
    expect(find.text('Cliente Manos Barbearia'), findsOneWidget);
    expect(service.signedOut, isFalse);
  });
}
