import type { Locator, Page } from '@playwright/test';

/** The local search, which opens over any page. */
export class SearchBox {
  readonly page: Page;
  readonly input: Locator;
  readonly results: Locator;

  constructor(page: Page) {
    this.page = page;
    this.input = page.getByRole('searchbox');
    this.results = page.getByRole('listbox').getByRole('option');
  }

  async open(): Promise<void> {
    await this.page.getByRole('button', { name: 'Search' }).first().click();
  }

  async search(text: string): Promise<void> {
    await this.input.fill(text);
  }
}
