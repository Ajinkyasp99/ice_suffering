// Makes a new web build replace the cached one by itself. Runs after every web export.
// Without this, Chrome keeps running the old version until every tab of the game has been closed.
import fs from 'node:fs';
const file = process.argv[2];
let text = fs.readFileSync(file, 'utf8');
const swap = (from, to) => { if (!text.includes(from)) throw new Error(`Not found in ${file}: ${from}`); text = text.replace(from, to); };
swap('cache.addAll(CACHED_FILES)));', 'cache.addAll(CACHED_FILES)).then(() => self.skipWaiting()));');
swap(`event.waitUntil(caches.keys().then(
		function (keys) {`, `event.waitUntil(caches.keys().then(
		function (keys) {
			self.isUpdate = keys.some((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME);`);
swap(`self.registration.navigationPreload.enable() : Promise.resolve();
	}));`, `self.registration.navigationPreload.enable() : Promise.resolve();
	}).then(() => self.clients.claim()).then(() => (self.isUpdate ? self.clients.matchAll({ type: 'window' }) : []))
		// Not awaited: a page can only load again once this worker is active.
		.then((all) => { all.forEach((c) => c.navigate(c.url)); }));`);
fs.writeFileSync(file, text);

// The frame pacer has to run before the engine asks for its first frame.
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const page = path.join(path.dirname(file), 'index.html');
const html = fs.readFileSync(page, 'utf8');
if (!html.includes('</title>')) throw new Error(`No title in ${page}`);
const pacer = fs.readFileSync(path.join(path.dirname(fileURLToPath(import.meta.url)), 'pacer.js'), 'utf8');
if (!html.includes('window.pacer')) fs.writeFileSync(page, html.replace('</title>', `</title>\n<script>\n${pacer}</script>`));
