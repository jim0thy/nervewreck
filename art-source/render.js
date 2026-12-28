// Turns the pages make.py wrote into pictures with clear backgrounds.
const { chromium } = require('playwright');
const jobs = JSON.parse(require('fs').readFileSync(process.argv[2]));
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const job of jobs) {
    await page.setViewportSize({ width: job.width, height: job.height });
    await page.goto(job.page);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: job.to, omitBackground: true });
  }
  await browser.close();
})();
