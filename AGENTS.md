# AGENTS.md

Orientações para agentes e desenvolvedores que forem trabalhar neste projeto.

## Projeto

- Nome: `manosbarbearia`.
- Tipo: aplicativo Flutter.
- Linguagem principal: Dart.
- Tema visual atual: preto e dourado.
- Logo principal: `assets/ManosBarbearia.png`.

## Estrutura relevante

- `lib/main.dart`: ponto de entrada do app e configuração do `MaterialApp`.
- `lib/screens/splashscreen.dart`: splash screen inicial com timer de 3 segundos.
- `lib/screens/login.dart`: tela de login.
- `lib/screens/signup.dart`: tela de cadastro de usuário.
- `test/widget_test.dart`: testes de interface e comportamento dos widgets.
- `pubspec.yaml`: dependências, SDK e assets.

## Fluxo atual

- `main.dart` inicia o app com `SplashScreen`.
- `SplashScreen` navega para `LoginScreen` após 3 segundos.
- `LoginScreen` navega para `SignUpScreen` pelo link `Não possui uma conta?`.
- `SignUpScreen` retorna ao login usando `Navigator.pop()`.

## Padrões de interface

- Manter fundo preto (`Colors.black`) nas telas de autenticação.
- Usar dourado `Color(0xFFD4AF37)` para destaques, botões, bordas ativas e ícones.
- Renderização da Logo: usar `ClipRect` com `Align(alignment: Alignment.topCenter, heightFactor: 0.68)` e `width: 220` para eliminar o espaço vazio inferior do asset `assets/ManosBarbearia.png` e garantir consistência entre as telas.
- Espaçamento padrão: `60px` entre a logo e os títulos principais (*Bem-vindo* / *Criar conta*), `20px` entre campos de formulário e `28px` antes dos botões de ação principal.
- Campos de senha: devem conter alternância de visibilidade (mostrar/ocultar senha) usando `IconButton` com `Icons.visibility_outlined` e `Icons.visibility_off_outlined`.
- Evitar desenhos ou imagens decorativas de fundo nas telas de login/cadastro.
- Manter layout responsivo com `SingleChildScrollView(padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16))` e largura máxima de `420` (`ConstrainedBox`).

## Validações atuais

- Campos obrigatórios devem retornar mensagens claras em português.
- E-mail deve validar formato básico de e-mail.
- Telefone deve aceitar 10 ou 11 dígitos após remover máscara/caracteres não numéricos.
- Celular com 11 dígitos deve ter o terceiro dígito igual a `9`.
- Confirmação de senha deve conferir igualdade com o campo senha.

## Comandos de verificação

Antes de finalizar alterações em Dart, rode:

```bash
dart format lib test
flutter test
flutter analyze
```

Para executar no Chrome:

```bash
flutter run -d chrome
```

## Cuidados

- Não remover o asset da logo sem atualizar `pubspec.yaml` e as telas que dependem dele.
- Não reativar `debugShowCheckedModeBanner`; ele deve permanecer `false` no `MaterialApp`.
- Não substituir validações existentes por mensagens genéricas em inglês.
- Se adicionar autenticação real, manter as validações de interface e conectar a camada de serviço separadamente.
