// Execute com: firebase emulators:exec --only firestore "cd servidor-local && node --test emulator.test.js"
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, updateDoc, collection, query, where, getDocs } = require('firebase/firestore');
let env;
let handlers;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-manos', firestore: { rules: fs.readFileSync('../firestore.rules', 'utf8') } });
  process.env.GCLOUD_PROJECT = 'demo-manos';
  handlers = require('./index');
});
after(async () => { await env?.cleanup(); });
const service = { nome: 'Corte', descricao: '', preco: 40, tempoMinutos: 30, userId: 'admin' };

test('cliente lê catálogo, mas não cria, edita ou exclui serviços; admin pode gerir', async () => {
  const admin = env.authenticatedContext('admin', { admin: true }).firestore();
  const client = env.authenticatedContext('cliente').firestore();
  await assertSucceeds(setDoc(doc(admin, 'servicos/corte'), service));
  await assertSucceeds(getDoc(doc(client, 'servicos/corte')));
  await assertFails(setDoc(doc(client, 'servicos/outro'), service));
  await assertFails(updateDoc(doc(client, 'servicos/corte'), { preco: 1 }));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'servicos/corte')));
});
test('perfil não permite atribuir permissões; cliente só lê seus agendamentos', async () => {
  const client = env.authenticatedContext('cliente', { email: 'cliente@example.com' }).firestore();
  await assertSucceeds(setDoc(doc(client, 'users/cliente'), { name: 'Cliente', phone: '11999999999', email: 'cliente@example.com', createdAt: new Date() }));
  await assertFails(updateDoc(doc(client, 'users/cliente'), { admin: true }));
  await assertFails(updateDoc(doc(client, 'users/cliente'), { role: 'admin' }));
  await env.withSecurityRulesDisabled(async c => {
    await setDoc(doc(c.firestore(), 'agendamentos/de-outro'), { userId: 'outro' });
  });
  await assertFails(getDoc(doc(client, 'agendamentos/de-outro')));
  await assertFails(setDoc(doc(client, 'agendamentos/falso'), { userId: 'cliente', total: 1 }));
  await assertSucceeds(getDocs(query(collection(client, 'agendamentos'), where('userId', '==', 'cliente'))));
  await assertFails(getDoc(doc(client, 'agendaDias/2030-01-01')));
});
test('transações: uma reserva por intervalo, preço do servidor, cancelamento e idempotência', async () => {
  const { getFirestore } = require('firebase-admin/firestore');
  const db = getFirestore();
  await db.doc('servicos/corte').set(service);
  for (const uid of ['cliente', 'outro']) await db.doc(`users/${uid}`).set({ name: uid, phone: '11999999999' });
  let date = new Date(Date.now() + 2 * 86400000);
  while (date.getUTCDay() === 0) date = new Date(date.getTime() + 86400000);
  const day = date.toISOString().slice(0, 10);
  const request = (uid, requestId, extra = {}) => ({ auth: { uid, token: {} }, data: {
    day, minute: 600, serviceIds: ['corte'], expectedTotal: 40, expectedDuration: 30, requestId, payment: { simulated: true, method: 'pix' }, ...extra,
  } });
  await assert.rejects(handlers.createAppointment(request('cliente', 'missingpayment001', { payment: null })), /Conclua a simulação/);
  await assert.rejects(handlers.createAppointment(request('cliente', 'invalidprice00001', { expectedTotal: 1 })), /preço/);
  const results = await Promise.allSettled([
    handlers.createAppointment(request('cliente', 'concurrentclient01')),
    handlers.createAppointment(request('outro', 'concurrentother001')),
  ]);
  assert.equal(results.filter(r => r.status === 'fulfilled').length, 1);
  const winner = results[0].status === 'fulfilled' ? 'cliente' : 'outro';
  const loser = winner === 'cliente' ? 'outro' : 'cliente';
  const key = winner === 'cliente' ? 'concurrentclient01' : 'concurrentother001';
  const original = results.find(r => r.status === 'fulfilled').value;
  const retry = await handlers.createAppointment(request(winner, key));
  assert.equal(original.id, retry.id);
  const saved = (await db.doc(`agendamentos/${original.id}`).get()).data();
  assert.equal(saved.total, 40);
  assert.equal(saved.payment.simulated, true);
  assert.equal(saved.payment.amount, 40);
  assert.equal(saved.payment.reference, 'SIM-' + original.id);
  assert.equal(retry.payment.reference, saved.payment.reference);
  await assert.rejects(handlers.updateAppointment({ auth: { uid: loser, token: {} }, data: { id: original.id, status: 'cancelado' } }), /Acesso negado/);
  await assert.rejects(handlers.updateAppointment({ auth: { uid: winner, token: {} }, data: { id: original.id, status: 'concluido' } }), /Acesso negado/);
  await handlers.updateAppointment({ auth: { uid: winner, token: {} }, data: { id: original.id, status: 'cancelado' } });
  assert.equal((await db.doc(`agendamentos/${original.id}`).get()).data().payment.status, 'cancelado');
  await assert.rejects(handlers.createAppointment(request(winner, key)), /já foi cancelada ou concluída/);
  const available = await handlers.availableSlots({ auth: { uid: loser, token: {} }, data: { day, serviceIds: ['corte'] } });
  assert(available.slots.includes(600));
  await handlers.createAppointment(request(loser, 'aftercancel000001'));
});

test('WhatsApp: envia ao admin, deduplica eventos e repete falhas sem alterar reserva', async () => {
  const { getFirestore } = require('firebase-admin/firestore');
  const { notifyAdmin } = require('./whatsapp');
  const db = getFirestore();
  const config = { baseUrl: 'https://api.exemplo.com', instance: 'ManosBarbearia', adminPhone: '5511999999999', apiKey: 'fake-secret' };
  const booking = { customerName: 'Cliente', customerPhone: '11988888888', day: '2030-01-07', minute: 600, items: [{ nome: 'Corte' }], total: 40, duration: 30, status: 'confirmado' };
  await db.doc('agendamentos/notification-test').set(booking);
  let requests = 0;
  let payload;
  const fetchImpl = async (url, options) => {
    requests++;
    assert.equal(url, 'https://api.exemplo.com/message/sendText/ManosBarbearia');
    assert.equal(options.headers.apikey, 'fake-secret');
    payload = JSON.parse(options.body);
    return { ok: true, status: 201 };
  };
  const args = { db, id: 'notification-test', booking, config, fetchImpl };
  await notifyAdmin(args);
  await notifyAdmin(args);
  assert.equal(requests, 1);
  assert.equal(payload.number, config.adminPhone);
  assert.notEqual(payload.number, booking.customerPhone);
  assert(payload.text.includes('Cliente'));
  assert.equal((await db.doc('notificacoesWhatsApp/notification-test').get()).data().status, 'enviado');
  const failed = { ...args, id: 'notification-retry', fetchImpl: async () => ({ ok: false, status: 503 }) };
  await assert.rejects(notifyAdmin(failed), /Evolution API indisponível/);
  assert.equal((await db.doc('notificacoesWhatsApp/notification-retry').get()).data().status, 'pendente');
  assert.equal((await db.doc('agendamentos/notification-test').get()).data().status, 'confirmado');
  await notifyAdmin({ ...args, id: 'notification-retry' });
  assert.equal(requests, 2);
  await notifyAdmin({ ...args, id: 'notification-canceled', booking: { ...booking, status: 'cancelado' } });
  assert.equal(requests, 2);
  const parallel = await Promise.allSettled([notifyAdmin({ ...args, id: 'notification-parallel' }), notifyAdmin({ ...args, id: 'notification-parallel' })]);
  assert(parallel.some(result => result.status === 'fulfilled'));
  assert.equal(requests, 3);
  const client = env.authenticatedContext('cliente').firestore();
  await assertFails(getDoc(doc(client, 'notificacoesWhatsApp/notification-test')));
  await assertFails(setDoc(doc(client, 'notificacoesWhatsApp/falso'), { status: 'enviado' }));
});

test('fila local recupera aviso após reiniciar e ignora reserva cancelada', async () => {
  const { getFirestore } = require('firebase-admin/firestore');
  const { startWorker } = require('./worker');
  const db = getFirestore();
  const oldQueue = await db.collection('notificacoesWhatsApp').get();
  for (const doc of oldQueue.docs) await doc.ref.delete();
  const booking = { customerName: 'Cliente fila', customerPhone: '11988888888', day: '2030-01-07', minute: 600, items: [{ nome: 'Corte' }], total: 40, duration: 30, status: 'confirmado' };
  await db.doc('agendamentos/fila-nova').set(booking);
  await db.doc('agendamentos/fila-cancelada').set({ ...booking, status: 'cancelado' });
  await db.doc('notificacoesWhatsApp/fila-nova').set({ status: 'pendente', leaseUntil: 0 });
  await db.doc('notificacoesWhatsApp/fila-cancelada').set({ status: 'pendente', leaseUntil: 0 });
  const config = { baseUrl: 'http://127.0.0.1:8085', instance: 'ManosBarbearia', adminPhone: '5517996392288', apiKey: 'fake-key' };
  let sends = 0;
  const first = startWorker({ db, config, fetchImpl: async () => ({ ok: false, status: 503 }), log: { info() {}, error() {} } });
  await first.run(); first.stop();
  assert.equal((await db.doc('notificacoesWhatsApp/fila-nova').get()).data().status, 'pendente');
  const second = startWorker({ db, config, fetchImpl: async (url, options) => {
    assert(url.startsWith('http://127.0.0.1:8085/'));
    assert.equal(JSON.parse(options.body).number, '5517996392288');
    sends++; return { ok: true, status: 201 };
  }, log: { info() {}, error() {} } });
  try {
    await second.run(); await second.run();
    assert.equal(sends, 1);
    assert.equal((await db.doc('notificacoesWhatsApp/fila-cancelada').get()).data().status, 'ignorado');
    assert.equal((await db.doc('agendamentos/fila-nova').get()).data().status, 'confirmado');
  } finally { second.stop(); }
});
