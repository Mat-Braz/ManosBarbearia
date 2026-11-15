const { ApiError } = require('./errors');
function validatePayment(payment) {
  if (!payment || payment.simulated !== true || !['pix', 'cartao'].includes(payment.method)) {
    throw new ApiError('failed-precondition', 'Conclua a simulação de pagamento com Pix ou cartão de teste. Nenhuma cobrança real é aceita.');
  }
  return payment.method;
}
function simulatedReceipt(method, amount, appointmentId) {
  return { simulated: true, method, status: 'aprovado', amount,
    reference: `SIM-${appointmentId}` };
}
module.exports = { validatePayment, simulatedReceipt };
