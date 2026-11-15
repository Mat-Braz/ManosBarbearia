# Manos Barbearia

Aplicativo Flutter para gerenciamento de uma barbearia, com autenticação, catálogo de serviços, perfil e agendamentos.

O cliente seleciona serviços, escolhe dia e horário e confirma a reserva. O administrador acompanha os agendamentos e recebe um aviso no WhatsApp.

**O pagamento é apenas uma simulação, sem cobrança real.** O carrinho reúne os serviços e leva à etapa demonstrativa de Pix ou cartão antes da confirmação do agendamento.

## Tecnologias

- Flutter e Dart.
- Firebase Authentication.
- Cloud Firestore no plano Spark.
- Node.js 22 para o servidor local.
- Evolution API, PostgreSQL e Redis em containers Docker.
- Aplicativo Android nativo.

O projeto não depende de Cloud Functions ou do plano Blaze. O uso do Firebase está sujeito às cotas do plano Spark.

## Funcionalidades

### Cliente

- Cadastro e login.
- Consulta dos serviços disponíveis.
- Seleção de múltiplos serviços para um atendimento.
- Visualização do total e da duração.
- Escolha de data e horário.
- Consulta e cancelamento de agendamentos futuros.
- Edição do perfil.
- Logout.

O cliente não pode cadastrar, editar ou excluir serviços.

### Administrador

- Cadastro, edição e exclusão de serviços.
- Consulta da agenda completa.
- Visualização dos dados do cliente e do atendimento.
- Cancelamento de reservas.
- Conclusão de atendimentos iniciados.
- Recebimento de avisos de novos agendamentos pelo WhatsApp.
- Identificação administrativa no perfil.
- Logout.

## Como funciona

O aplicativo autentica o usuário pelo Firebase Authentication e consulta o catálogo e os agendamentos no Firestore.

Para confirmar, cancelar ou concluir uma reserva, o aplicativo acessa o servidor Node.js local. O servidor valida a solicitação e grava as alterações no Firestore.

Ao confirmar uma nova reserva, um aviso entra na fila de WhatsApp. O servidor envia a mensagem pela Evolution API e tenta novamente os avisos pendentes a cada 30 segundos.

Cadastrar serviços não dispara mensagens de WhatsApp. Uma falha no envio da mensagem não cancela a reserva.


## Pagamento simulado no carrinho

Depois de escolher os serviços, o dia e o horário, toque em **Continuar para pagamento**. A tela mantém o visual preto e dourado e mostra o resumo do atendimento, o valor e duas opções:

- **Pix:** demonstração visual, com imagem ilustrativa de QR Code. Não contém chave ou código Pix válido. Use **Simular pagamento** para continuar.
- **Cartão:** escolha um cartão fictício. O cartão terminado em **4242** simula aprovação; o terminado em **0002** simula recusa. Não há campos para digitar dados financeiros reais.

A aprovação simulada só mostra o comprovante depois de o servidor confirmar que o horário continua disponível e salvar a reserva. Uma recusa não cria agendamento nem aviso no WhatsApp. Falhas de conexão ou conflitos de horário são exibidos para nova tentativa.

O comprovante mostra uma referência com prefixo `SIM-`. O servidor armazena somente `simulated`, `method`, `status`, `amount` e `reference` no campo `payment` do agendamento, com o valor calculado a partir dos serviços. Não existe integração com banco, adquirente ou processador de pagamentos. A indicação de simulação aparece na agenda do cliente/admin e na mensagem de WhatsApp.

Ao cancelar a reserva, a simulação também é marcada como cancelada. Não há estorno financeiro, pois nenhuma cobrança aconteceu. Reservas anteriores, sem o campo `payment`, continuam aparecendo normalmente.

Para aplicar esta atualização, reinicie o servidor Node e recompile/instale o aplicativo Flutter no celular. O aplicativo e o servidor precisam estar na mesma versão: o novo servidor exige o método simulado ao criar uma reserva. Não é necessário mudar o plano do Firebase, publicar regras ou alterar os arquivos privados.

## Requisitos

### Computador

- Flutter compatível com o `pubspec.yaml`.
- Node.js 22 e npm.
- Docker e Docker Compose.
- Android SDK, incluindo Command-line Tools e Platform Tools.
- Licenças do Android SDK aceitas.
- Acesso à Internet.

O Android Studio e o emulador não são obrigatórios. É possível usar as ferramentas de linha de comando e um celular Android físico.

### Celular

- Android compatível com o aplicativo.
- Opções do desenvolvedor habilitadas.
- Depuração USB ativada.
- Cabo USB com suporte a dados.
- Acesso à Internet para comunicação com o Firebase.

## Estrutura principal

```text
ManosBarbearia/
├── android/
│   └── app/
│       └── google-services.json
├── assets/
├── lib/
│   ├── main.dart
│   ├── model/
│   ├── screens/
│   ├── services/
│   └── widgets/
├── servidor-local/
│   ├── .env
│   ├── firebase-admin.json
│   ├── package.json
│   ├── server.js
│   ├── usb-forward.js
│   ├── worker.js
│   ├── whatsapp.js
│   └── diagnostico-whatsapp.js
├── evolution-api/
│   ├── .env
│   └── docker-compose.yml
├── test/
├── firebase.json
├── firestore.rules
└── pubspec.yaml
```

## Configuração inicial

### Dependências

Na raiz do projeto:

```bash
flutter pub get
```

Na pasta `servidor-local`:

```bash
npm ci
```

### Firebase

Utilize o projeto Firebase `manosbarbearia`, com:

- Authentication por e-mail e senha habilitado.
- Cloud Firestore configurado.
- Regras do projeto publicadas.
- Aplicativo Android registrado com o pacote `com.app.manosbarbearia`.

O identificador Android do código deve corresponder exatamente ao pacote cadastrado no Firebase.

O arquivo de configuração Android fica em:

```text
android/app/google-services.json
```

A chave administrativa utilizada pelo servidor fica em:

```text
servidor-local/firebase-admin.json
```

Esses arquivos têm funções diferentes. A chave administrativa não deve ser incluída no aplicativo Android.

### Servidor local

Configure `servidor-local/.env`:

```dotenv
GOOGLE_APPLICATION_CREDENTIALS=./firebase-admin.json
GOOGLE_CLOUD_PROJECT=manosbarbearia
PORT=3030
HOST=127.0.0.1
EVOLUTION_API_URL=http://127.0.0.1:8085
EVOLUTION_INSTANCE=ManosBarbearia
ADMIN_WHATSAPP=5517996392288
```

O servidor lê automaticamente `AUTHENTICATION_API_KEY` do arquivo `evolution-api/.env`.

Se necessário, defina `EVOLUTION_API_KEY` no `.env` do servidor para substituir esse valor.

Sempre reinicie o servidor após alterar o `.env`.

### Evolution API

O arquivo `evolution-api/.env` precisa conter a configuração real da API, do PostgreSQL e do Redis.

Não utilize literalmente os textos de exemplo `SUBSTITUA_POR_...`.

Se os volumes Docker já existirem, preserve as senhas utilizadas na instalação original.

O Compose publica:

```text
Porta 8085 do computador → porta 8080 do container
```

Abra o gerenciador em:

```text
http://localhost:8085/manager/
```

Crie ou confira uma instância com:

- Nome: `ManosBarbearia`.
- Canal: `Baileys`.
- WhatsApp conectado pelo QR Code.

O nome precisa corresponder ao valor de `EVOLUTION_INSTANCE`.

### Administrador

Não existe uma senha administrativa padrão.

No Firebase Authentication, copie o UID da conta existente que será administradora. Dentro de `servidor-local`, execute:

```bash
npm run admin -- UID_DA_CONTA_ADMIN
```

Depois faça logout e login novamente no aplicativo.

A permissão é armazenada no Firebase Auth como custom claim `admin: true`. Ela permanece vinculada à conta ao trocar de computador.

## Primeira execução no celular por USB

### 1. Iniciar o Docker

Na pasta `evolution-api`:

```bash
docker compose up -d
docker compose ps
```

Confira se os containers estão ativos e a instância do WhatsApp está conectada.

### 2. Iniciar o servidor

Na pasta `servidor-local`:

```bash
npm start
```

Mantenha esse terminal aberto.

Para conferir se o servidor está ativo, abra no computador:

```text
http://127.0.0.1:3030/health
```

Resposta esperada:

```json
{"ok":true,"mode":"local-spark"}
```

### 3. Conectar o celular

Ative a depuração USB, conecte o cabo e autorize o computador na tela do celular.

Confira a conexão:

```bash
"$HOME/Android/Sdk/platform-tools/adb" devices -l
```

O aparelho deve aparecer com o estado `device`.

### 4. Conexão USB automática

Com `npm start` ativo, o servidor verifica os celulares autorizados a cada 5 segundos e configura automaticamente o encaminhamento da porta 3030. Ao reconectar o cabo, o encaminhamento é restaurado sem repetir comandos.

O aplicativo usa `http://127.0.0.1:3030`; pelo encaminhamento USB, esse endereço chega ao servidor do computador.

O ADB é procurado em `ANDROID_HOME`, `ANDROID_SDK_ROOT`, no caminho padrão Linux `~/Android/Sdk/platform-tools/adb` e no `PATH`. Se estiver em outro local, configure no `.env` do servidor:

```dotenv
ADB_PATH=/caminho/do/Android/Sdk/platform-tools/adb
```

Para desativar essa automação, use `USB_FORWARD_ENABLED=false`. Após alterar o `.env`, reinicie o servidor.

### 5. Instalar e abrir o aplicativo

Na raiz do projeto:

```bash
flutter run
```

Se houver uma lista de dispositivos, selecione o celular Android.

A primeira compilação pode demorar. Ao terminar, o Flutter instalará e abrirá o aplicativo nativo no aparelho.

## Abrir o aplicativo já instalado

Depois da primeira instalação, não é necessário executar `flutter run` a cada uso.

Basta:

1. Iniciar os containers Docker.
2. Executar `npm start` no servidor local.
3. Conectar o celular por USB e autorizar a depuração.
4. Aguardar alguns segundos para o servidor configurar a conexão automaticamente.
5. Abrir o aplicativo pelo ícone no celular.

Não é necessário repetir `adb reverse` manualmente. O servidor precisa estar na versão que inclui `servidor-local/usb-forward.js`.

Nesta configuração, o USB continua necessário para a comunicação com o servidor.

## Gerar um APK de demonstração

Na raiz:

```bash
flutter build apk --debug --dart-define=AGENDA_API_URL=http://127.0.0.1:3030
```

O arquivo será gerado em:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

Para instalar ou atualizar pelo USB, execute na raiz do projeto:

```bash
"$HOME/Android/Sdk/platform-tools/adb" install -r build/app/outputs/flutter-apk/app-debug.apk
```

Se houver vários aparelhos, informe o identificador listado por `adb devices` usando `adb -s ID_DO_CELULAR install -r ...`.

Após aparecer `Success`, abra o app pelo ícone. Esse método também pode ser usado se `flutter run` apresentar erro ao conectar ao service protocol: a instalação do APK não depende da sessão de depuração do Flutter.

Sempre recompile e reinstale o APK depois de atualizar o código Flutter. Reiniciar apenas o servidor não atualiza o aplicativo instalado. A mensagem **Conclua a simulação de pagamento** ao tentar reservar diretamente pode indicar um APK antigo, anterior à tela de pagamento.

Esse APK é destinado a testes. Não representa uma versão assinada e preparada para publicação na Play Store.

Instalar o APK não elimina a dependência do servidor local. Para usar a configuração padrão, mantenha o computador, o servidor e o encaminhamento USB ativos.

## Utilizar sem cabo, pela rede local

Para o aplicativo Android acessar o servidor pelo Wi-Fi:

1. Conecte celular e computador à mesma rede.
2. Altere `HOST=0.0.0.0` no `.env` do servidor.
3. Reinicie o Node.
4. Permita a porta 3030 no firewall da rede de teste.
5. Compile e instale o aplicativo com o IP do computador:

```bash
flutter run --dart-define=AGENDA_API_URL=http://IP_DO_COMPUTADOR:3030
```

Substitua `IP_DO_COMPUTADOR` pelo endereço real.

O endereço é definido durante a compilação. Alterá-lo exige compilar e instalar novamente o aplicativo.

A permissão de HTTP local está configurada para builds Android de debug. Os exemplos desta documentação são para demonstração e testes locais.

## Testar as funcionalidades

1. Entre como administrador.
2. Confira a identificação administrativa no perfil.
3. Cadastre um serviço com preço e duração válidos.
4. Use o botão de logout.
5. Entre como cliente.
6. Confira que não existem controles para alterar serviços.
7. Selecione serviços, escolha dia e horário e toque em **Continuar para pagamento**.
8. Simule Pix ou cartão aprovado (4242), confira o comprovante e conclua.
9. Confira o agendamento na conta do cliente.
10. Entre como administrador e confira a mesma reserva.
11. Verifique o aviso no WhatsApp.
12. Tente reservar o mesmo intervalo com outro cliente.
13. Cancele uma reserva futura e confira a liberação do horário.
14. Em outra tentativa, use o cartão recusado (0002) e confira que nenhuma reserva é criada.

## Diagnóstico do WhatsApp

Dentro de `servidor-local`:

```bash
npm run diagnostico:whatsapp
```

O diagnóstico não envia mensagens de teste nem imprime chaves.

Para a instância conectada, o resultado esperado é:

```text
Conexão da instância: open
```

| Resultado | Verificação |
|---|---|
| HTTP_401 | Chave da Evolution API incorreta. |
| HTTP_403 | Chave sem permissão para a instância. |
| HTTP_404 | Nome da instância ou URL incorreto. |
| CONNECTION | Docker ou API indisponível na porta 8085. |
| TIMEOUT | API demorando para responder. |
| `close` ou `connecting` | Conectar o WhatsApp pelo QR Code. |
| API_REJECTED | Conferir instância e destinatário. |
| BAD_RESPONSE | Conferir se a URL aponta para a API correta. |

Estados dos avisos no Firestore:

- `pendente`: aguardando envio ou nova tentativa.
- `enviando`: processamento em andamento.
- `enviado`: requisição aceita pela API; não comprova leitura ou entrega.
- `ignorado`: reserva cancelada ou não encontrada.

Avisos pendentes são recuperados quando o servidor reinicia. Avisos enviados não são reenviados automaticamente.

Se o remetente e o destinatário forem o mesmo número, confira também a conversa com você mesmo no WhatsApp.

## Executar em outra máquina

Na nova máquina:

1. Instale Flutter, Node.js 22, Docker Compose e Android SDK.
2. Copie ou clone o projeto.
3. Configure os arquivos `.env` e a chave administrativa de forma privada.
4. Execute `flutter pub get` e `npm ci`.
5. Inicie o Docker.
6. Confira a instância e conecte o WhatsApp, se necessário.
7. Inicie o servidor local.
8. Configure o USB e execute o aplicativo.

As reservas, os serviços e as permissões permanecem no Firebase quando o mesmo projeto é utilizado.

Os volumes do Docker não são transferidos ao copiar apenas a pasta do código. Sem migrar os volumes, pode ser necessário criar a instância e conectar o WhatsApp novamente.

## Regras da agenda

- Um atendimento por vez.
- Segunda a sábado, das 09:00 às 19:00, horário de Brasília.
- Inícios a cada 15 minutos.
- Até 90 dias de antecedência.
- A duração total deve caber no expediente.
- Sem configuração de feriados, intervalos ou múltiplos barbeiros.
- Para alterar o horário, cancele a reserva e faça outra.

## Verificações de desenvolvimento

Na raiz:

```bash
dart format lib test
flutter analyze
flutter test
```

Na pasta `servidor-local`:

```bash
npm test
```

Para testes com Firestore emulado, na raiz:

```bash
servidor-local/node_modules/.bin/firebase emulators:exec --project demo-manos --only firestore "cd servidor-local && npm run test:integration"
```

Os testes emulados utilizam `demo-manos` e respostas simuladas da Evolution API, sem enviar WhatsApp real.

## Problemas comuns

| Problema | Solução |
|---|---|
| Celular não aparece | Ative depuração USB, confira o cabo e autorize o computador. |
| ADB mostra `unauthorized` | Desbloqueie o celular e aceite a autorização de depuração. |
| App abre, mas não conecta à agenda | Confira `npm start`, depuração USB e autorização; aguarde a conexão automática. Se o ADB não for encontrado, configure `ADB_PATH`. |
| Exige pagamento antes de mostrar a tela de simulação | Recompile e reinstale o APK atualizado. |
| Erro de conexão ao service protocol do Flutter | Gere o APK debug e instale com `adb install -r`, conforme instruções acima. |
| Admin aparece como cliente | Confira o UID autorizado e faça logout/login. |
| Reserva salva, mas sem WhatsApp | Confira Docker, instância conectada e diagnóstico. |
| Firebase não inicializa no Android | Confira o pacote e o `google-services.json` correspondente. |
| Porta 3030 ocupada | Encerre o servidor antigo antes de iniciar outro. |

## Arquivos privados

Não publique:

- `servidor-local/firebase-admin.json`.
- Arquivos `.env`.
- Chaves da Evolution API.
- Senhas do PostgreSQL e Redis.
- Chaves privadas de assinatura do aplicativo.

O JSON administrativo pertence somente ao servidor e não deve ser incluído no APK.

## Encerramento

Pressione `Ctrl+C` no terminal do servidor local.

Para parar os containers preservando os volumes:

```bash
docker compose stop
```

As reservas permanecem no Firestore. Para processar novos agendamentos e enviar mensagens, o servidor local e a API precisam estar ativos.

## Reconexão USB automática

Ao executar `npm start`, `usb-forward.js` verifica o ADB a cada 3 segundos e restaura o encaminhamento da porta 3030 após reconexão ou reinício do aparelho. Autorize a depuração USB no celular. Se o ADB não for encontrado, configure `ADB_PATH=/caminho/para/adb` em `servidor-local/.env` e reinicie o Node. `USB_FORWARD_ENABLED=false` desativa a automação.

Para usar o app já instalado, inicie Docker e Node, conecte o USB e abra o aplicativo. `flutter run` é necessário apenas ao desenvolver ou atualizar o app. A ligação USB não exige a mesma rede Wi-Fi; Firebase e WhatsApp continuam exigindo internet. O APK precisa usar `AGENDA_API_URL=http://127.0.0.1:3030`. Depois de modificar essa URL, recompile e reinstale o APK.
