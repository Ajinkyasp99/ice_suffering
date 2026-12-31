// Draws icons/*.png again from icon.svg and tools/icons/*.svg. Run after a change to one of them.
// Usage: node tools/icons/bake.mjs. Needs the packages of tools/web (npm ci) and Chrome.
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.join(here, '../..');
const { chromium } = createRequire(path.join(root, 'tools/web/package.json'))('playwright');
// Old phones show android_main as it is, so it brings its own round corners.
const icons = [
  ['tools/icons/favicon.svg', 'favicon', 96, 0],
  ['icon.svg', 'android_main', 192, 42],
  ['tools/icons/android_front.svg', 'android_front', 432, 0],
  ['tools/icons/android_back.svg', 'android_back', 432, 0],
  ['tools/icons/android_mono.svg', 'android_mono', 432, 0],
];
const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage();
for (const [from, name, size, corner] of icons) {
  const art = fs.readFileSync(path.join(root, from)).toString('base64');
  await page.setViewportSize({ width: size, height: size });
  await page.setContent(`<style>body{margin:0}img{display:block;width:${size}px;height:${size}px;border-radius:${corner}px}</style><img src="data:image/svg+xml;base64,${art}">`);
  await page.evaluate(() => document.querySelector('img').decode());
  await page.screenshot({ path: path.join(root, 'icons', `${name}.png`), omitBackground: true });
}
await browser.close();
