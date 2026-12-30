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

// The engine draws every picture into a hidden buffer, copies it to the page, and asks the graphics card two questions
// for that, which stops the processor until they are answered. The browser then copies it once more. This game draws
// each picture whole and in one go, so it can draw straight to the page.
const engine = path.join(path.dirname(file), 'index.js');
const script = fs.readFileSync(engine, 'utf8');
const hidden = 'if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer){contextAttributes.renderViaOffscreenBackBuffer=true}';
const direct = 'contextAttributes.renderViaOffscreenBackBuffer=false;';
if (script.includes(hidden)) fs.writeFileSync(engine, script.replace(hidden, direct));
else if (!script.includes(direct)) { console.error('The engine sets up its canvas in a new way: check tools/web/fresh.mjs'); process.exit(1); }

// The frame pacer has to run before the engine asks for its first frame.
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const page = path.join(path.dirname(file), 'index.html');
const html = fs.readFileSync(page, 'utf8');
if (!html.includes('</title>')) throw new Error(`No title in ${page}`);
const pacer = fs.readFileSync(path.join(path.dirname(fileURLToPath(import.meta.url)), 'pacer.js'), 'utf8');
if (!html.includes('window.pacer')) fs.writeFileSync(page, html.replace('</title>', `</title>\n<script>\n${pacer}</script>`));

// For every sound that plays, the engine tells the game about 345 times a second how far it is. With the music and
// the wind that is thousands of messages, which made slow phones stutter. The game only needs a rough place, so
// they are added up and sent about 10 times a second.
const reporter = path.join(path.dirname(file), 'index.audio.position.worklet.js');
if (fs.existsSync(reporter)) {
  const before = fs.readFileSync(reporter, 'utf8');
  const each = "this.port.postMessage([parameters['id'][0], size]);";
  const joined = `const id = parameters['id'][0];
				if (this.id !== id) { this.id = id; this.sum = 0; this.blocks = 0; }
				this.sum += size;
				if (++this.blocks >= 32) { this.port.postMessage([id, this.sum]); this.sum = 0; this.blocks = 0; }`;
  if (before.includes(each)) fs.writeFileSync(reporter, before.replace(each, joined));
  else if (!before.includes('this.blocks')) { console.error('The engine reports sound positions in a new way: check tools/web/fresh.mjs'); process.exit(1); }
}
