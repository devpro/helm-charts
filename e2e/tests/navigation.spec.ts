import { expect, test } from '../fixtures.ts';

const menu = [['Application guides', '/application-guides/'], ['Custom charts', '/custom-charts/']] as const;

test('the home page leads to the first guide', async ({ page, ui: { home, doc } }) => {
  await home.goto();
  await home.openGettingStarted();
  await expect(page).toHaveURL('/getting-started/');
  await expect(doc.title).toBeVisible();
});

for (const [title, path] of menu) {
  test(`the menu opens ${title}`, async ({ page, ui: { home, doc } }) => {
    await home.goto();
    await home.openFromMenu(title);
    await expect(page).toHaveURL(path);
    await expect(doc.title).toContainText(title, { ignoreCase: true });
  });
}

test('the sidebar opens a chart', async ({ page, ui: { doc } }) => {
  await doc.goto('/custom-charts/');
  await doc.openFromSidebar('Sales Portal');
  await expect(page).toHaveURL(/\/custom-charts\/sales-portal/);
  await expect(doc.title).toContainText('Sales Portal');
});
