// Measures frame times in Chrome on the real GPU. Usage: node tools/web/fps.mjs <url> [width] [height]
import { chromium } from 'playwright';
const url = process.argv[2] ?? 'http://localhost:8060';
const [width, height] = [Number(process.argv[3] ?? 1920), Number(process.argv[4] ?? 1080)];
const browser = await chromium.launch({ channel: 'chrome', headless: true, args: ['--use-angle=gl-egl', '--enable-gpu', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width, height } });
const booted = new Promise((r) => page.on('console', (m) => m.text().includes('BOOT_OK') && r()));
await page.goto(`${url}/?trace`);
await booted;
await page.waitForTimeout(2000);
await page.keyboard.press('Space');
const result = await page.evaluate(() => new Promise((resolve) => {
  const gl = document.createElement('canvas').getContext('webgl2');
  const info = gl.getExtension('WEBGL_debug_renderer_info');
  const times = []; let last = performance.now(); const start = last;
  const tick = (now) => {
    times.push(now - last); last = now;
    if (now - start < 15000) requestAnimationFrame(tick);
    else {
      times.sort((a, b) => a - b);
      resolve({ gpu: gl.getParameter(info.UNMASKED_RENDERER_WEBGL), frames: times.length,
        avgFps: +(1000 * times.length / 15000).toFixed(1), slow: times.filter((t) => t > 20).length, p99ms: +times[Math.floor(times.length * 0.99)].toFixed(1) });
    }
  };
  requestAnimationFrame(tick);
}));
await browser.close();
console.log(`${width}x${height}`, JSON.stringify(result));
