// Plays the web build in Chrome: start, steer, hop, pause, finish, buy an upgrade, reload, check the save.
// Space on the results goes straight on to the next ride.
// Usage: node tools/web/slope.mjs <url> <output folder> [desktop|phone|tour|tree|stone|plane|planephone|balloon|balloonphone]
// "tree" and "stone" steer into the next one and check that the rider falls off.
// "tour" follows the ice for a whole run and checks signs, ramps, flips, the jetpack and its birds.
// "plane" follows the ice to the first aeroplane, flies a full roll, lands with the parachute and lists long pictures.
// "balloon" follows the ice to the first hot air balloon, about 4.2 km down, so it takes some three minutes.
// NO_SHOTS=1 takes no screenshots on the way, because each one holds the game up.
import { chromium } from 'playwright';
import path from 'node:path';

const [url = 'http://localhost:8060', out = '.', device = 'desktop'] = process.argv.slice(2);
const phone = device.endsWith('phone');
const size = phone ? { width: 412, height: 915 } : { width: 1280, height: 720 };
const browser = await chromium.launch({ channel: 'chrome', headless: true, args: ['--use-angle=gl-egl', '--enable-gpu', '--ignore-gpu-blocklist'] });
const context = await browser.newContext({ viewport: size, hasTouch: phone, isMobile: phone, deviceScaleFactor: phone ? 2 : 1 });
const page = await context.newPage();
const errors = [], failures = [], events = [];
let state = {}, home = '', near = {};
page.on('pageerror', (e) => errors.push(e.message));
page.on('console', (m) => {
  const t = m.text();
  if (m.type() === 'error') errors.push(t);
  if (t.startsWith('TRACE state')) state = Object.fromEntries([...t.matchAll(/(\w+)=(-?[\d.]+)/g)].map((x) => [x[1], +x[2]]));
  else if (t.startsWith('TRACE near')) near = Object.fromEntries([...t.matchAll(/(\w+)=(-?[\d.]+)/g)].map((x) => [x[1], +x[2]]));
  else if (t.startsWith('TRACE ')) { events.push(t.slice(6)); if (t.startsWith('TRACE home')) home = t.slice(11); }
});
const wait = (ms) => page.waitForTimeout(ms);
const seen = (start) => events.some((e) => e.startsWith(start));
async function until(test, ms) { for (let t = 0; t < ms && !test(); t += 50) await wait(50); return test(); }
const shot = (name) => page.screenshot({ path: path.join(out, `${device}-${name}.png`) });
const check = (ok, what) => { console.log(ok ? 'PASS' : 'FAIL', what); if (!ok) failures.push(what); };

await page.goto(`${url}/?trace`);
check(await until(() => home, 30000), 'starts on the home screen');
await wait(900); await shot('home');
if (device === 'tree' || device === 'stone') {
  await page.keyboard.press('Space');
  let held = '', aim = 0, goal = 0;
  // Another obstacle can be in the way, so allow a few rides.
  for (let ride = 0; ride < 4; ride++) {
  if (ride > 0) {
    if (held) await page.keyboard.up(held);
    held = ''; aim = 0; await wait(3300); home = ''; await page.keyboard.press('Space'); await until(() => home, 4000);
    await wait(600); events.length = 0; near = {}; state = {}; await page.keyboard.press('Space');
  }
  for (let t = 0; t < 900 && !seen('finished'); t++) {
    // Follow the ice until the wanted obstacle comes up with nothing else in front of it.
    const other = device === 'tree' ? 'stone' : 'tree';
    const free = (o) => !(near[`${o}d`] < near[`${device}d`] + 8 && Math.abs(near[o] - near[device]) < 9);
    if (!(aim > (state.d ?? 0))) {
      aim = 0; goal = state.path ?? 0;
      if (near[device] !== undefined && near[`${device}d`] - (state.d ?? 0) < 90 && free(other) && free('boulder')) { aim = near[`${device}d`]; goal = near[device]; }
    }
    const off = goal - (state.x ?? 0) - (state.steer ?? 0) * 2.5;
    const want = off > 0.7 ? 'ArrowRight' : off < -0.7 ? 'ArrowLeft' : '';
    if (want !== held) { if (held) await page.keyboard.up(held); if (want) await page.keyboard.down(want); held = want; }
    await wait(30);
  }
  if (events.some((e) => e.startsWith(`hit ${device}`))) break;
  }
  if (held) await page.keyboard.up(held);
  const hit = events.find((e) => e.startsWith('hit')) ?? 'nothing hit';
  check(events.some((e) => e.startsWith('crash')) && hit.includes(device), `the rider falls off (${hit})`);
  await wait(250); await shot('fall1'); await wait(350); await shot('fall2'); await wait(700); await shot('fall3');
  home = ''; await wait(2600); await shot('result'); await page.keyboard.press('Space');
  check(await until(() => home, 4000), 'back at the start');
} else if (device.startsWith('plane')) {
  await page.evaluate(() => { let last = 0; const list = window.__long = []; const tick = (now) => { if (last) list.push([now, now - last]); last = now; requestAnimationFrame(tick); }; requestAnimationFrame(tick);
    const notes = window.__notes = [], log = console.log.bind(console); console.log = (...a) => { const t = String(a[0]); if (/^TRACE (plane|full|picture)/.test(t)) notes.push([performance.now(), t.slice(6, 40)]); log(...a); }; });
  const steer = async (want) => { if (want !== held) { if (held) await page.keyboard.up(held); if (want) await page.keyboard.down(want); held = want; } };
  let held = '', flight = [], shots = {}, clock = 0;
  await page.keyboard.press('Space');
  for (let t = 0; t < 2600 && !seen('finished') && !seen('plane none'); t++) {
    const off = (state.path ?? 0) - (state.x ?? 0), turning = seen('plane fly') && !seen('full roll') && !seen('plane jump') && clock && Date.now() - clock > 3000;
    if (seen('plane fly') && !clock) clock = Date.now();
    await steer(turning ? 'ArrowRight' : off > 1 ? 'ArrowRight' : off < -1 ? 'ArrowLeft' : '');
    if (seen('plane board') && !flight.length) flight = [await page.evaluate(() => performance.now())];
    for (const part of ['plane board', 'plane roll', 'plane fly', 'full roll', 'plane jump', 'plane chute', 'plane land']) if (!process.env.NO_SHOTS && seen(part) && !shots[part]) { shots[part] = 1; await wait(part === 'plane chute' ? 900 : 400); await shot(part.replace(' ', '-')); }
    await wait(40);
  }
  await steer('');
  for (const part of ['board', 'roll', 'fly', 'jump', 'chute', 'land', 'none']) check(seen(`plane ${part}`), `the plane: ${part}`);
  check(seen('full roll'), 'a full roll'); await wait(600);
  check(!seen('crash'), 'still riding after the landing'); await shot('after');
  const list = await page.evaluate(([from]) => window.__long.filter((f) => f[0] > from).map((f) => f[1]).sort((a, b) => a - b), flight);
  const at = (part) => list[Math.floor((list.length - 1) * part)].toFixed(1);
  console.log(`pictures in the flight: ${list.length}, middle ${at(0.5)} ms, p95 ${at(0.95)}, p99 ${at(0.99)}, worst ${at(1)} `);
  for (const line of await page.evaluate(() => window.__long.filter((f) => f[1] > 25).slice(-400).map((f) => { const n = window.__notes.filter((n) => n[0] < f[0] + 20).at(-1); return n && !n[1].startsWith('plane none') ? `  ${f[1].toFixed(0)} ms, ${(f[0] - n[0]).toFixed(0)} ms after ${n[1]}` : ''; }).filter(Boolean))) console.log(line);
  console.log(events.filter((e) => /^(plane|full|picture|crash)/.test(e)).join('\n'));
} else if (device.startsWith('balloon')) {
  await page.evaluate(() => { let last = 0; const list = window.__long = []; const tick = (now) => { if (last) list.push([now, now - last]); last = now; requestAnimationFrame(tick); }; requestAnimationFrame(tick);
    const notes = window.__notes = [], log = console.log.bind(console); console.log = (...a) => { const t = String(a[0]); if (/^TRACE balloon/.test(t)) notes.push([performance.now(), t.slice(6, 40)]); log(...a); }; });
  const steer = async (want) => { if (want !== held) { if (held) await page.keyboard.up(held); if (want) await page.keyboard.down(want); held = want; } };
  const parts = { call: 1500, reach: 700, climb: 900, fly: 4000, down: 2500, jump: 500, land: 200 };
  let held = '', from = 0; const shots = {}, known = new Map();
  // The rider can fall on the long way there, so allow three rides.
  for (let ride = 0; ride < 3 && !seen('balloon none'); ride++) {
    if (ride > 0) { await steer(''); await wait(3300); home = ''; await page.keyboard.press('Space'); await until(() => home, 4000); await wait(600); events.length = 0; state = {}; near = {}; known.clear(); }
    await page.keyboard.press('Space');
    for (const end = Date.now() + 240000; Date.now() < end && !seen('finished') && !seen('balloon none');) {
      // Follow the ice, and go around what stands in the way there. The game names things only until 25 m before them.
      for (const what of ['tree', 'stone', 'boulder']) if (near[`${what}d`] > 0) known.set(`${what}${near[`${what}d`]}`, { x: near[what], d: near[`${what}d`], room: what === 'boulder' ? 6 : 4.5 });
      let goal = state.path ?? 0;
      for (const [name, thing] of known) {
        const ahead = thing.d - (state.d ?? 0), beside = goal - thing.x;
        if (ahead < -3) known.delete(name);
        else if (ahead < 70 && Math.abs(beside) < thing.room) goal = thing.x + (beside < 0 ? -thing.room : thing.room);
      }
      const off = goal - (state.x ?? 0) - (state.steer ?? 0) * 1.5;
      await steer(off > 1 ? 'ArrowRight' : off < -1 ? 'ArrowLeft' : '');
      if (seen('balloon call') && !from) from = await page.evaluate(() => performance.now());
      for (const part in parts) if (!process.env.NO_SHOTS && seen(`balloon ${part}`) && !shots[part]) { shots[part] = 1; await wait(parts[part]); await shot(part); }
      await wait(40);
    }
    console.log(`ride ${ride + 1}: ${Math.round(state.d ?? 0)} m`);
  }
  await steer('');
  for (const part of [...Object.keys(parts), 'none']) check(seen(`balloon ${part}`), `the balloon: ${part}`);
  await wait(500); check(!seen('crash'), 'still riding after the landing'); await shot('after');
  const list = await page.evaluate(([from]) => window.__long.filter((f) => f[0] > from).map((f) => f[1]).sort((a, b) => a - b), [from]);
  const at = (part) => list[Math.floor((list.length - 1) * part)].toFixed(1);
  console.log(`pictures with the balloon: ${list.length}, middle ${at(0.5)} ms, p95 ${at(0.95)}, p99 ${at(0.99)}, worst ${at(1)}`);
  for (const line of await page.evaluate(() => window.__long.filter((f) => f[1] > 25).slice(-400).map((f) => { const n = window.__notes.filter((n) => n[0] < f[0] + 20).at(-1); return n && !n[1].startsWith('balloon none') ? `  ${f[1].toFixed(0)} ms, ${(f[0] - n[0]).toFixed(0)} ms after ${n[1]}` : ''; }).filter(Boolean))) console.log(line);
  console.log(events.filter((e) => /^(balloon|crash|hit)/.test(e)).join('\n'));
} else if (device === 'tour') {
  await page.keyboard.press('Space');
  check(await until(() => seen('start'), 1500), 'starts');
  let held = '', shots = 0, tries = 0, best = 0, before = -1, sky = 0, s0 = 0, slowest = 999, since = 0;
  for (let t = 0; t < 1400 && !seen('finished'); t++) {
    const off = (state.path ?? 0) - (state.x ?? 0);
    if (state.v > 45) since = 1;
    if (since && !seen('finished')) slowest = Math.min(slowest, state.v);
    const want = t > 800 ? 'ArrowRight' : off > 1.2 ? 'ArrowRight' : off < -1.2 ? 'ArrowLeft' : '';
    if (want !== held) { if (held) await page.keyboard.up(held); if (want) await page.keyboard.down(want); held = want; }
    if (t % 8 === 0) await page.keyboard.press(tries++ % 2 ? 'ArrowUp' : 'ArrowDown');
    if (!s0 && state.coins > 5 && !(state.jet > 0)) { s0 = 1; await shot('coins1'); await shot('coins2'); }
    if (state.jet > 0 && state.jet < 4.6 - shots * 1.5 && shots < 3) await shot(`jet${++shots}`);
    best = Math.max(best, state.d ?? 0);
    if (state.jet > 0 && before < 0) before = state.coins;
    if (state.jet > 0 && before >= 0 && events.filter((e) => e.startsWith('jetpack')).length === 1) sky = state.coins - before;
    await wait(50);
  }
  if (held) await page.keyboard.up(held);
  for (const [what, name] of [['sign', 'signs are passed'], ['flip back', 'a back flip'], ['flip front', 'a front flip'], ['jetpack', 'the jetpack is picked up'], ['ride away', 'the ride goes away for the flight'], ['ride back', 'the ride comes back'], ['finished', 'the run ends']]) check(seen(what), name);
  check(slowest >= 45, `speed never dropped below ${slowest} m/s in ${Math.round(best)} m`);
  check(sky >= 34, `${sky} coins from the 40 in the sky in the first flight (Rush doubles them)`);
  await wait(3200); await shot('result');
  console.log(events.filter((e) => /^(sign|flip|ramp|jetpack|ride|finished|crash)/.test(e)).join('\n'));
} else if (phone) {
  // Real touches, through the browser's own touch input.
  const touch = await context.newCDPSession(page);
  const send = (type, x, y) => touch.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
  await send('touchStart', 200, 330); await wait(60); await send('touchEnd');
  check(await until(() => seen('start'), 1500), 'one tap starts');
  await wait(1500); const from = state.x ?? 0;
  await send('touchStart', 200, 600); for (let i = 1; i <= 6; i++) { await send('touchMove', 200 + i * 12, 600); await wait(30); }
  await wait(400); check(state.steer > 0, 'drag right steers right'); await shot('ride');
  await send('touchEnd');
  await wait(300); check(state.steer === 0 && state.x !== from, 'letting go stops steering');
  await page.touchscreen.tap(size.width - 38, 40);
  check(await until(() => seen('paused=true'), 1000), 'pause button works'); await shot('paused');
} else {
  await page.keyboard.press('Space');
  check(await until(() => seen('start'), 1500), 'Space starts');
  check(!seen('hop'), 'the start press does not hop');
  await wait(1500);
  for (const [key, sign] of [['ArrowRight', 1], ['ArrowLeft', -1], ['KeyA', -1], ['KeyD', 1]]) {
    await page.keyboard.down(key); await wait(350);
    check(Math.sign(state.steer) === sign, `${key} steers`);
    await page.keyboard.up(key); await wait(150);
  }
  await shot('ride');
  for (let i = 0; i < 40 && !seen('hop'); i++) { await page.keyboard.press('Space'); await wait(80); }
  check(seen('hop'), 'Space hops');
  await page.keyboard.press('Escape'); await until(() => seen('paused=true'), 1000);
  const stopped = state.d; await wait(400);
  check(seen('paused=true') && state.d === stopped, 'Escape pauses'); await shot('paused');
  await page.keyboard.press('KeyP'); await wait(400);
  check(state.d > stopped, 'P resumes');
  // Steer off the ice until something ends the run.
  await page.keyboard.down('ArrowRight');
  check(await until(() => seen('finished'), 60000), 'the run ends');
  await page.keyboard.up('ArrowRight');
  await wait(700); await shot('wipeout'); await wait(2700); await shot('result');
  const money = JSON.parse(events.find((e) => e.startsWith('finished')).slice(9)).total;
  // Look at every picture on the way back: none may be empty and dark, and none may hang for long.
  await page.evaluate(() => {
    const game = document.querySelector('canvas'), small = document.createElement('canvas');
    [small.width, small.height] = [16, 9];
    const pen = small.getContext('2d', { willReadFrequently: true });
    window.back = { dark: 0, longest: 0 };
    let last = performance.now();
    const look = () => {
      const now = performance.now(); window.back.longest = Math.max(window.back.longest, Math.round(now - last)); last = now;
      pen.drawImage(game, 0, 0, 16, 9);
      const green = pen.getImageData(0, 0, 16, 9).data.filter((_, i) => i % 4 === 1);
      if (Math.max(...green) < 150) window.back.dark++;
      requestAnimationFrame(look);
    };
    requestAnimationFrame(look);
  });
  home = ''; await page.keyboard.press('Space');
  check(await until(() => home.includes(`coins=${money} `), 4000), `a new ride with ${money} coins`);
  await wait(900);
  const back = await page.evaluate(() => window.back);
  check(back.dark === 0, `no dark picture on the way back (${back.dark})`);
  check(back.longest < 600, `the way back does not hang (${back.longest} ms)`);
  await wait(900); await shot('ride-again');
  // Reload like a returning player.
  home = ''; await wait(1200); await page.reload();
  check(await until(() => home.includes(`coins=${money} `), 30000), 'money is still there after closing the page');
  await wait(900); await page.mouse.click(size.width * 0.74, size.height * 0.92); await wait(900); await shot('garage');
}
await context.close(); await browser.close();
console.log(JSON.stringify({ home, failures, errors }));
process.exit(failures.length || errors.length ? 1 : 0);
