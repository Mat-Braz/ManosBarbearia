# Manos Barbearia

Aplicativo Flutter para barbearia, com splash screen, login, cadastro de usuário com Firebase (Authentication e Firestore) e painel do usuário (Dashboard).

## Funcionalidades atuais

- **Splash Screen**: Fundo preto e logo centralizada com transição automática após 3 segundos.
- **Autenticação com Firebase**:
  - **Login**: Autenticação com e-mail e senha via Firebase Auth, feedback de erros contextualizado e redirecionamento para o Dashboard (`HomeScreen`).
  - **Cadastro**: Criação de conta no Firebase Auth e persistência dos dados do usuário (`name`, `phone`, `email`, `createdAt`) no Cloud Firestore (`users`).
- **Dashboard do Usuário (`HomeScreen`)**:
  - Visual *dark & gold* com fundo preto e detalhes na cor dourada/âmbar (`#E19827`).
  - Top bar com a logo oficial e menu de opções.
  - Saudação personalizada ao usuário.
  - Grid de serviços em inglês (*Hair Washing*, *Classic Shaving*, *Hair Care*, *Beard Trimming*) com cards em estilo *glassmorphism* (fundo escuro semi-transparente e efeito de desfoque/blur).
- **Validações de Formulário**:
  - Campos obrigatórios com mensagens claras em português.
  - Validação de formato de e-mail.
  - Validação de telefone (10 ou 11 dígitos com 9º dígito obrigatório para celulares).
  - Validação de igualdade entre senha e confirmação de senha.
  - Alternância de visibilidade de senha (mostrar/ocultar).
- **Identidade Visual**:
  - Paleta em preto (`Colors.black`) e dourado/âmbar oficial da marca (`#E19827`).
  - Proporções e espaçamentos uniformes e responsivos.

## Estrutura do projeto

```text
lib/
  main.dart
  model/
    user_model.dart
  screens/
    splashscreen.dart
    login.dart
    signup.dart
    dashboard_user.dart
  services/
    user_service.dart
test/
  widget_test.dart
assets/
  ManosBarbearia.png
```

## Fluxo do aplicativo

1. `main.dart` inicializa os bindings do Flutter e o Firebase, iniciando a aplicação pela `SplashScreen`.
2. A `SplashScreen` é exibida por 3 segundos e redireciona para a `LoginScreen`.
3. Na `LoginScreen`:
   - O link **Não possui uma conta?** abre a `SignUpScreen`.
   - O link **Esqueci minha senha** exibe aviso de recuperação.
   - O botão **Entrar** autentica no Firebase e direciona para a `HomeScreen` (`dashboard_user.dart`).
4. Na `SignUpScreen`:
   - O botão **Cadastrar** valida os campos, cria o usuário no Firebase Auth e salva no Firestore.
   - O link **Já possui uma conta? Entrar** retorna para o login via `Navigator.pop()`.

## Requisitos

- Flutter SDK (compatível com `sdk: ^3.12.2`).
- Dart SDK.
- Navegador Chrome, Emulador Android/iOS ou dispositivo físico conectado.
- Projeto configurado no Firebase (Authentication com provedor E-mail/Senha e Cloud Firestore).

## Comandos úteis

Instalar dependências:

```bash
flutter pub get
```

Executar no Chrome:

```bash
flutter run -d chrome
```

Executar testes automatizados:

```bash
flutter test
```

Executar análise estática:

```bash
flutter analyze
```

Formatar código Dart:

```bash
dart format lib test
```

## Assets

A logo oficial da barbearia está localizada em:

```text
assets/ManosBarbearia.png
```

Registrada no `pubspec.yaml` sob a chave `flutter.assets`.
