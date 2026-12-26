// Opens the served build in Chrome, waits for BOOT_OK, reports errors and transfer size, saves a screenshot.
// Usage: node tools/web/smoke.mjs <url> <screenshot.png>
import { chromium } from 'playwright';

const [url = 'http://localhost:8060', shot = 'web.png'] = process.argv.slice(2);
const browser = await chromium.launch({ channel: 'chrome', headless: true });
const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
const errors = [];
let bytes = 0;
const cdp = await page.context().newCDPSession(page);
await cdp.send('Network.enable');
cdp.on('Network.loadingFinished', (e) => { bytes += e.encodedDataLength; });
page.on('pageerror', (e) => errors.push(`pageerror: ${e.message}`));
page.on('requestfailed', (r) => errors.push(`requestfailed: ${r.url()}`));
const booted = new Promise((resolve) => page.on('console', (m) => {
  if (m.type() === 'error') errors.push(m.text());
  if (m.text().includes('BOOT_OK')) resolve(m.text());
}));
const start = Date.now();
await page.goto(url);
const line = await Promise.race([booted, new Promise((r) => setTimeout(() => r(null), 45000))]);
await page.waitForTimeout(1000);
await page.screenshot({ path: shot });
await browser.close();
console.log(JSON.stringify({ booted: line, ms: Date.now() - start, transferredMB: +(bytes / 1e6).toFixed(2), errors }, null, 2));
process.exit(line && errors.length === 0 ? 0 : 1);
