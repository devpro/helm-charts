import type { Locator, Page } from '@playwright/test';
import { SitePage } from './SitePage.ts';

/** A documentation page, with the sidebar and the content. */
export class DocPage extends SitePage {
  readonly sidebar: Locator;
  readonly codeGroup: Locator;
  readonly code: Locator;

  constructor(page: Page) {
    super(page);
    this.sidebar = page.getByRole('navigation', { name: 'Sidebar Navigation' });
    this.codeGroup = page.locator('.vp-code-group').first();
    // finds the block on display, because the others stay in the page
    this.code = this.codeGroup.locator('pre').filter({ visible: true });
  }

  async openFromSidebar(title: string): Promise<void> {
    await this.sidebar.getByRole('link', { name: title, exact: true }).click();
  }

  async openTab(title: string): Promise<void> {
    await this.codeGroup.getByText(title, { exact: true }).click();
  }
}
