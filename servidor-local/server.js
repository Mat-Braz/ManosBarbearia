const http = require('node:http');
const statuses = { unauthenticated: 401, 'permission-denied': 403, 'failed-precondition': 409, 'invalid-argument': 400 };
function createServer({ handlers, verifyToken, afterCreate = () => {} }) {
  return http.createServer(async (req, res) => {
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'POST, GET, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
    res.setHeader('Cache-Control', 'no-store');
    res.setHeader('Access-Control-Allow-Private-Network', 'true');
    const send = (status, body) => {
      res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify(body));
    };
    if (req.method === 'OPTIONS') { res.writeHead(204); res.end(); return; }
    const name = req.url?.split('?')[0].slice(1);
    if (req.method === 'GET' && name === 'health') return send(200, { ok: true, mode: 'local-spark' });
    if (!['availableSlots', 'createAppointment', 'updateAppointment'].includes(name) || req.method !== 'POST') {
      return send(404, { error: { message: 'Rota não encontrada.' } });
    }
    try {
      const bearer = /^Bearer (\S+)$/.exec(req.headers.authorization || '');
      if (!bearer) return send(401, { error: { message: 'Entre na sua conta.' } });
      let token;
      try { token = await verifyToken(bearer[1]); }
      catch (_) { return send(401, { error: { message: 'Sessão inválida. Saia e entre novamente.' } }); }
      let raw = '';
      for await (const chunk of req) {
        raw += chunk.toString();
        if (Buffer.byteLength(raw) > 65536) return send(413, { error: { message: 'Requisição muito grande.' } });
      }
      let body;
      try { body = JSON.parse(raw); } catch (_) { return send(400, { error: { message: 'Dados inválidos.' } }); }
      if (!body?.data || typeof body.data !== 'object' || Array.isArray(body.data)) {
        return send(400, { error: { message: 'Dados inválidos.' } });
      }
      const result = await handlers[name]({ auth: { uid: token.uid, token }, data: body.data });
      send(200, { result });
      if (name === 'createAppointment') Promise.resolve().then(afterCreate).catch(() => {});
    } catch (error) {
      send(statuses[error.code] || 500, { error: { message: statuses[error.code] ? error.message : 'Não foi possível processar a agenda. Tente novamente.' } });
    }
  });
}

async function main() {
  const { loadConfig } = require('./config');
  const config = loadConfig();
  require('./firebase');
  const { getAuth } = require('firebase-admin/auth');
  const { getFirestore } = require('firebase-admin/firestore');
  const { configValues } = require('./whatsapp');
  // Falhar com instruções no terminal antes de abrir um servidor sem credencial válida.
  if (!process.env.FIRESTORE_EMULATOR_HOST && !process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    throw Error('Copie .env.example para .env e configure GOOGLE_APPLICATION_CREDENTIALS com sua chave administrativa JSON.');
  }
  configValues(config.whatsapp);
  const db = getFirestore();
  await db.collection('servicos').limit(1).get();
  const { startWorker } = require('./worker');
  const worker = startWorker({ db, config: config.whatsapp });
  const server = createServer({ handlers: require('./index'), verifyToken: token => getAuth().verifyIdToken(token), afterCreate: worker.run });
  let usb;
  server.on('error', error => { usb?.stop(); worker.stop(); console.error('Não foi possível iniciar o servidor:', error.code); process.exitCode = 1; });
  server.listen(config.port, config.host, () => {
    console.log(`Agenda local pronta em http://${config.host}:${config.port} — Firebase Spark.`);
    console.log('WhatsApp: fila local ativa. Mantenha este terminal e a Evolution API abertos.');
    worker.run();
    usb = require('./usb-forward').startUsbForward({ port: config.port });
  });
  const stop = () => { usb?.stop(); worker.stop(); server.close(() => process.exit(0)); };
  process.once('SIGINT', stop); process.once('SIGTERM', stop);
}
if (require.main === module) main().catch(error => {
  console.error('Falha ao iniciar. Verifique .env, firebase-admin.json, conexão e permissões do Firebase.');
  if (!error.code) console.error(error.message);
  process.exitCode = 1;
});
module.exports = { createServer };
