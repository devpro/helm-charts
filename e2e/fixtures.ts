import { test as base, expect, type Page } from '@playwright/test';
import { DocPage, HomePage, SearchBox } from './pages/index.ts';

/** Every page object, on one browser page. */
export function pagesOf(page: Page) {
  return {
    home: new HomePage(page),
    doc: new DocPage(page),
    search: new SearchBox(page),
  };
}

export type Pages = ReturnType<typeof pagesOf>;

export const test = base.extend<{ ui: Pages }>({
  // fails a test on a script error, because the page still shows its static HTML when its scripts are broken
  page: async ({ page }, use) => {
    const errors: string[] = [];
    page.on('pageerror', (error) => errors.push(error.message));
    page.on('console', (message) => {
      // leaves out the icon that the browser asks for by itself, because the site has none
      if (message.type() === 'error' && !message.location().url.endsWith('/favicon.ico')) errors.push(message.text());
    });
    await use(page);
    expect(errors).toEqual([]);
  },
  ui: async ({ page }, use) => {
    await use(pagesOf(page));
  },
});

export { expect };
