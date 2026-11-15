const { ApiError: HttpsError } = require('./errors');
const { getFirestore, Timestamp, FieldValue } = require('firebase-admin/firestore');
const { slots, dayStart } = require('./schedule');
const { validatePayment, simulatedReceipt } = require('./payment');
require('./firebase');
const db = getFirestore();
const fail = message => { throw new HttpsError('failed-precondition', message); };
const callable = handler => async request => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Entre na sua conta.');
  try { return await handler(request); }
  catch (error) {
    if (error instanceof HttpsError) throw error;
    console.error('Falha de agenda:', error.code || 'erro-interno');
    throw new HttpsError('internal', 'Não foi possível processar a agenda. Tente novamente.');
  }
};
async function catalog(tx, ids) {
  if (!Array.isArray(ids) || !ids.length || ids.length > 15 || new Set(ids).size !== ids.length || ids.some(id => typeof id !== 'string' || !id || id.includes('/'))) fail('Selecione entre 1 e 15 serviços distintos.');
  const docs = await Promise.all(ids.map(id => tx.get(db.collection('servicos').doc(id))));
  return docs.map(doc => {
    if (!doc.exists) fail('Um serviço foi removido. Atualize seu carrinho.');
    const s = doc.data();
    if (!Number.isFinite(s.preco) || s.preco < 0 || !Number.isInteger(s.tempoMinutos) || s.tempoMinutos <= 0) fail('Serviço com preço ou duração inválidos. Contate a barbearia.');
    return { id: doc.id, nome: s.nome, preco: s.preco, tempoMinutos: s.tempoMinutos };
  });
}
function validateDay(day) {
  try { dayStart(day); } catch (_) { fail('Data inválida.'); }
}
exports.availableSlots = callable(async ({ data }) => {
  validateDay(data.day);
  return db.runTransaction(async tx => {
    const items = await catalog(tx, data.serviceIds);
    const duration = items.reduce((n, s) => n + s.tempoMinutos, 0);
    if (duration > 600) fail('Os serviços excedem o horário de funcionamento.');
    const day = await tx.get(db.collection('agendaDias').doc(data.day));
    return { slots: slots(data.day, duration, day.data()?.bookings), duration,
      total: items.reduce((n, s) => n + Math.round(s.preco * 100), 0) / 100 };
  });
});
exports.createAppointment = callable(async ({ auth, data }) => {
  validateDay(data.day);
  const paymentMethod = validatePayment(data.payment);
  const ref = db.collection('agendamentos').doc();
  const dayRef = db.collection('agendaDias').doc(data.day);
  // A chave de idempotência evita duplicação se a resposta se perder.
  if (typeof data.requestId !== 'string' || !/^[a-zA-Z0-9_-]{16,100}$/.test(data.requestId)) fail('Identificador da reserva inválido.');
  const keyRef = db.collection('agendaPedidos').doc(`${auth.uid}_${data.requestId}`);
  return db.runTransaction(async tx => {
    const key = await tx.get(keyRef);
    if (key.exists) {
      const previous = await tx.get(db.collection('agendamentos').doc(key.data().appointmentId));
      if (!previous.exists || previous.data().status !== 'confirmado') {
        fail('A reserva desta tentativa já foi cancelada ou concluída. Volte ao carrinho e atualize os horários.');
      }
      return { id: key.data().appointmentId, payment: previous.data()?.payment || null };
    }
    const items = await catalog(tx, data.serviceIds);
    const duration = items.reduce((n, s) => n + s.tempoMinutos, 0);
    const total = items.reduce((n, s) => n + Math.round(s.preco * 100), 0) / 100;
    if (duration > 600) fail('Os serviços excedem o horário de funcionamento.');
    if (total !== data.expectedTotal || duration !== data.expectedDuration) fail('O preço ou a duração mudou. Atualize o carrinho antes de confirmar.');
    const [day, profile] = await Promise.all([tx.get(dayRef), tx.get(db.collection('users').doc(auth.uid))]);
    if (!profile.exists) fail('Complete seu perfil antes de agendar.');
    const bookings = day.data()?.bookings || {};
    if (!slots(data.day, duration, bookings).includes(data.minute)) fail('Horário indisponível. Escolha outro horário.');
    const payment = simulatedReceipt(paymentMethod, total, ref.id);
    bookings[ref.id] = { start: data.minute, end: data.minute + duration };
    tx.set(dayRef, { bookings });
    tx.create(ref, { userId: auth.uid, customerName: profile.data().name || 'Cliente',
      customerPhone: profile.data().phone || '', day: data.day, minute: data.minute,
      startsAt: Timestamp.fromMillis(dayStart(data.day) + data.minute * 60000),
      items, duration, total, payment, status: 'confirmado', createdAt: FieldValue.serverTimestamp() });
    tx.create(keyRef, { appointmentId: ref.id });
    tx.create(db.collection('notificacoesWhatsApp').doc(ref.id), {
      status: 'pendente', attempts: 0, leaseUntil: 0, createdAt: FieldValue.serverTimestamp(),
    });
    return { id: ref.id, payment };
  });
});
exports.updateAppointment = callable(async ({ auth, data }) => {
  if (typeof data.id !== 'string' || !data.id || data.id.includes('/')) fail('Agendamento inválido.');
  if (!['cancelado', 'concluido'].includes(data.status)) fail('Situação inválida.');
  const ref = db.collection('agendamentos').doc(data.id);
  return db.runTransaction(async tx => {
    const doc = await tx.get(ref);
    if (!doc.exists) fail('Agendamento não encontrado.');
    const booking = doc.data();
    const admin = auth.token.admin === true;
    if (!admin && (booking.userId !== auth.uid || data.status !== 'cancelado')) throw new HttpsError('permission-denied', 'Acesso negado.');
    if (booking.status !== 'confirmado') fail('Este agendamento já foi encerrado.');
    if (!admin && booking.startsAt.toMillis() <= Date.now()) fail('Só é possível cancelar antes do início.');
    if (data.status === 'concluido' && booking.startsAt.toMillis() > Date.now()) fail('O atendimento ainda não começou.');
    const dayRef = db.collection('agendaDias').doc(booking.day);
    const day = await tx.get(dayRef);
    const bookings = day.data()?.bookings || {};
    // Atendimento concluído continua ocupando seu intervalo até o término.
    if (data.status === 'cancelado') delete bookings[doc.id];
    tx.set(dayRef, { bookings });
    const changes = { status: data.status, updatedAt: FieldValue.serverTimestamp() };
    if (data.status === 'cancelado' && booking.payment?.simulated === true) {
      changes['payment.status'] = 'cancelado';
    }
    tx.update(ref, changes);
    return { ok: true };
  });
});
