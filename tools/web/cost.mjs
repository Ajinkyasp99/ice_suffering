// Measures how long one picture takes from start until the graphics card is done, in a ride at the screen's own rate.
// Compares builds or sizes far better than frames per second do. An address with ?trace&picture=2 holds step 2 of core/quality.gd; without one, step 0 is held.
// Usage: node tools/web/cost.mjs <width> <height> <pixel ratio> <seconds> <url> [more urls]
import { chromium } from 'playwright';
const [width, height, ratio, seconds, ...urls] = process.argv.slice(2);
const browser = await chromium.launch({ channel: 'chrome', headless: true, args: ['--use-angle=gl-egl', '--enable-gpu', '--ignore-gpu-blocklist'] });
for (const url of urls) {
  const context = await browser.newContext({ viewport: { width: +width, height: +height }, deviceScaleFactor: +ratio });
  const page = await context.newPage();
  await page.addInitScript(() => {
    const made = HTMLCanvasElement.prototype.getContext, costs = window.__cost = [], pixel = new Uint8Array(4);
    let gl = null;
    HTMLCanvasElement.prototype.getContext = function (...a) {
      const c = made.apply(this, a);
      if (c && a[0] === 'webgl2' && !gl) gl = c;
      return c;
    };
    const real = window.requestAnimationFrame.bind(window);
    window.requestAnimationFrame = (call) => real((now) => {
      const start = performance.now();
      call(now);
      const script = performance.now() - start;
      if (!gl || script < 0.3) return;
      // Reading one pixel waits until the picture is really finished.
      gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
      costs.push([start, performance.now() - start, script]);
    });
  });
  let home = false, last = '';
  page.on('console', (m) => { const t = m.text(); if (t.startsWith('TRACE home')) home = true; if (t.startsWith('TRACE picture')) last = t.slice(6); });
  await page.goto(url.includes('?') ? url : `${url}/?trace&picture=0`);
  while (!home) await page.waitForTimeout(50);
  await page.waitForTimeout(1200);
  await page.keyboard.press('Space');
  await page.waitForTimeout(1000);
  const from = await page.evaluate(() => performance.now());
  await page.waitForTimeout(+seconds * 1000);
  const all = await page.evaluate((t) => window.__cost.filter((x) => x[0] > t), from);
  const at = (column, part) => { const list = all.map((x) => x[column]).sort((a, b) => a - b); return list.length ? list[Math.floor((list.length - 1) * part)].toFixed(1) : 'none'; };
  console.log(`${url} ${width}x${height}@${ratio}: picture ms middle ${at(1, 0.5)}, p95 ${at(1, 0.95)}; script alone ${at(2, 0.5)} (${all.length} pictures, ${last.trim()})`);
  await context.close();
}
await browser.close();
