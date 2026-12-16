export function signInButton(page) {
  return page.getByRole('button', { name: 'Sign In as Admin' });
}

export async function submitCredentials(page, email, password) {
  const fields = [
    [page.getByLabel(/^Email Address\b/), email],
    [page.getByLabel(/^Password\b/), password],
  ];
  for (const [field, value] of fields) {
    await field.click({ force: true });
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText(value);
  }
  await signInButton(page).click({ force: true });
}
