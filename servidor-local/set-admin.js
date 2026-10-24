// Executar em ambiente confiável com Application Default Credentials de administrador.
require('./firebase');
const { getAuth } = require('firebase-admin/auth');
const uid = process.argv[2];
if (!uid || process.argv.length !== 3) {
  console.error('Uso: npm run admin -- UID_DO_ADMIN_EXISTENTE');
  process.exit(1);
}
(async () => {
  const auth = getAuth();
  const user = await auth.getUser(uid);
  await auth.setCustomUserClaims(uid, { ...user.customClaims, admin: true });
  console.log('Permissão atribuída à conta existente. Saia e entre novamente no app.');
})().catch(error => { console.error(error.message); process.exitCode = 1; });
