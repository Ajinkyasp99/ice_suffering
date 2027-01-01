// Writes the shapes and the painted sheet of the aeroplane. Usage: node tools/plane/bake.mjs <output folder>
// Called by tools/bake_plane.sh. Needs Chrome, which paints the pictures.
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { models, SHEET } from './shapes.mjs';
const { chromium } = createRequire(new URL('../web/package.json', import.meta.url))('playwright');
const here = path.dirname(new URL(import.meta.url).pathname), out = process.argv[2];

for (const [name, shape] of Object.entries(models())) fs.writeFileSync(path.join(out, name + '.json'), JSON.stringify(shape));

const browser = await chromium.launch({ channel: 'chrome', headless: true });
try {
  const page = await browser.newPage(), font = fs.readFileSync(path.join(here, '../../ui/fonts/Fredoka.ttf')).toString('base64');
  await page.setContent(`<style>@font-face { font-family: Fredoka; font-weight: 300 700; src: url(data:font/ttf;base64,${font}); }</style>`);
  await page.addScriptTag({ path: path.join(here, 'pictures.js') });
  const found = await page.evaluate(() => window.pictures());
  const sheet = Buffer.alloc(SHEET.wide * SHEET.high * 4, 255);
  for (let i = 3; i < sheet.length; i += 4) sheet[i] = 128;
  for (const [name, { w, h, data }] of Object.entries(found)) {
    const [x, y, wide, high] = SHEET[name], from = Buffer.from(data, 'base64');
    if (w !== wide || h !== high) throw new Error(`${name} is ${w} x ${h}`);
    for (let row = 0; row < h; row++) from.copy(sheet, ((y + row) * SHEET.wide + x) * 4, row * w * 4, (row + 1) * w * 4);
  }
  fs.writeFileSync(path.join(out, 'sheet.raw'), sheet);
} finally { await browser.close(); }
