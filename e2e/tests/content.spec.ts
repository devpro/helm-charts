import { expect, test } from '../fixtures.ts';

test('a tab of a code group shows its own code', async ({ ui: { doc } }) => {
  await doc.goto('/custom-charts/rancher-cluster-templates');
  const first = await doc.code.innerText();
  await doc.openTab('Outscale');
  await expect(doc.code).toHaveCount(1);
  await expect(doc.code).not.toHaveText(first, { useInnerText: true });
});

test('the theme switches and stays on the next page', async ({ page, ui: { home, doc } }) => {
  await page.emulateMedia({ colorScheme: 'light' });
  await home.goto();
  expect(await home.isDark()).toBe(false);
  await home.themeSwitch.click();
  await expect.poll(() => home.isDark()).toBe(true);
  await doc.goto('/custom-charts/');
  expect(await doc.isDark()).toBe(true);
});
