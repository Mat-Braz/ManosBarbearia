const { randomUUID } = require('node:crypto');
const { FieldValue } = require('firebase-admin/firestore');
class WhatsappError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}
function httpError(status) {
  const messages = {
    401: 'Chave da Evolution API inválida. Confira AUTHENTICATION_API_KEY no .env do Docker.',
    403: 'A chave não tem permissão para enviar por esta instância.',
    404: 'Instância ou rota não encontrada. Confira EVOLUTION_INSTANCE e EVOLUTION_API_URL.',
    400: 'A Evolution API rejeitou o envio. Confira conexão da instância e número do destinatário.',
  };
  return new WhatsappError('HTTP_' + status, messages[status] || ('Evolution API indisponível: HTTP ' + status + '.'));
}

function normalizePhone(value) {
  const digits = String(value || '').replace(/\D/g, '');
  // Comprimento resolve a ambiguidade de DDD 55 com o código do país 55.
  const number = digits.length === 10 || digits.length === 11 ? `55${digits}` : digits;
  if (!/^55\d{10,11}$/.test(number)) throw Error('WhatsApp do administrador inválido. Informe DDI 55, DDD e número.');
  return number;
}
function configValues(config) {
  const url = new URL(config.baseUrl);
  const local = ['localhost', '127.0.0.1', '[::1]', 'evolution-api'].includes(url.hostname);
  if ((url.protocol !== 'https:' && !(url.protocol === 'http:' && local)) ||
      url.username || url.password || url.search || url.hash) {
    throw Error('Use HTTP local para o Docker ou HTTPS para uma API externa.');
  }
  if (!config.instance?.trim() || !config.apiKey?.trim()) throw Error('Configure a instância e a chave da Evolution API.');
  return { endpoint: `${url.href.replace(/\/$/, '')}/message/sendText/${encodeURIComponent(config.instance.trim())}`,
    number: normalizePhone(config.adminPhone), apiKey: config.apiKey.trim() };
}
const clean = value => String(value || '').replace(/[\r\n*_`~]/g, ' ').trim();
function messageFor(id, booking) {
  const minute = Number(booking.minute);
  const hour = `${String(Math.floor(minute / 60)).padStart(2, '0')}:${String(minute % 60).padStart(2, '0')}`;
  const total = Number(booking.total).toFixed(2).replace('.', ',');
  return [
    '💈 *MANOS BARBEARIA*', '*Novo agendamento confirmado*', '',
    `Cliente: ${clean(booking.customerName)}`,
    `Telefone do cliente: ${clean(booking.customerPhone)}`,
    `Dia: ${String(booking.day).split('-').reverse().join('/')}`,
    `Horário: ${hour} (Brasília)`,
    'Serviços:', ...booking.items.map(item => `• ${clean(item.nome)}`),
    `Duração: ${booking.duration} minutos`, `Total informativo: R$ ${total}`,
    ...(booking.payment?.simulated ? [`Pagamento: ${booking.payment.method === 'pix' ? 'Pix' : 'Cartão de teste'} — APROVADO EM SIMULAÇÃO (sem cobrança real)`] : []),
    '', `Reserva: ${id}`, 'Consulte a agenda do aplicativo para ver a situação atual.',
  ].join('\n');
}

// Chamado após o commit da reserva. Uma falha de WhatsApp não desfaz o agendamento.
// O processo local pode repetir tentativas: sent e uma concessão temporária evitam envios comuns duplicados.
async function notifyAdmin({ db, id, booking, config, fetchImpl = fetch }) {
  if (booking.status !== 'confirmado') return;
  const values = configValues(config);
  const ref = db.collection('notificacoesWhatsApp').doc(id);
  const owner = randomUUID();
  const claimed = await db.runTransaction(async tx => {
    const doc = await tx.get(ref);
    const state = doc.data();
    if (state?.status === 'enviado') return false;
    if (state?.status === 'enviando' && state.leaseUntil > Date.now()) {
      throw new WhatsappError('BUSY', 'Notificação em processamento.');
    }
    tx.set(ref, { status: 'enviando', owner, leaseUntil: Date.now() + 120000,
      attempts: (state?.attempts || 0) + 1, createdAt: state?.createdAt || FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp() });
    return true;
  });
  if (!claimed) return;
  let accepted = false;
  try {
    const response = await fetchImpl(values.endpoint, {
      method: 'POST', redirect: 'error', signal: AbortSignal.timeout(15000),
      headers: { 'Content-Type': 'application/json', apikey: values.apiKey },
      body: JSON.stringify({ number: values.number, text: messageFor(id, booking) }),
    });
    // Não registrar corpo de resposta: pode conter telefone, mensagem ou credenciais.
    if (!response.ok) throw httpError(response.status);
    const receipt = typeof response.json === 'function' ? await response.json().catch(() => null) : null;
    if (typeof response.json === 'function' && !receipt) throw new WhatsappError('BAD_RESPONSE', 'A URL da API não retornou JSON. Confira EVOLUTION_API_URL.');
    if (receipt?.error || ['ERROR', 'FAILED'].includes(String(receipt?.status).toUpperCase())) {
      throw new WhatsappError('API_REJECTED', 'A Evolution API retornou falha no corpo da resposta. Confira a instância e o destinatário.');
    }
    accepted = true;
    await ref.update({ status: 'enviado', leaseUntil: 0, sentAt: FieldValue.serverTimestamp(), lastErrorCode: null, lastError: null, updatedAt: FieldValue.serverTimestamp() });
   } catch (error) {
    const failure = error instanceof WhatsappError ? error : new WhatsappError(
      error?.name === 'TimeoutError' || error?.name === 'AbortError' ? 'TIMEOUT' : 'CONNECTION',
      error?.name === 'TimeoutError' || error?.name === 'AbortError'
        ? 'A Evolution API demorou para responder.'
        : 'Não foi possível conectar à Evolution API. Verifique Docker e a porta 8085.',
    );
    if (!accepted) {
      await db.runTransaction(async tx => {
        const doc = await tx.get(ref);
        if (doc.data()?.owner === owner && doc.data()?.status !== 'enviado') {
          tx.update(ref, { status: 'pendente', leaseUntil: 0, lastErrorCode: failure.code, lastError: failure.message, updatedAt: FieldValue.serverTimestamp() });
        }
      });
    }
    // A fila local repete a tentativa. Nunca devolver erro para a reserva já confirmada.
    throw accepted ? new WhatsappError('RECEIPT_SAVE', 'A API aceitou o aviso, mas não foi possível registrar a confirmação no Firebase.') : failure;
  }
}
module.exports = { notifyAdmin, normalizePhone, messageFor, configValues, httpError };
