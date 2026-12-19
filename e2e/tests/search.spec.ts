import { expect, test } from '../fixtures.ts';

test('the search finds a page and opens it', async ({ page, ui: { home, doc, search } }) => {
  await home.goto();
  await search.open();
  await search.search('sales portal');
  await search.results.first().click();
  await expect(page).toHaveURL(/\/custom-charts\/sales-portal/);
  await expect(doc.title).toContainText('Sales Portal');
});

test('a word that no page has finds nothing', async ({ page, ui: { home, search } }) => {
  await home.goto();
  await search.open();
  await search.search('zzqxjv');
  await expect(page.getByText(/No results/)).toBeVisible();
  await expect(search.results).toHaveCount(0);
});
