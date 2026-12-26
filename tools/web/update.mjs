// Checks that a player with a cached copy gets a new version by reloading. Works on a copy of build/web.
// Usage: node tools/web/update.mjs <scratch folder>
import { chromium } from 'playwright';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
const dir = path.join(process.argv[2], 'site'), port = 8067;
fs.rmSync(dir, { recursive: true, force: true }); fs.cpSync('build/web', dir, { recursive: true });
const server = spawn('node', ['tools/web/serve.mjs', port, dir], { stdio: 'ignore' });
await new Promise((r) => setTimeout(r, 800));
const browser = await chromium.launch({ channel: 'chrome', headless: true, args: ['--use-angle=gl-egl', '--enable-gpu', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: 640, height: 360 } });
let homes = 0; page.on('console', (m) => { if (m.text().startsWith('TRACE home')) homes++; });
const until = async (test, ms) => { for (let t = 0; t < ms; t += 100) { try { if (await test()) return true; } catch { /* page is reloading */ } await new Promise((r) => setTimeout(r, 100)); } return false; };
await page.goto(`http://localhost:${port}/?trace`); await until(() => homes >= 1, 30000);
await until(() => page.evaluate(() => navigator.serviceWorker.controller !== null), 15000);
homes = 0; await page.reload(); const cached = await until(() => homes >= 1, 30000);
const sw = path.join(dir, 'index.service.worker.js'), html = path.join(dir, 'index.html');
fs.writeFileSync(sw, fs.readFileSync(sw, 'utf8').replace(/CACHE_VERSION = '[^']*'/, "CACHE_VERSION = 'test|2'"));
fs.writeFileSync(html, fs.readFileSync(html, 'utf8').replace(/<title>[^<]*/, '<title>NEW VERSION'));
await page.reload();
const updated = await until(async () => (await page.title()) === 'NEW VERSION', 30000);
console.log(cached ? 'PASS' : 'FAIL', 'runs again from the cached copy'); console.log(updated ? 'PASS' : 'FAIL', 'new version appears after one reload');
await browser.close(); server.kill(); fs.rmSync(dir, { recursive: true });
process.exit(cached && updated ? 0 : 1);
