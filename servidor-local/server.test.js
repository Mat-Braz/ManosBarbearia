const { test } = require('node:test');
const assert = require('node:assert/strict');
const { createServer } = require('./server');
const { ApiError } = require('./errors');
async function fixture(t, handlers = {}, afterCreate = () => {}) {
  const server = createServer({ handlers, afterCreate, verifyToken: async token => {
    if (token !== 'token-valido') throw Error('Token rejeitado');
    return { uid: 'cliente', admin: false };
  } });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  return { base, post: (path, data, token = 'token-valido') => fetch(`${base}/${path}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify({ data }),
  }) };
}
test('servidor local responde saúde e preflight do navegador', async t => {
  const { base } = await fixture(t);
  const health = await fetch(`${base}/health`);
  assert.equal((await health.json()).mode, 'local-spark');
  const preflight = await fetch(`${base}/createAppointment`, { method: 'OPTIONS' });
  assert.equal(preflight.status, 204);
  assert.equal(preflight.headers.get('access-control-allow-origin'), '*');
});
test('exige token verificado e não aceita identidade enviada no corpo', async t => {
  let called = 0;
  const { base, post } = await fixture(t, { availableSlots: async request => {
    called++;
    assert.equal(request.auth.uid, 'cliente');
    assert.equal(request.auth.token.admin, false);
    return { slots: [600] };
  } });
  assert.equal((await fetch(`${base}/availableSlots`, { method: 'POST' })).status, 401);
  assert.equal((await post('availableSlots', {}, 'token-falso')).status, 401);
  assert.equal(called, 0);
  const success = await post('availableSlots', { auth: { uid: 'admin', admin: true } });
  assert.equal(success.status, 200);
  assert.deepEqual((await success.json()).result.slots, [600]);
  assert.equal(called, 1);
});
test('reserva responde antes do envio de WhatsApp; falha do envio não altera resultado', async t => {
  let queueCalls = 0;
  const { post } = await fixture(t, { createAppointment: async () => ({ id: 'nova-reserva' }) }, async () => {
    queueCalls++;
    throw Error('API temporariamente fora');
  });
  const response = await post('createAppointment', { serviceIds: ['corte'] });
  assert.equal(response.status, 200);
  assert.equal((await response.json()).result.id, 'nova-reserva');
  assert.equal(queueCalls, 1);
});
test('retorna conflito de agenda em português e rejeita rotas/dados inválidos', async t => {
  const { base, post } = await fixture(t, { createAppointment: async () => { throw new ApiError('failed-precondition', 'Horário indisponível.'); } });
  const response = await post('createAppointment', {});
  assert.equal(response.status, 409);
  assert.equal((await response.json()).error.message, 'Horário indisponível.');
  assert.equal((await post('rota-inexistente', {})).status, 404);
  const malformed = await fetch(`${base}/createAppointment`, { method: 'POST', headers: { Authorization: 'Bearer token-valido' }, body: '{' });
  assert.equal(malformed.status, 400);
});
