const { test } = require('node:test');
const assert = require('node:assert/strict');
const { validatePayment, simulatedReceipt } = require('./payment');
test('aceita somente métodos de demonstração explicitamente simulados', () => {
  for (const method of ['pix', 'cartao']) assert.equal(validatePayment({ method, simulated: true }), method);
  for (const payment of [null, {}, {method:'pix',simulated:false}, {method:'boleto',simulated:true}]) assert.throws(() => validatePayment(payment), /Conclua a simulação/);
});
test('comprovante não copia dados financeiros recebidos e usa valor calculado no servidor', () => {
  const input = { method:'cartao', simulated:true, amount:1, status:'recusado', cardNumber:'dados-nao-armazenados' };
  const receipt = simulatedReceipt(validatePayment(input), 65, 'reserva');
  assert.deepEqual(receipt, { simulated:true, method:'cartao', status:'aprovado', amount:65, reference:'SIM-reserva' });
  assert(!('cardNumber' in receipt));
});
