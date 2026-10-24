const { initializeApp, getApps, applicationDefault } = require('firebase-admin/app');
if (!getApps().length) {
  const emulator = !!process.env.FIRESTORE_EMULATOR_HOST;
  initializeApp({ projectId: process.env.GOOGLE_CLOUD_PROJECT || process.env.GCLOUD_PROJECT || 'manosbarbearia',
    ...(emulator ? {} : { credential: applicationDefault() }) });
}
