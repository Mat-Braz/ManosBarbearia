# AGENTS.md

Orientações para agentes e desenvolvedores que forem trabalhar neste projeto.

## Projeto

- Nome: `manosbarbearia`.
- Tipo: aplicativo Flutter.
- Linguagem principal: Dart.
- Tema visual: preto e dourado/âmbar oficial (`Color(0xFFE19827)`).
- Logo principal: `assets/ManosBarbearia.png`.

## Estrutura relevante

- `lib/main.dart`: ponto de entrada do app, inicialização do Firebase (`Firebase.initializeApp`) e configuração do `MaterialApp`.
- `lib/model/user_model.dart`: modelo de dados do usuário com métodos de serialização `toMap()` e `fromMap()`.
- `lib/services/user_service.dart`: camada de serviço para autenticação no Firebase Auth e persistência de dados no Cloud Firestore (`users`).
- `lib/screens/splashscreen.dart`: splash screen inicial com timer de 3 segundos.
- `lib/screens/login.dart`: tela de login com Firebase Auth e redirecionamento para `HomeScreen`.
- `lib/screens/signup.dart`: tela de cadastro de usuário integrada ao Firebase Auth e Cloud Firestore, com validação de senha forte e requisitos visuais exibidos no foco do campo.
- `lib/screens/dashboard_user.dart`: dashboard principal do usuário (`HomeScreen`) com lista de serviços em inglês e cards com efeito blur (*glassmorphism*).
- `lib/screens/profile.dart`: tela de perfil do usuário.
- `lib/screens/updateprofile.dart`: tela de atualização de dados do perfil.
- `test/widget_test.dart`: testes de interface, navegação e comportamento dos widgets.
- `pubspec.yaml`: dependências, SDK e assets.

## Fluxo atual

- `main.dart` inicializa o Firebase e inicia o app com `SplashScreen`.
- `SplashScreen` navega para `LoginScreen` após 3 segundos.
- `LoginScreen` navega para `SignUpScreen` pelo link `Não possui uma conta?`.
- `SignUpScreen` retorna ao login usando `Navigator.pop()`.
- Após login bem-sucedido na `LoginScreen`, o app navega para a `HomeScreen` (`dashboard_user.dart`).

## Padrões de interface

- Manter fundo preto (`Colors.black`) nas telas de autenticação e dashboard.
- Usar a cor oficial `Color(0xFFE19827)` para destaques, botões, bordas ativas, textos de destaque e ícones.
- Renderização da Logo:
  - Nas telas de login e cadastro: usar `ClipRect` com `Align(alignment: Alignment.topCenter, heightFactor: 0.68)` e `width: 220` para eliminar o espaço vazio inferior do asset `assets/ManosBarbearia.png` e garantir consistência entre as telas.
  - No topo do Dashboard: usar `ClipRect` com `Align(alignment: Alignment.topCenter, heightFactor: 0.68)` e `width: 110`.
- Cards de serviços na dashboard: fundo escuro semi-transparente (`Color(0xFF0F0F0F).withValues(alpha: 0.75)`), `BackdropFilter` com blur suave (`ImageFilter.blur(sigmaX: 8, sigmaY: 8)`), bordas e ícones em `Color(0xFFE19827)`.
- Espaçamento padrão: `60px` entre a logo e os títulos principais (*Bem-vindo* / *Criar conta*), `20px` entre campos de formulário e `28px` antes dos botões de ação principal.
- Campos de senha: devem conter alternância de visibilidade (mostrar/ocultar senha) usando `IconButton` com `Icons.visibility_outlined` e `Icons.visibility_off_outlined`.
- Campo de senha do cadastro: ao receber foco, deve exibir os requisitos de senha em português e atualizar o estado de cada requisito enquanto o usuário digita.
- Bloco de requisitos de senha: manter fundo escuro, borda dourada translúcida e indicadores visuais claros para requisitos pendentes/concluídos.
- Evitar desenhos ou imagens decorativas de fundo nas telas de login/cadastro.
- Manter layout responsivo com `SingleChildScrollView(padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16))` e largura máxima de `420` (`ConstrainedBox`).

## Validações e Tratamento de Erros

- Campos obrigatórios devem retornar mensagens claras em português.
- E-mail deve validar formato básico de e-mail.
- Telefone deve aceitar 10 ou 11 dígitos após remover máscara/caracteres não numéricos.
- Celular com 11 dígitos deve ter o terceiro dígito igual a `9`.
- Senha de cadastro deve negar espaços e exigir: mínimo de 8 caracteres, pelo menos uma letra maiúscula, uma letra minúscula, um número e um caractere especial.
- Confirmação de senha deve conferir igualdade com o campo senha.
- Erros de autenticação e banco do Firebase (`FirebaseAuthException`, `FirebaseException`) devem ser capturados e exibidos via `SnackBar` com mensagens em português.

## Comandos de verificação

Antes de finalizar alterações em Dart, rode:

```bash
dart format lib test
flutter test
flutter analyze
```

No Windows, `flutter test` com plugins pode exigir Developer Mode/suporte a symlinks. Se aparecer `Building with plugins requires symlink support`, habilite o Developer Mode nas configurações do sistema e rode os checks novamente.

Para executar no Chrome:

```bash
flutter run -d chrome
```

## Cuidados

- Não remover o asset da logo sem atualizar `pubspec.yaml` e as telas que dependem dele.
- Não reativar `debugShowCheckedModeBanner`; ele deve permanecer `false` no `MaterialApp`.
- Não substituir validações existentes por mensagens genéricas em inglês.
- Acesso a `FirebaseAuth.instance` e `FirebaseFirestore.instance` dentro de serviços deve permitir injeção de dependência para facilitar testes de widget.
