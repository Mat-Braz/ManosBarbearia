const { configValues, normalizePhone, httpError } = require('./whatsapp');
async function diagnose(config, fetchImpl = fetch) {
  const values = configValues(config);
  const base = values.endpoint.split('/message/sendText/')[0];
  const headers = { apikey: values.apiKey };
  const get = path => fetchImpl(base + path, { method: 'GET', redirect: 'error', headers, signal: AbortSignal.timeout(10000) });
  const lines = ['Destino dos avisos: ' + values.number, 'Instância configurada: ' + config.instance];
  try {
    const response = await get('/instance/connectionState/' + encodeURIComponent(config.instance));
    if (!response.ok) lines.push(httpError(response.status).message);
    else {
      const data = await response.json();
      const state = data?.instance?.state || data?.state || 'desconhecido';
      lines.push('Conexão da instância: ' + state);
      if (state !== 'open') lines.push('Conecte a instância pelo QR Code no gerenciador da Evolution API.');
    }
    const instancesResponse = await get('/instance/fetchInstances');
    if (instancesResponse.ok) {
      const raw = await instancesResponse.json();
      const instances = Array.isArray(raw) ? raw : Array.isArray(raw?.instances) ? raw.instances : [];
      const names = instances.map(item => item.name || item.instance?.instanceName || item.instanceName).filter(Boolean);
      if (names.length) lines.push('Instâncias disponíveis: ' + names.join(', '));
      const item = instances.find(i => (i.name || i.instance?.instanceName || i.instanceName) === config.instance);
      const sender = item?.ownerJid || item?.owner || item?.instance?.ownerJid;
      if (sender) {
        const number = String(sender).split('@')[0].split(':')[0];
        try {
          if (normalizePhone(number) === values.number) lines.push('A instância remetente usa o próprio número do administrador. Confira também a conversa com você mesmo no WhatsApp; para separar remetente e destinatário, conecte outro número à instância.');
        } catch (_) {}
      }
    }
  } catch (_) {
    lines.push('Não foi possível consultar a Evolution API. Confira Docker, endereço e porta 8085.');
  }
  return lines;
}
async function main() {
  const { loadConfig } = require('./config');
  const lines = await diagnose(loadConfig().whatsapp);
  lines.forEach(line => console.log(line));
  try {
    require('./firebase');
    const { getFirestore } = require('firebase-admin/firestore');
    const queue = await getFirestore().collection('notificacoesWhatsApp').limit(20).get();
    if (queue.empty) console.log('Nenhum aviso recente na fila. Faça uma NOVA reserva usando o servidor local atualizado.');
    for (const doc of queue.docs) {
      const d = doc.data();
      console.log('Aviso ' + doc.id + ': ' + d.status + ' | tentativas: ' + (d.attempts || 0) + (d.lastErrorCode ? ' | erro: ' + d.lastErrorCode : ''));
    }
  } catch (_) { console.log('Não foi possível consultar a fila do Firebase. Confira firebase-admin.json e a conexão.'); }
  console.log('Diagnóstico concluído. Nenhuma mensagem de teste foi enviada.');
}
if (require.main === module) main().catch(() => { console.error('Confira a configuração no .env. Nenhuma chave foi exibida.'); process.exitCode = 1; });
module.exports = { diagnose };
