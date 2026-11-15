const { test } = require('node:test');
const assert = require('node:assert/strict');
const { startUsbForward } = require('./usb-forward');
const flush = () => new Promise(resolve => setImmediate(resolve));
test('restaura mesma conexão após desconexão e usa porta do servidor', async () => {
  let connected = true, mapping = '', writes = 0;
  const usb = startUsbForward({ port: 4040, log() {}, execute: async (_, args) => {
    if (args[0] === 'devices') return { stdout: connected ? 'phone\tdevice\n' : '' };
    if (args.at(-1) === '--list') return { stdout: mapping };
    assert.deepEqual(args, ['-s', 'phone', 'reverse', 'tcp:3030', 'tcp:4040']);
    writes++; mapping = 'UsbFfs tcp:3030 tcp:4040'; return { stdout: '' };
  } });
  await flush(); await usb.run(); assert.equal(writes, 1);
  connected = false; mapping = ''; await usb.run();
  connected = true; await usb.run(); assert.equal(writes, 2); usb.stop();
});
test('ADB ausente avisa sem derrubar servidor ou repetir mensagem', async () => {
  const logs = [];
  const usb = startUsbForward({ log: m => logs.push(m), execute: async () => { throw Object.assign(Error(), { code: 'ENOENT' }); } });
  await flush(); await usb.run(); usb.stop(); assert.equal(logs.length, 1); assert.match(logs[0], /ADB não encontrado/);
});
test('não encaminha celular não autorizado', async () => {
  let calls = 0; const logs = [];
  const usb = startUsbForward({ log: m => logs.push(m), execute: async () => { calls++; return { stdout: 'phone\tunauthorized' }; } });
  await flush(); usb.stop(); assert.equal(calls, 1); assert.match(logs[0], /autorize/);
});
test('não sobrepõe verificações e permite desativar', async () => {
  let calls = 0, release;
  const disabled = startUsbForward({ env: { USB_FORWARD_ENABLED: 'false' }, execute: async () => { calls++; } });
  await disabled.run(); disabled.stop(); assert.equal(calls, 0);
  const usb = startUsbForward({ log() {}, execute: () => { calls++; return new Promise(resolve => { release = resolve; }); } });
  await usb.run(); assert.equal(calls, 1); usb.stop(); release({ stdout: '' }); await flush();
});
