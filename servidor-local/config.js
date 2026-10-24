const fs = require('node:fs');
const path = require('node:path');
const { parseEnv } = require('node:util');
function loadConfig(env = process.env) {
  const dockerEnvPath = path.resolve(__dirname, '../evolution-api/.env');
  const dockerEnv = fs.existsSync(dockerEnvPath) ? parseEnv(fs.readFileSync(dockerEnvPath, 'utf8')) : {};
  return { port: Number(env.PORT || 3030), host: env.HOST || '127.0.0.1', whatsapp: {
    baseUrl: env.EVOLUTION_API_URL || 'http://127.0.0.1:8085',
    instance: env.EVOLUTION_INSTANCE || 'ManosBarbearia',
    adminPhone: env.ADMIN_WHATSAPP || '5517996392288',
    apiKey: env.EVOLUTION_API_KEY || dockerEnv.AUTHENTICATION_API_KEY || '',
  } };
}
module.exports = { loadConfig };
