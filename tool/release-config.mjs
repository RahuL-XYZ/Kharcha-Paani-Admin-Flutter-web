import { writeFile } from 'node:fs/promises';

const required = [
  'VITE_FIREBASE_API_KEY',
  'VITE_FIREBASE_APP_ID',
  'VITE_FIREBASE_AUTH_DOMAIN',
  'VITE_FIREBASE_MESSAGING_SENDER_ID',
  'VITE_FIREBASE_PROJECT_ID',
];
const optional = ['VITE_FIREBASE_STORAGE_BUCKET'];

const output = process.argv[2];
if (!output) throw new Error('Supply the output path for the Dart defines file.');

const project = process.env.FIREBASE_DEPLOY_PROJECT_ID?.trim();
if (!project || !/^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(project) || project.startsWith('demo-')) {
  throw new Error('Set FIREBASE_DEPLOY_PROJECT_ID to the target Firebase project ID.');
}

const values = Object.fromEntries(
  [...required, ...optional].map(key => [key, process.env[key]?.trim() ?? '']),
);
const missing = required.filter(key => !values[key]);
if (missing.length) throw new Error(`Missing Firebase web settings: ${missing.join(', ')}`);
if (values.VITE_FIREBASE_PROJECT_ID !== project) {
  throw new Error('VITE_FIREBASE_PROJECT_ID must match FIREBASE_DEPLOY_PROJECT_ID.');
}

await writeFile(output, JSON.stringify({ ...values, FIREBASE_EMULATORS: 'false' }), { flag: 'wx' });
