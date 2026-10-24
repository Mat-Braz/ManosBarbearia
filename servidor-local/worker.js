const { notifyAdmin } = require('./whatsapp');
// Fila persistida: uma queda da API não cancela a reserva nem perde o aviso.
function startWorker({ db, config, fetchImpl = fetch, intervalMs = 30000, log = console }) {
  let running = false;
  let closed = false;
  const run = async () => {
    if (running || closed) return;
    running = true;
    try {
      const pending = await db.collection('notificacoesWhatsApp')
        .where('status', 'in', ['pendente', 'enviando']).limit(20).get();
      for (const doc of pending.docs) {
        if (closed) break;
        if (doc.data().leaseUntil > Date.now()) continue;
        try {
          const appointment = await db.collection('agendamentos').doc(doc.id).get();
          if (!appointment.exists || appointment.data().status !== 'confirmado') {
            await doc.ref.update({ status: 'ignorado', leaseUntil: 0 });
            continue;
          }
          await notifyAdmin({ db, id: doc.id, booking: appointment.data(), config, fetchImpl });
          log.info(`Aviso de reserva ${doc.id}: aceito pela Evolution API.`);
        } catch (error) {
          const detail = typeof error.code === 'string' && /^(HTTP_|API_REJECTED|CONNECTION|TIMEOUT|BUSY|BAD_RESPONSE|RECEIPT_SAVE)/.test(error.code) ? error.message : 'Verifique a conexão com o Firebase e a API.';
          log.error(`Aviso de reserva ${doc.id}: ${detail} Nova tentativa em 30 segundos.`);
        }
      }
    } catch (_) {
      log.error('Não foi possível consultar a fila. Verifique a conexão e a chave administrativa do Firebase.');
    } finally { running = false; }
  };
  const timer = setInterval(run, intervalMs);
  timer.unref?.();
  return { run, stop() { closed = true; clearInterval(timer); } };
}
module.exports = { startWorker };
