const { test } = require('node:test');
const assert = require('node:assert/strict');
const { normalizePhone, messageFor, configValues } = require('./whatsapp');
const config = { baseUrl: 'https://api.exemplo.com/', instance: 'Manos Barbearia', adminPhone: '(11) 99999-9999', apiKey: 'test-key' };
test('normaliza telefone inclusive DDD 55 sem confundir com DDI', () => {
  assert.equal(normalizePhone('(11) 99999-9999'), '5511999999999');
  assert.equal(normalizePhone('+55 (11) 99999-9999'), '5511999999999');
  assert.equal(normalizePhone('(55) 99999-9999'), '5555999999999');
  assert.throws(() => normalizePhone('123'));
});
test('endpoint HTTPS e destinatário administrativo vêm da configuração', () => {
  assert.deepEqual(configValues(config), { endpoint: 'https://api.exemplo.com/message/sendText/Manos%20Barbearia', number: '5511999999999', apiKey: 'test-key' });
  assert.equal(configValues({ ...config, baseUrl: 'http://localhost:8085' }).endpoint, 'http://localhost:8085/message/sendText/Manos%20Barbearia');
  assert.throws(() => configValues({ ...config, baseUrl: 'http://api.exemplo.com' }));
  assert.throws(() => configValues({ ...config, baseUrl: 'https://usuario:senha@api.exemplo.com' }));
  assert.throws(() => configValues({ ...config, apiKey: '' }));
});
test('mensagem descreve reserva em vez de anunciar cadastro de serviço', () => {
  const text = messageFor('reserva-1', { customerName: 'João\n*Teste*', customerPhone: '11988888888', day: '2030-01-07', minute: 615, items: [{ nome: 'Corte' }, { nome: 'Barba' }], total: 65, duration: 50 });
  for (const fragment of ['Novo agendamento confirmado', 'João  Teste', '07/01/2030', '10:15 (Brasília)', 'Corte', 'Barba', '65,00', '50 minutos', 'reserva-1']) assert(text.includes(fragment));
  assert(!text.includes('Novo Serviço Disponível'));
});
