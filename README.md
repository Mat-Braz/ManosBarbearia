# Manos Barbearia — demonstração local com Firebase Spark

Esta versão mantém o visual preto/dourado, login, cadastro e perfil existentes, catálogo compartilhado e controles exclusivos do administrador. O cliente escolhe serviços, dia e horário; a reserva fica salva no Firestore e aparece na agenda do administrador. Não existe pagamento online.

**Não é necessário contratar Blaze, cadastrar cartão, publicar Cloud Functions, configurar Secret Manager ou criar túnel HTTPS.** O Firebase fornece Authentication e Firestore no plano Spark, dentro das cotas gratuitas. A lógica de reserva e o envio de WhatsApp executam no seu computador, em um servidor Node.js local.

Esta versão substitui as instruções e os ZIPs anteriores. Use a pasta `servidor-local`; não existe mais uma pasta `functions` nesta entrega. `firebase.json` contém somente as regras do Firestore, de modo que o comando de publicação abaixo não cria serviços de computação na nuvem.

## Como funciona

```text
Aplicativo Flutter → servidor local :3030 → Firebase Auth / Firestore (Spark)
                                           ↓ fila persistida de avisos
                             servidor local → API Docker :8085 → WhatsApp do admin
```

O servidor verifica o token do Firebase Auth, lê preços/durações do catálogo e confirma a reserva em uma transação. Tentativas simultâneas no mesmo intervalo não geram duas reservas. O app consulta o Firestore para mostrar os agendamentos, respeitando as regras por cliente e administrador. O cliente não escreve reservas nem altera serviços diretamente.

A fila é criada junto com a reserva. Após a confirmação, o servidor tenta enviar a mensagem ao administrador e verifica pendências a cada 30 segundos. Falhar no WhatsApp não desfaz a reserva. Cadastrar ou editar serviços não envia mensagens.

## Preparação única

### 1. Extraia esta versão e abra a pasta certa

Abra no VS Code a pasta interna `ManosBarbearia`, que contém `pubspec.yaml`, `firebase.json`, `lib`, `servidor-local` e `evolution-api`. Os comandos deste guia partem dessa pasta, salvo indicação contrária.

Requisitos: Flutter compatível com `pubspec.yaml`, Node.js **22**, npm e Docker com Docker Compose. Confirme:

```bash
flutter --version
node --version
npm --version
docker compose version
```

Se o seu Docker usar o comando antigo `docker-compose`, substitua `docker compose` por `docker-compose` nos exemplos.

### 2. Confira o Firebase Spark já existente

No Console do Firebase, selecione o projeto **manosbarbearia**. Mantenha o plano **Spark**. Em Authentication, o provedor E-mail/senha deve estar habilitado. Em Firestore Database, utilize o banco existente `(default)`, sem apagar usuários ou serviços.

A configuração original do aplicativo já aponta para esse projeto. Não é necessário criar outro projeto nem executar `firebase init`.

### 3. Baixe a chave administrativa para o servidor local

No Console do Firebase:

1. Engrenagem → Configurações do projeto → Contas de serviço.
2. Seção Firebase Admin SDK → Gerar nova chave privada.
3. Salve o JSON como **`firebase-admin.json` dentro de `servidor-local`**.

Essa chave serve apenas para o processo local. Ela não deve ser colocada em `assets`, `lib`, Git ou em um ZIP compartilhado. O `.gitignore` já a exclui. Não envie a chave em mensagens.

### 4. Instale e configure

Na raiz do projeto:

```bash
flutter pub get
cd servidor-local
npm ci
cp .env.example .env
```

No Windows/PowerShell, substitua o último comando por `Copy-Item .env.example .env`.

O `.env` terá:

```dotenv
GOOGLE_APPLICATION_CREDENTIALS=./firebase-admin.json
GOOGLE_CLOUD_PROJECT=manosbarbearia
PORT=3030
HOST=127.0.0.1
EVOLUTION_API_URL=http://127.0.0.1:8085
EVOLUTION_INSTANCE=ManosBarbearia
ADMIN_WHATSAPP=5517996392288
```

O número informado do administrador já é o padrão: **+55 (17) 99639-2288**. O servidor lê a chave `AUTHENTICATION_API_KEY` automaticamente do arquivo `evolution-api/.env` original. A chave não vai para o Flutter. Se necessário, pode substituí-la somente no `.env` local com `EVOLUTION_API_KEY=...`.

O endereço `http://127.0.0.1:8085` está correto porque o servidor Node executa no computador, e seu Compose publica **8085 da máquina → 8080 do container**. Não use `http://evolution-api:8080` no Node fora do Docker. O `SERVER_URL=http://localhost` do `.env` do Docker não é utilizado como endereço do servidor de agendamentos.

### 5. Publique somente as regras do Firestore

Ainda em `servidor-local`, execute:

```bash
npx firebase login
npx firebase deploy --project manosbarbearia --only firestore:rules --config ../firebase.json
```

Isso publica apenas as regras do banco e funciona no plano Spark. Não execute `deploy --only functions`.

As regras permitem que usuários autenticados consultem o catálogo, que apenas o administrador altere serviços e que cada cliente veja somente suas reservas. A conta administrativa vê toda a agenda. Escritas de reservas, bloqueios e fila são feitas apenas pelo servidor local.

Se o mesmo banco tiver outras coleções utilizadas por outro aplicativo, integre as regras antes da publicação: a regra final bloqueia acessos não previstos. Se você já havia publicado Cloud Functions de uma versão anterior, este comando não as apaga. A versão atual não as utiliza; funções antigas de WhatsApp devem ser desativadas/excluídas antes do teste para evitar notificações duplicadas.

### 6. Marque a conta existente como administrador

Em Firebase → Authentication → Usuários, copie o **UID da conta administrativa existente**, não o e-mail. Ainda em `servidor-local`, execute:

```bash
npm run admin -- UID_DA_CONTA_ADMIN
```

O script usa a chave JSON e o `.env` local. Não cria outra conta. A mensagem esperada é:

```text
Permissão atribuída à conta existente. Saia e entre novamente no app.
```

A permissão usa a custom claim `admin: true`, não um campo editável no documento `users`. Não execute esse comando para a conta de cliente usada no teste. Faça logout/login da conta administrativa para atualizar a permissão.

## Como testar — três terminais abertos

### Terminal 1: API Docker

A partir da raiz do projeto:

```bash
cd evolution-api
docker compose up -d
docker compose ps
```

Os containers `evolution_api`, `evolution_postgres` e `evolution_redis` devem estar ativos. No gerenciador da sua Evolution API, confirme que a instância **ManosBarbearia** existe e está conectada ao WhatsApp (faça a leitura do QR Code se necessário). O endereço local é `http://localhost:8085`; a interface do gerenciador depende da versão da sua imagem.

### Terminal 2: servidor de agendamentos e WhatsApp

Abra outro terminal na raiz:

```bash
cd servidor-local
npm start
```

Deixe-o aberto. Espere a mensagem:

```text
Agenda local pronta em http://127.0.0.1:3030 — Firebase Spark.
WhatsApp: fila local ativa. Mantenha este terminal e a Evolution API abertos.
```

Abra `http://127.0.0.1:3030/health` no navegador. A resposta esperada é:

```json
{"ok":true,"mode":"local-spark"}
```

Esse teste confirma que o processo local está aberto; o recebimento do WhatsApp deve ser validado com uma reserva de teste.

### Terminal 3: aplicativo

Na raiz:

```bash
flutter run -d chrome
```

O app usa o servidor local automaticamente. Não há URL pública ou endpoint de Cloud Functions para configurar.

### Roteiro da demonstração

1. Entre como administrador. Cadastre um serviço com preço e duração válidos. Nenhum WhatsApp deve ser enviado ao cadastrar o serviço.
2. Saia e entre com uma conta comum. Ela deve enxergar os serviços sem botões para cadastrar, editar ou excluir.
3. Toque em Agendar, selecione um ou mais serviços, escolha um dia e um horário disponível e confirme. Não há tela de pagamento.
4. Confira a reserva na aba Agendamentos do cliente.
5. Saia e entre como administrador: a mesma reserva deve aparecer com cliente, telefone, serviços e horário.
6. Confira o WhatsApp do administrador **+55 (17) 99639-2288**. O aviso contém os dados da reserva e não uma propaganda de serviço.
7. Tente reservar o mesmo intervalo com outro cliente: ele deve ficar indisponível.
8. Cancele uma reserva futura. O horário deve ser liberado. O cancelamento não envia outro aviso de WhatsApp nesta versão.
9. Para demonstrar tolerância a falha, deixe o servidor Node aberto e pare temporariamente somente `evolution-api`. Faça uma reserva: ela deve continuar aparecendo na agenda. Ao iniciar novamente a API, o aviso pendente é tentado em até cerca de 30 segundos.

Você pode alternar as contas no mesmo app. Para vê-las simultaneamente, use outro navegador ou perfil separado do navegador; abas do mesmo perfil podem compartilhar a sessão do Firebase.

## Testar em emulador Android ou celular

Para a primeira demonstração, prefira Chrome no mesmo computador. Se quiser outro dispositivo, o endereço `127.0.0.1` dele não aponta para seu computador.

- Emulador Android padrão: inicie o Node com `HOST=0.0.0.0` no `.env` local e execute `flutter run --dart-define=AGENDA_API_URL=http://10.0.2.2:3030`.
- Celular físico na mesma rede: configure `HOST=0.0.0.0`, libere a porta 3030 no firewall local e execute `flutter run --dart-define=AGENDA_API_URL=http://IP_LOCAL_DO_COMPUTADOR:3030`.

O HTTP local é permitido apenas no manifesto Android de debug para esse teste. A URL da Evolution API continua `http://127.0.0.1:8085` no servidor Node, pois é ele que conversa com o Docker. As credenciais continuam apenas no computador.

## Problemas comuns

| Mensagem/situação | O que conferir |
|---|---|
| Não foi possível conectar ao servidor local | `npm start` aberto; rota `/health` acessível; endereço `AGENDA_API_URL` correto. |
| Falha ao iniciar servidor | `.env` copiado; `firebase-admin.json` presente e do projeto correto; conexão com a Internet. |
| EADDRINUSE | Já há outro servidor usando a porta 3030. Encerre o processo antigo ou ajuste `PORT` e a URL do app juntos. |
| Permission denied ao ler serviços/reservas | Publique `firestore.rules`, confira o projeto e faça logout/login. |
| Admin sem botões de edição | Execute `npm run admin -- UID` para a conta certa e faça logout/login. |
| Reserva salva, mas sem WhatsApp | Veja o terminal Node; confira Docker, instância conectada, chave do `.env` e telefone do admin. |
| API informa que a instância não existe | Confira o nome exato da instância; atualize `EVOLUTION_INSTANCE` e reinicie o Node. |
| O número conectado à instância também é o destino | A entrega para o próprio número depende da versão/provedor. Se necessário, use uma instância remetente com outro número e mantenha o destinatário admin. |

Não compartilhe o JSON administrativo nem as chaves da API ao enviar um erro para análise.

## Limites da demonstração

Uma agenda, um atendimento por vez; segunda a sábado, 09:00–19:00, horário de Brasília; inícios a cada 15 minutos, até 90 dias de antecedência. A duração total precisa caber no expediente. Sem feriados, intervalos ou múltiplos barbeiros configurados. Para mudar uma reserva, cancele e crie outra.

Para criar/cancelar/concluir reservas, o servidor local precisa estar aberto e conectado ao Firebase. O WhatsApp depende também do Docker e da instância conectada. Mesmo se o servidor for fechado, as reservas já salvas continuam no Firestore e podem ser consultadas pelo app. Ao reiniciar, a fila persistida recupera avisos pendentes. Não há geração automática de avisos para reservas muito antigas, criadas antes desta fila existir.

O estado `enviado` em `notificacoesWhatsApp` indica aceitação pela Evolution API, não leitura no telefone. Há proteção contra repetições comuns; uma falha de conexão após a API aceitar a mensagem pode excepcionalmente gerar aviso duplicado em uma nova tentativa. Não edite manualmente `agendaDias`, `agendaPedidos` ou `notificacoesWhatsApp`.

No Spark, respeite as cotas gratuitas de leituras/escritas/armazenamento. A fila usa uma consulta a cada 30 segundos enquanto o servidor está aberto; feche-o depois da demonstração. Não há contratação automática de plano nesta versão.

## Verificações de desenvolvimento

```bash
dart format lib test
flutter test
flutter analyze
flutter build web
cd servidor-local
npm test
cd ..
```

Testes de regras, concorrência de reservas e fila local com Firestore emulado (exigem Java compatível):

```bash
servidor-local/node_modules/.bin/firebase emulators:exec --project demo-manos --only firestore "cd servidor-local && npm run test:integration"
```

Esses testes usam o projeto fictício `demo-manos` e uma Evolution API simulada. Não enviam mensagens reais nem modificam o Firebase de produção. Os erros `PERMISSION_DENIED` dos testes de bloqueio são esperados.

Referências: [planos Firebase](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans), [transações do Firestore](https://firebase.google.com/docs/firestore/manage-data/transactions).
