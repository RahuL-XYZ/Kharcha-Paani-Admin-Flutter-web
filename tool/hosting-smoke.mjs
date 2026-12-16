import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import { test } from 'node:test';
import { chromium } from 'playwright-core';
import { signInButton, submitCredentials } from './portal-browser.mjs';

test('Firebase Hosting serves the release and opens a protected route', { timeout: 120_000 }, async (t) => {
  const project = process.env.FIREBASE_DEPLOY_PROJECT_ID?.trim();
  const target = process.env.PORTAL_DEPLOY_ENV;
  const origin = `https://${project}.web.app`;
  const route = '/dashboard';
  assert(project && !project.startsWith('demo-'), 'Expected the deployed Firebase project ID');
  assert(['staging', 'production'].includes(target), 'Expected a release environment');

  const bundle = 'build/web';
  const entry = (await readdir(bundle)).find(name => /^main\.dart\.[a-f0-9]{8}\.js$/.test(name));
  assert(entry, 'Expected a content-hashed Flutter entrypoint');
  const response = await fetch(`${origin}/${entry}`);
  assert(response.ok, `Flutter entrypoint returned HTTP ${response.status}`);
  assert.match(response.headers.get('content-type') ?? '', /javascript/);
  assert(
    Buffer.from(await response.arrayBuffer()).equals(await readFile(`${bundle}/${entry}`)),
    'The hosted Flutter entrypoint differs from the release bundle',
  );

  const browser = await chromium.launch({
    executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE || undefined,
  });
  t.after(() => browser.close());
  const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
  page.setDefaultTimeout(30_000);
  const navigation = await page.goto(`${origin}${route}`);
  assert(navigation?.ok(), 'Hosting must serve the Flutter shell at a direct route');

  const enableAccessibility = page.getByRole('button', { name: 'Enable accessibility' });
  await enableAccessibility.or(signInButton(page)).first().waitFor({ state: 'attached' });
  if (await enableAccessibility.count()) {
    // Flutter places the desktop accessibility control outside the viewport.
    await enableAccessibility.dispatchEvent('click');
  }
  await signInButton(page).waitFor();
  assert(await signInButton(page).isEnabled(), 'Firebase sign-in must be configured');
  const location = new URL(page.url());
  assert.equal(location.pathname, '/login');
  assert.equal(location.searchParams.get('next'), route);

  if (target === 'staging') {
    const { STAGING_SMOKE_EMAIL: email, STAGING_SMOKE_PASSWORD: password } = process.env;
    assert(email && password, 'Expected staging smoke test credentials');
    await submitCredentials(page, email, password);
    await page.waitForURL(`${origin}${route}`);
    await page.getByText('Recent Expense Trends', { exact: true }).first().waitFor();
  }
});
