import type { Locator, Page } from '@playwright/test';

/** What every page has: the navigation bar, the theme switch and the search. */
export class SitePage {
  readonly page: Page;
  readonly menu: Locator;
  readonly title: Locator;
  readonly themeSwitch: Locator;

  constructor(page: Page) {
    this.page = page;
    this.menu = page.getByRole('navigation', { name: 'Main Navigation' });
    this.title = page.getByRole('heading', { level: 1 });
    // selects the visible one, because the layout repeats the switch for narrow screens
    this.themeSwitch = page.getByRole('switch').filter({ visible: true });
  }

  async goto(path = '/'): Promise<void> {
    await this.page.goto(path);
  }

  async openFromMenu(title: string): Promise<void> {
    await this.menu.getByRole('link', { name: title, exact: true }).click();
  }

  async isDark(): Promise<boolean> {
    return this.page.locator('html').evaluate((html) => html.classList.contains('dark'));
  }
}
