// Finds stutters: steers real rides without a frame rate cap and lists every long frame with what happened then.
// Usage: node tools/web/smooth.mjs [url] [width] [height] [seconds per ride] [rides] [capped] [pixel ratio] [CPU slowdown]
// A phone: node tools/web/smooth.mjs http://localhost:8060 412 915 12 1 capped 2.625 4. Use '' for an uncapped ride.
import { chromium } from 'playwright';
const [url = 'http://localhost:8060', width = 1920, height = 1080, seconds = 22, rides = 2, capped = '', ratio = 1, slowdown = 1] = process.argv.slice(2);
const args = ['--use-angle=gl-egl', '--enable-gpu', '--ignore-gpu-blocklist'];
if (!capped) args.push('--disable-frame-rate-limit', '--disable-gpu-vsync');
const browser = await chromium.launch({ channel: 'chrome', headless: true, args });
const page = await browser.newPage({ viewport: { width: +width, height: +height }, deviceScaleFactor: +ratio });
if (+slowdown > 1) await (await page.context().newCDPSession(page)).send('Emulation.setCPUThrottlingRate', { rate: +slowdown });
await page.addInitScript(() => {
  const frames = window.__frames = [], notes = window.__notes = [];
  const real = window.requestAnimationFrame.bind(window);
  // One entry per picture. The pacer's own loop also asks for every picture, so calls with the same time are joined.
  let last = 0, shown = -1;
  window.requestAnimationFrame = (call) => real((now) => {
    const start = performance.now();
    call(now);
    const cost = performance.now() - start;
    if (now === shown) { frames.at(-1)[2] += cost; return; }
    shown = now;
    frames.push([start, start - last, cost]);
    last = start;
  });
  const log = console.log.bind(console);
  console.log = (...a) => { const t = String(a[0]); if (t.startsWith('TRACE ') && !/^TRACE (state|near)/.test(t)) notes.push([performance.now(), t.slice(6, 60)]); log(...a); };
});
let state = {}, home = 0, done = 0;
page.on('console', (m) => {
  const t = m.text();
  if (t.startsWith('TRACE state')) state = Object.fromEntries([...t.matchAll(/(\w+)=(-?[\d.]+)/g)].map((x) => [x[1], +x[2]]));
  if (t.startsWith('TRACE home')) home++;
  if (t.startsWith('TRACE finished')) done++;
});
const wait = (ms) => page.waitForTimeout(ms);
await page.goto(url.includes('?') ? url : `${url}/?trace`);
while (!home) await wait(50);
await wait(1500);
// A cold start still prepares shaders for a while. Wait for a second of steady pictures, as a player would.
for (let i = 0; i < 100 && !(await page.evaluate(() => window.__frames.length > 60 && window.__frames.slice(-45).every((f) => f[1] < 45))); i++) await wait(100);
console.log(await page.evaluate(() => { const gl = document.createElement('canvas').getContext('webgl2'); return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL); }));
console.log(`screen rate seen by the game: ${await page.evaluate(() => window.pacer?.rate())} Hz`);
for (let ride = 1; ride <= +rides; ride++) {
  const before = done, from = await page.evaluate(() => performance.now());
  await page.keyboard.press('Space');
  let held = '', flip = 0;
  for (const end = Date.now() + seconds * 1000; Date.now() < end && done === before;) {
    const off = (state.path ?? 0) - (state.x ?? 0);
    const want = off > 1.2 ? 'ArrowRight' : off < -1.2 ? 'ArrowLeft' : '';
    if (want !== held) { if (held) await page.keyboard.up(held); if (want) await page.keyboard.down(want); held = want; }
    if (++flip % 12 === 0) await page.keyboard.press(flip % 24 ? 'ArrowUp' : 'ArrowDown');
    await wait(40);
  }
  const { frames, notes } = await page.evaluate((t) => ({ frames: window.__frames.filter((f) => f[0] > t + 60), notes: window.__notes.filter((n) => n[0] > t - 3000) }), from);
  const at = (list, part) => [...list].sort((a, b) => a - b)[Math.floor((list.length - 1) * part)].toFixed(1);
  const gaps = frames.map((f) => f[1]), cost = frames.map((f) => f[2]);
  const total = (frames.at(-1)[0] - frames[0][0]) / 1000;
  console.log(`ride ${ride}: ${total.toFixed(1)} s, ${Math.round(state.d)} m, ${(frames.length / total).toFixed(0)} fps`);
  console.log(`  frame ms: middle ${at(gaps, 0.5)}, p95 ${at(gaps, 0.95)}, p99 ${at(gaps, 0.99)}, worst ${at(gaps, 1)}   script ms: middle ${at(cost, 0.5)}, p99 ${at(cost, 0.99)}, worst ${at(cost, 1)}`);
  for (const n of notes.filter((n) => n[1].startsWith('picture'))) console.log(`  ${((n[0] - from) / 1000).toFixed(1)} s: ${n[1]}`);
  const long = frames.filter((f) => f[1] > 20);
  console.log(`  ${long.length} frames over 20 ms, ${gaps.filter((g) => g > 6.94).length} of ${gaps.length} over 6.9 ms (144 Hz)`);
  for (const f of long.sort((a, b) => b[1] - a[1]).slice(0, 10)) {
    const near = notes.filter((n) => n[0] > f[0] - f[1] - 120 && n[0] < f[0] + 60).map((n) => n[1].slice(0, 28));
    console.log(`    at ${((f[0] - from) / 1000).toFixed(2)} s: ${f[1].toFixed(0)} ms (script ${f[2].toFixed(0)}) ${near.join(' | ')}`);
  }
  if (held) await page.keyboard.up(held);
  if (ride < +rides) {
    if (done === before) { await page.keyboard.down('ArrowRight'); while (done === before) await wait(50); await page.keyboard.up('ArrowRight'); }
    const h = home; await wait(3300); await page.keyboard.press('Space'); while (home === h) await wait(50); await wait(900); state = {};
  }
}
await browser.close();
