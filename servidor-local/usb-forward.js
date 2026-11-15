const { execFile } = require('node:child_process');
const { promisify } = require('node:util');
const { existsSync } = require('node:fs');
const { homedir } = require('node:os');
const path = require('node:path');
function adbPath(env) {
  if (env.ADB_PATH) return env.ADB_PATH;
  const sdk = env.ANDROID_HOME || env.ANDROID_SDK_ROOT || path.join(homedir(), 'Android', 'Sdk');
  const binary = path.join(sdk, 'platform-tools', process.platform === 'win32' ? 'adb.exe' : 'adb');
  return existsSync(binary) ? binary : 'adb';
}
function startUsbForward({ port = 3030, env = process.env, execute = promisify(execFile), log = console.log, interval = 3000 } = {}) {
  let stopped = false, running = false, timer, lastMessage;
  const report = message => { if (message !== lastMessage) log(message); lastMessage = message; };
  const call = args => execute(adbPath(env), args, { timeout: 5000, maxBuffer: 65536 });
  async function run() {
    if (stopped || running || env.USB_FORWARD_ENABLED === 'false') return;
    running = true;
    try {
      const { stdout } = await call(['devices']);
      const devices = stdout.split(/\r?\n/).map(line => line.trim().split(/\s+/));
      const authorized = devices.filter(([, state]) => state === 'device');
      if (!authorized.length) report(devices.some(([, state]) => state === 'unauthorized')
        ? 'USB: desbloqueie o celular e autorize a depuração USB.'
        : 'USB: aguardando celular com depuração USB ativada.');
      for (const [serial] of authorized) {
        if (stopped) break;
        try {
          const result = await call(['-s', serial, 'reverse', '--list']);
          const mapped = result.stdout.split(/\r?\n/).some(line => {
            const columns = line.trim().split(/\s+/);
            return columns.at(-2) === 'tcp:3030' && columns.at(-1) === `tcp:${port}`;
          });
          if (!mapped && !stopped) await call(['-s', serial, 'reverse', 'tcp:3030', `tcp:${port}`]);
          report(`USB: agenda conectada ao celular ${serial} pela porta 3030.`);
        } catch (_) { report(`USB: conexão com ${serial} interrompida; tentando novamente automaticamente.`); }
      }
    } catch (error) {
      report(error.code === 'ENOENT'
        ? 'USB: ADB não encontrado. Configure ADB_PATH no .env com o caminho do adb.'
        : 'USB: ADB indisponível; nova tentativa automática em alguns segundos.');
    } finally { running = false; }
  }
  async function tick() {
    await run();
    if (!stopped) { timer = setTimeout(tick, interval); timer.unref(); }
  }
  if (env.USB_FORWARD_ENABLED !== 'false') void tick();
  return { run, stop() { stopped = true; clearTimeout(timer); } };
}
module.exports = { startUsbForward, adbPath };
