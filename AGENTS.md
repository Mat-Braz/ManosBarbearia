# AGENTS.md

Orientacoes para agentes e desenvolvedores que forem trabalhar neste projeto.

## Projeto

- Nome: `manosbarbearia`.
- Tipo: aplicativo Flutter.
- Linguagem principal: Dart.
- Tema visual atual: preto e dourado.
- Logo principal: `assets/ManosBarbearia.png`.

## Estrutura relevante

- `lib/main.dart`: ponto de entrada do app e configuracao do `MaterialApp`.
- `lib/screens/splashscreen.dart`: splash screen inicial com timer de 4 segundos.
- `lib/screens/login.dart`: tela de login.
- `lib/screens/signin.dart`: tela de cadastro de usuario.
- `pubspec.yaml`: dependencias, SDK e assets.

## Fluxo atual

- `main.dart` inicia o app com `SplashScreen`.
- `SplashScreen` navega para `LoginScreen` apos 4 segundos.
- `LoginScreen` navega para `SignInScreen` pelo link `Nao possui uma conta?`.
- `SignInScreen` retorna ao login usando `Navigator.pop()`.

## Padroes de interface

- Manter fundo preto nas telas de autenticacao.
- Usar dourado `Color(0xFFD4AF37)` para destaques, botoes e icones.
- Usar a logo do asset `assets/ManosBarbearia.png`.
- Evitar desenhos ou imagens decorativas de fundo nas telas de login/cadastro.
- Manter layout responsivo com `SingleChildScrollView` e largura maxima semelhante as telas atuais.

## Validacoes atuais

- Campos obrigatorios devem retornar mensagens claras em portugues.
- E-mail deve validar formato basico de e-mail.
- Telefone deve aceitar 10 ou 11 digitos apos remover mascara/caracteres nao numericos.
- Celular com 11 digitos deve ter o terceiro digito igual a `9`.
- Confirmacao de senha deve conferir igualdade com o campo senha.

## Comandos de verificacao

Antes de finalizar alteracoes em Dart, rode:

```bash
dart format lib
flutter analyze
```

Para executar no Chrome:

```bash
flutter run -d chrome
```

## Cuidados

- Nao remover o asset da logo sem atualizar `pubspec.yaml` e as telas que dependem dele.
- Nao reativar `debugShowCheckedModeBanner`; ele deve permanecer `false` no `MaterialApp`.
- Nao substituir validacoes existentes por mensagens genericas em ingles.
- Se adicionar autenticacao real, manter as validacoes de interface e conectar a camada de servico separadamente.
