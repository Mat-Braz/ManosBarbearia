# Manos Barbearia

Aplicativo Flutter para uma barbearia, com splash screen, login e cadastro de usuário.

## Funcionalidades atuais

- Splash screen com fundo preto e logo centralizada (tempo de exibição: 3 segundos).
- Tela de login com e-mail, senha com alternância de visibilidade (mostrar/ocultar), botão de entrar e links para cadastro e recuperação de senha.
- Tela de cadastro com nome completo, e-mail, telefone, senha e confirmação de senha com alternância de visibilidade.
- Validação de campos obrigatórios com mensagens em português.
- Validação de formato de e-mail.
- Validação de telefone (10 ou 11 dígitos, com nono dígito obrigatório para celulares).
- Validação de igualdade entre senha e confirmação de senha.
- Identidade visual padronizada em preto e dourado (`#D4AF37`), com proporções e espaçamentos uniformes entre as telas de login e cadastro.

## Estrutura principal

```text
lib/
  main.dart
  screens/
    splashscreen.dart
    login.dart
    signup.dart
test/
  widget_test.dart
assets/
  ManosBarbearia.png
```

## Fluxo do aplicativo

1. O app inicia em `lib/main.dart`.
2. A primeira tela exibida é `SplashScreen`.
3. A splash fica visível por 3 segundos.
4. Após esse tempo, o usuário é direcionado para `LoginScreen`.
5. O link `Não possui uma conta?` abre `SignUpScreen`.
6. O link `Já possui uma conta? Entrar` na tela de cadastro retorna para a tela de login via `Navigator.pop()`.

## Requisitos

- Flutter instalado.
- Dart compatível com o SDK definido em `pubspec.yaml`.
- Navegador Chrome, Android Emulator ou outro dispositivo suportado pelo Flutter.

## Comandos úteis

Instalar dependências:

```bash
flutter pub get
```

Rodar no Chrome:

```bash
flutter run -d chrome
```

Rodar testes automatizados:

```bash
flutter test
```

Rodar análise estática:

```bash
flutter analyze
```

Formatar arquivos Dart:

```bash
dart format lib test
```

## Assets

A logo usada nas telas está em:

```text
assets/ManosBarbearia.png
```

Ela já está registrada no `pubspec.yaml` em `flutter.assets`.

## Observações

No momento, login, cadastro e recuperação de senha validam os campos na interface, mas ainda não possuem integração com backend, banco de dados ou autenticação real.
