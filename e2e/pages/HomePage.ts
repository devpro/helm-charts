import { SitePage } from './SitePage.ts';

/** The home page, with its link to the first guide. */
export class HomePage extends SitePage {
  async openGettingStarted(): Promise<void> {
    await this.page.getByRole('link', { name: 'Getting started' }).click();
  }
}
