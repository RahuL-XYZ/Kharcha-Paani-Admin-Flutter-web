import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { createReadStream } from 'node:fs';
import { stat } from 'node:fs/promises';
import { createServer } from 'node:http';
import { extname, resolve, sep } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright-core';

const project = 'demo-kharcha-paani';
const authHost = '127.0.0.1:9099';
const firestoreHost = '127.0.0.1:8080';
const auth = `http://${authHost}/identitytoolkit.googleapis.com/v1`;
const documents = `http://${firestoreHost}/v1/projects/${project}/databases/(default)/documents`;
const password = randomBytes(24).toString('base64url');
const webRoot = fileURLToPath(new URL('../.dart_tool/emulator-web', import.meta.url));
const timestampValue = '2026-01-30T12:00:00Z';

async function request(url, body, token, method = 'POST') {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;
  return fetch(url, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
}

async function json(result) {
  const response = await result;
  const data = await response.json();
  assert(response.ok, `HTTP ${response.status}: ${data.error?.message}`);
  return data;
}

function firestoreValue(value) {
  if (typeof value === 'string') return { stringValue: value };
  if (typeof value === 'boolean') return { booleanValue: value };
  if (Number.isInteger(value)) return { integerValue: String(value) };
  if (typeof value === 'number') return { doubleValue: value };
  if (Array.isArray(value)) return { arrayValue: { values: value.map(firestoreValue) } };
  return value;
}

function document(path, fields) {
  return {
    update: {
      name: `projects/${project}/databases/(default)/documents/${path}`,
      fields: Object.fromEntries(Object.entries(fields).map(([key, value]) => [key, firestoreValue(value)])),
    },
  };
}

async function createAccount(email, isAdmin) {
  const account = await json(request(`${auth}/accounts:signUp?key=demo-key`, {
    email, password, returnSecureToken: true,
  }));
  if (isAdmin) {
    await json(request(`${auth}/projects/${project}/accounts:update`, {
      localId: account.localId, customAttributes: JSON.stringify({ admin: true }),
    }, 'owner'));
  }
  return json(request(`${auth}/accounts:signInWithPassword?key=demo-key`, {
    email, password, returnSecureToken: true,
  }));
}

async function seed() {
  assert.equal(process.env.FIRESTORE_EMULATOR_HOST, firestoreHost);
  assert.equal(process.env.FIREBASE_AUTH_EMULATOR_HOST, authHost);
  const [admin, member] = await Promise.all([
    createAccount('admin@example.test', true),
    createAccount('member@example.test', false),
  ]);
  const writes = [
    document(`users/${admin.localId}`, { name: 'Demo Admin', email: admin.email, isAdmin: true, createdAt: { timestampValue } }),
    document(`users/${member.localId}`, { name: 'Demo Member', email: member.email, isAdmin: true, createdAt: { timestampValue } }),
    document('households/green-flat', {
      name: 'Green Flat', category: 'Housing', inviteCode: 'DEMO12', memberIds: [admin.localId],
      memberCount: 1, createdAt: { timestampValue }, isActive: false,
    }),
    document('households/blue-flat', {
      name: 'Blue Flat', category: 'Family', inviteCode: 'DEMO34', memberIds: [admin.localId],
      memberCount: 1, createdAt: { timestampValue }, isActive: false,
    }),
    document(`households/green-flat/members/${admin.localId}`, { name: 'Demo Admin', role: 'owner' }),
    document('households/green-flat/settlements/s1', {
      amount: 35, fromUser: 'payer', toUser: admin.localId, createdAt: { timestampValue },
    }),
    document('households/green-flat/expenses/shared-id', {
      title: 'Market Run', amount: '700.50', category: 'Grocery', splitType: 'equal',
      paidBy: admin.localId, participants: [admin.localId, 'payer'], notes: 'Emulator receipt',
      createdAt: { timestampValue }, date: { timestampValue },
    }),
    document('households/blue-flat/expenses/shared-id', {
      title: 'Blue Flat Purchase', amount: 200, category: 'Bills', createdAt: { timestampValue },
    }),
  ];
  for (let i = 0; i < 15; i++) {
    const stamp = { timestampValue: new Date(Date.UTC(2026, 0, i + 1)).toISOString() };
    writes.push(document(`households/green-flat/expenses/demo-${i}`, {
      title: `Demo expense ${i}`, amount: 1, category: 'Other', createdAt: stamp, date: stamp,
    }));
  }
  await json(request(`${documents}:commit`, { writes }, 'owner'));
  return { admin, member };
}

async function verifyRules({ admin, member }) {
  const query = {
    structuredQuery: { from: [{ collectionId: 'expenses', allDescendants: true }], limit: 1 },
  };
  assert((await json(request(`${documents}:runQuery`, query, admin.idToken)))[0].document);
  for (const token of [member.idToken, undefined]) {
    const denied = await request(`${documents}:runQuery`, query, token);
    assert.equal(denied.status, 403);
  }
  const allowed = await request(`${documents}/households/green-flat`, undefined, admin.idToken, 'GET');
  assert.equal(allowed.status, 200);
  const denied = await request(`${documents}/households/green-flat`, undefined, member.idToken, 'GET');
  assert.equal(denied.status, 403);
}

const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.ttf': 'font/ttf', '.svg': 'image/svg+xml',
};

async function serveBundle() {
  assert((await stat(resolve(webRoot, 'main.dart.js'))).isFile());
  const server = createServer(async (req, res) => {
    const path = new URL(req.url, 'http://127.0.0.1').pathname;
    let file = resolve(webRoot, `.${path}`);
    if (!file.startsWith(webRoot + sep) && file !== webRoot) {
      res.writeHead(404).end();
      return;
    }
    if (!(await stat(file).catch(() => null))?.isFile()) file = resolve(webRoot, 'index.html');
    res.writeHead(200, { 'Content-Type': types[extname(file)] ?? 'application/octet-stream' });
    createReadStream(file).pipe(res);
  });
  await new Promise((done, fail) => {
    server.once('error', fail);
    server.listen(0, '127.0.0.1', done);
  });
  return { server, url: `http://127.0.0.1:${server.address().port}` };
}

function label(page, pattern) {
  return page.getByText(pattern, { exact: typeof pattern === 'string' }).first();
}

async function signIn(page, email) {
  // Use the same Firebase SDK instance as FlutterFire. Widget tests cover form
  // input and submission; this exercises the real browser session lifecycle.
  await page.evaluate(async ({ email, password, project, authHost }) => {
    const sdk = window.firebase_auth;
    const auth = sdk.getAuth();
    const emulator = auth.emulatorConfig;
    if (auth.app.options.projectId !== project || !emulator ||
        `${emulator.host}:${emulator.port}` !== authHost) {
      throw new Error('Expected the loopback Firebase Auth emulator');
    }
    await sdk.signInWithEmailAndPassword(auth, email, password);
  }, { email, password, project, authHost });
}

test('Flutter browser routes, authentication, pagination and Firestore rules', { timeout: 180_000 }, async (t) => {
  const accounts = await seed();
  await verifyRules(accounts);

  const { server, url } = await serveBundle();
  t.after(() => server.close());
  const browser = await chromium.launch({
    executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE || undefined,
  });
  t.after(() => browser.close());
  const page = await browser.newPage({ viewport: { width: 1360, height: 900 } });
  page.setDefaultTimeout(20_000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));

  try {
    await page.goto(`${url}/expenses/shared-id?householdId=green-flat`);
    await label(page, /Sign In as Admin/i).waitFor();
    await page.getByRole('button', { name: 'Sign In as Admin' }).click({ force: true });
    await label(page, /Please enter a valid email address/).waitFor();
    assert.equal(new URL(page.url()).searchParams.get('next'), '/expenses/shared-id?householdId=green-flat');
    await signIn(page, accounts.admin.email);
    await label(page, /Market Run/).waitFor();
    assert.match(page.url(), /\/expenses\/shared-id\?householdId=green-flat$/);
    await label(page, /Notes/).waitFor();
    await label(page, /₹700\.50/).waitFor();

    await page.reload();
    await label(page, /Market Run/).waitFor();

    await label(page, /^Dashboard$/).click({ force: true });
    await label(page, /Recent Expense Trends/).waitFor();
    await page.goBack();
    await label(page, /Market Run/).waitFor();
    await page.goForward();
    await label(page, /Recent Expense Trends/).waitFor();

    await label(page, /^Expenses$/).click({ force: true });
    const blue = page.getByRole('row', { name: /Blue Flat Purchase/ });
    const market = page.getByRole('row', { name: /Market Run/ });
    await blue.waitFor();
    const search = page.getByRole('textbox', { name: /^Search/ });
    await search.click({ force: true });
    await page.keyboard.insertText('blue flat');
    await market.waitFor({ state: 'hidden' });
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.press('Backspace');
    const allCategories = page.getByRole('button', { name: 'Category: All' });
    await allCategories.click({ force: true });
    await page.getByRole('menuitem', { name: 'Grocery' }).click({ force: true });
    await blue.waitFor({ state: 'hidden' });
    await market.waitFor();
    await page.getByRole('button', { name: 'Grocery', exact: true }).click({ force: true });
    await page.getByRole('menuitem', { name: 'Category: All' }).click({ force: true });
    await page.mouse.move(1010, 730);
    await page.mouse.wheel(0, 1100);
    await label(page, /Page 1/).waitFor();
    await label(page, /^Next$/).click({ force: true });
    await label(page, /Page 2/).waitFor();
    await label(page, /^Previous$/).click({ force: true });
    await label(page, /^Next$/).waitFor();
    await page.mouse.wheel(0, -1100);
    await blue.waitFor();

    await page.setViewportSize({ width: 820, height: 900 });
    await label(page, /^Groups$/).waitFor();
    await page.setViewportSize({ width: 390, height: 844 });
    await label(page, 'Open navigation menu').click({ force: true });
    await label(page, /^Groups$/).click({ force: true });
    await page.getByRole('cell', { name: /Green Flat/ }).click({ force: true });
    await label(page, /Household Expense Ledger/).waitFor();
    await page.getByRole('tab', { name: 'Members (1)' }).click({ force: true });
    await label(page, /Household Member Directory/).waitFor();
    await page.setViewportSize({ width: 500, height: 844 });
    await page.getByRole('tab', { name: 'Settlements (1)' }).click();
    await page.getByRole('tab', { name: 'Settlements (1)', selected: true }).waitFor();
    await page.getByRole('textbox', { name: /Payment of ₹35\.00/ }).waitFor();
    await label(page, 'Open navigation menu').click({ force: true });
    await page.getByRole('button', { name: 'Sign Out' }).click({ force: true });
    await label(page, /Sign In as Admin/).waitFor();
    await signIn(page, accounts.member.email);
    await page.waitForURL(/\/unauthorized\?/, { waitUntil: 'commit' });
    await page.getByRole('button', { name: 'Sign Out' }).waitFor();
    assert.match(await page.locator('body').ariaSnapshot(), /Administrator Access Required/);
    assert.deepEqual(errors, []);
  } catch (error) {
    await page.screenshot({
      path: fileURLToPath(new URL('../.dart_tool/browser-failure.png', import.meta.url)),
    });
    const accessibility = (await page.locator('body').ariaSnapshot()).slice(0, 2600);
    throw new Error(`Browser checkpoint at ${page.url()}\n${accessibility}\n${errors.join('\n')}`, { cause: error });
  }
});
