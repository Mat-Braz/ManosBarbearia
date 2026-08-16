# Manos Barbearia

Aplicativo Flutter para uma barbearia, com splash screen, login e cadastro de usuario.

## Funcionalidades atuais

- Splash screen com fundo preto e logo centralizada.
- Tempo de exibicao da splash: 4 segundos.
- Tela de login com e-mail, senha, botao entrar e links de cadastro/recuperacao de senha.
- Tela de cadastro com nome completo, e-mail, telefone, senha e confirmacao de senha.
- Validacao obrigatoria dos campos.
- Validacao de formato de e-mail.
- Validacao de telefone com 10 ou 11 digitos.
- Identidade visual em preto e dourado, usando a logo do projeto.

## Estrutura principal

```text
lib/
  main.dart
  screens/
    splashscreen.dart
    login.dart
    signin.dart
assets/
  ManosBarbearia.png
```

## Fluxo do aplicativo

1. O app inicia em `lib/main.dart`.
2. A primeira tela exibida e `SplashScreen`.
3. A splash fica visivel por 4 segundos.
4. Apos esse tempo, o usuario e direcionado para `LoginScreen`.
5. O link `Nao possui uma conta?` abre `SignInScreen`.

## Requisitos

- Flutter instalado.
- Dart compativel com o SDK definido em `pubspec.yaml`.
- Navegador Chrome, Android Emulator ou outro dispositivo suportado pelo Flutter.

## Comandos uteis

Instalar dependencias:

```bash
flutter pub get
```

Rodar no Chrome:

```bash
flutter run -d chrome
```

Rodar analise estatica:

```bash
flutter analyze
```

Formatar arquivos Dart:

```bash
dart format lib
```

## Assets

A logo usada nas telas esta em:

```text
assets/ManosBarbearia.png
```

Ela ja esta registrada no `pubspec.yaml` em `flutter.assets`.

## Observacoes

No momento, login, cadastro e recuperacao de senha validam os campos na interface, mas ainda nao possuem integracao com backend, banco de dados ou autenticacao real.
