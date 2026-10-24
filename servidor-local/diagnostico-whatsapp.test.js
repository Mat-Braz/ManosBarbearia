const { test } = require('node:test');
const assert = require('node:assert/strict');
const { diagnose } = require('./diagnostico-whatsapp');
const { notifyAdmin } = require('./whatsapp');
const config = { baseUrl: 'http://127.0.0.1:8085', instance: 'ManosBarbearia', adminPhone: '5517996392288', apiKey: 'CHAVE_NAO_DEVE_APARECER' };
function memoryDb() {
  const values = new Map();
  const doc = id => ({ id, get: async () => ({ data: () => values.get(id) }), update: async data => values.set(id, {...values.get(id),...data}) });
  return { values, collection: () => ({ doc }), runTransaction: async work => work({
    get: async ref => ({ data: () => values.get(ref.id) }),
    set: (ref,data) => values.set(ref.id,data),
    update: (ref,data) => values.set(ref.id,{...values.get(ref.id),...data}),
  }) };
}
const booking = { status: 'confirmado', customerName: 'Cliente', customerPhone: '11999999999', day: '2030-01-07', minute: 600, items: [{nome:'Corte'}], duration: 30, total: 40 };
test('diagnóstico identifica instância desconectada e mesmo número sem enviar POST', async () => {
  const methods = [];
  const lines = await diagnose(config, async (url, options) => {
    methods.push(options.method);
    return { ok:true, json: async () => url.includes('connectionState') ? {instance:{state:'close'}} : [{name:'ManosBarbearia', ownerJid:'5517996392288@s.whatsapp.net', token:'TOKEN_SECRETO'}] };
  });
  assert.deepEqual(methods,['GET','GET']);
  assert(lines.some(line => line.includes('QR Code')));
  assert(lines.some(line => line.includes('próprio número')));
  assert(!lines.join().includes(config.apiKey));
  assert(!lines.join().includes('TOKEN_SECRETO'));
});
test('diagnóstico informa chave inválida e nomes disponíveis quando instância não existe', async () => {
  const invalidKey = await diagnose(config, async () => ({ok:false,status:401}));
  assert(invalidKey.some(line=>line.includes('Chave da Evolution API inválida')));
  const badInstance = await diagnose(config, async url => url.includes('connectionState') ? {ok:false,status:404} : {ok:true,json:async()=>[{name:'nome-real'}]});
  assert(badInstance.some(line=>line.includes('EVOLUTION_INSTANCE')));
  assert(badInstance.some(line=>line.includes('nome-real')));
});
test('falha HTTP grava motivo útil e preserva fila pendente sem expor corpo da API', async () => {
  const db = memoryDb();
  await assert.rejects(notifyAdmin({db,id:'reserva',booking,config,fetchImpl:async()=>({ok:false,status:401})}), /Chave da Evolution API inválida/);
  assert.equal(db.values.get('reserva').status,'pendente');
  assert.equal(db.values.get('reserva').lastErrorCode,'HTTP_401');
  assert(!db.values.get('reserva').lastError.includes(config.apiKey));
});
test('resposta HTTP 200 com erro não é marcada como enviada; pode ser tentada novamente', async () => {
  const db = memoryDb();
  await assert.rejects(notifyAdmin({db,id:'reserva',booking,config,fetchImpl:async()=>({ok:true,status:200,json:async()=>({error:true,message:'segredo'})})}), /retornou falha/);
  assert.equal(db.values.get('reserva').status,'pendente');
  assert.equal(db.values.get('reserva').lastErrorCode,'API_REJECTED');
  await notifyAdmin({db,id:'reserva',booking,config,fetchImpl:async()=>({ok:true,status:201,json:async()=>({key:{id:'mensagem'},status:'PENDING'})})});
  assert.equal(db.values.get('reserva').status,'enviado');
  assert.equal(db.values.get('reserva').lastErrorCode,null);
});
