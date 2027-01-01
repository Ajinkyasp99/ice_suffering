// The shapes of the aeroplane and the parachute. The owner chose this look on 2026-12-31 from a preview.
// Tractor configuration: the engine and the propeller sit in the nose and pull. A low-wing sport plane of the 1930s with
// a radial engine, an open cockpit and skis. -z is forward, y = 0 is the line of the propeller.
import { createRequire } from 'node:module';
const THREE = createRequire(new URL('../web/package.json', import.meta.url))('three');
THREE.ColorManagement.enabled = false;
const V3 = THREE.Vector3;
const TAU = Math.PI * 2, PI = Math.PI;
const clamp = (v, a = 0, b = 1) => Math.min(Math.max(v, a), b);
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const put = (x, y, z, rx = 0, ry = 0, rz = 0, sx = 1, sy = sx, sz = sx) => new THREE.Matrix4().compose(new V3(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')), new V3(sx, sy, sz));
const SKI = new V3(0, -1.80, -0.75), vec = (x, y, z) => new V3(x, y, z);
const RED = {body: '#c8242d'};
const even = (a, b) => a * b <= 0 ? 0 : 2 * a * b / (a + b);
function curve(keys, at) {
  let i = 0;
  while (i < keys.length - 2 && at > keys[i + 1][0]) i++;
  const [ta, a] = keys[i], [tb, b] = keys[i + 1], long = tb - ta, t = clamp((at - ta) / long), t2 = t * t, t3 = t2 * t;
  const slope = (j, k) => j <= 0 || j >= keys.length - 1 ? 0 : even((keys[j][1][k] - keys[j - 1][1][k]) / (keys[j][0] - keys[j - 1][0]), (keys[j + 1][1][k] - keys[j][1][k]) / (keys[j + 1][0] - keys[j][0]));
  return a.map((v, k) => mix(v, b[k], 3 * t2 - 2 * t3) + slope(i, k) * (t3 - 2 * t2 + t) * long + slope(i + 1, k) * (t3 - t2) * long);
}


// Phones draw these models, so round parts get no more sides than the camera can see.
const few = (n, least = 5) => Math.max(least, Math.round(n * 0.5));
const cylinder = (a, b, h, n) => new THREE.CylinderGeometry(a, b, h, few(n));
const torus = (r, t, k, n) => new THREE.TorusGeometry(r, t, few(k, 4), few(n, 8));
const tube = (path, n, r, k, closed) => new THREE.TubeGeometry(path, few(n), r, few(k), closed);
const ball = (r, n, k) => new THREE.SphereGeometry(r, few(n, 6), few(k, 4));

// ---- Shapes ----
// A skin over a net of points: place(i / n, j / k) gives each one. "closed" joins the last column to the first.
function net(n, k, place, {uv = (u, v) => [u, v], closed = false, move} = {}) {
  const pos = [], tex = [], mov = [], index = [];
  for (let i = 0; i <= n; i++) for (let j = 0; j <= k; j++) {
    const p = place(i / n, j / k); pos.push(p.x, p.y, p.z); tex.push(...uv(i / n, j / k)); mov.push(...(move ? move(i / n, j / k) : [0, 0, 0]));
  }
  for (let i = 0; i < n; i++) for (let j = 0; j < k; j++) { const a = i * (k + 1) + j, b = a + k + 1; index.push(a, a + 1, b, a + 1, b + 1, b); }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(tex, 2)); g.setAttribute('move', new THREE.Float32BufferAttribute(mov, 3));
  g.setIndex(index); g.computeVertexNormals();
  if (closed) for (let i = 0, N = g.attributes.normal, a = vec(0, 0, 0), b = vec(0, 0, 0); i <= n; i++) {
    const p = i * (k + 1), q = p + k; a.fromBufferAttribute(N, p).add(b.fromBufferAttribute(N, q)).normalize(); N.setXYZ(p, a.x, a.y, a.z); N.setXYZ(q, a.x, a.y, a.z);
  }
  return g;
}
const rod = (a, b, r, flat = 1, sides = 12) => { const way = b.clone().sub(a), g = cylinder(r, r, way.length(), sides); g.applyMatrix4(put(0, 0, 0, 0, 0, 0, flat, 1, 1)); g.applyMatrix4(new THREE.Matrix4().compose(a.clone().lerp(b, 0.5), new THREE.Quaternion().setFromUnitVectors(vec(0, 1, 0), way.normalize()), vec(1, 1, 1))); return g; };
// A strut with the section of a wing, long side along the flight.
const strut = (a, b, thick, deep) => { const way = b.clone().sub(a), up = way.clone().normalize(), back = vec(0, 0, 1).addScaledVector(up, -up.z).normalize(), out = up.clone().cross(back); return net(1, 16, (u, v) => { const t = v * TAU, w = 0.5 + 0.5 * Math.cos(t); return a.clone().addScaledVector(way, u).addScaledVector(back, (w - 0.4) * deep).addScaledVector(out, Math.sin(t) * thick * (1.15 - 0.75 * w)); }, {closed: true}); };
// Joins parts of one material. Each is [shape, colour, gloss, metal].
function assemble(parts) {
  const out = {position: [], normal: [], uv: [], move: [], color: [], finish: []}, index = [];
  for (const [geo, colour = 0xffffff, gloss = 0.4, metal = 0] of parts) {
    const c = new THREE.Color(colour), n = geo.attributes.position.count, at = out.position.length / 3;
    for (const [k, size] of [['position', 3], ['normal', 3], ['uv', 2], ['move', 3]]) { const a = geo.attributes[k]; for (let i = 0; i < n * size; i++) out[k].push(a ? a.array[i] : 0); }
    for (let i = 0; i < n; i++) { out.color.push(c.r, c.g, c.b); out.finish.push(gloss, metal); }
    if (geo.index) for (const i of geo.index.array) index.push(at + i); else for (let i = 0; i < n; i++) index.push(at + i);
  }
  const g = new THREE.BufferGeometry();
  for (const [k, size] of [['position', 3], ['normal', 3], ['uv', 2], ['move', 3], ['color', 3], ['finish', 2]]) g.setAttribute(k, new THREE.Float32BufferAttribute(out[k], size));
  g.setIndex(index);
  return g;
}

// ---- The body ----
const NOSE = -3.05, END = 5.45;
// Place along z, half width, height above and below the middle line, and the middle line.
const HULL = [[-3.05, 0.86, 0.86, 0.86, 0], [-2.2, 0.87, 0.87, 0.90, 0], [-1.2, 0.86, 0.90, 0.92, 0], [-0.2, 0.83, 0.92, 0.89, 0], [0.7, 0.79, 0.91, 0.84, 0], [1.6, 0.70, 0.84, 0.74, 0.01], [2.6, 0.54, 0.68, 0.57, 0.05], [3.6, 0.36, 0.48, 0.39, 0.11], [4.6, 0.19, 0.29, 0.22, 0.17], [5.45, 0.05, 0.14, 0.09, 0.22]].map(b => [b[0], b.slice(1)]);
const hull = (z, a) => { const [w, top, low, mid] = curve(HULL, clamp(z, NOSE, END)), c = Math.cos(a), s = Math.sin(a), e = mix(0.90, 0.80, smooth(-2, 1, z)); return vec(Math.sign(c) * Math.pow(Math.abs(c), e) * w, mid + Math.sign(s) * Math.pow(Math.abs(s), e) * (s > 0 ? top : low), z); };
// ---- Wings ----
// The section of a wing: w runs from 0 at the front edge to 1 at the back, up over the top first.
const section = v => { const a = v * TAU, w = 0.5 + 0.5 * Math.cos(a), thick = 5 * (0.2969 * Math.sqrt(w) - 0.126 * w - 0.3516 * w * w + 0.2843 * w ** 3 - 0.1036 * w ** 4), bend = 0.03 * 4 * w * (1 - w); return {w, y: bend + (Math.sin(a) >= 0 ? 1 : -1) * thick * 0.066, top: a < PI}; };
function plate({half, root, tip, x = 0, y, z, rise = 0, stand = false, thin = 1, from = -1, round = 0.80, hinge = 0.76, along = 48, around = 20, move = () => [0, 0, 0]}) {
  const chordAt = far => mix(root, tip, far) * Math.pow(Math.max(0, 1 - Math.pow(clamp((far - round) / (1 - round)), 2.6)), 0.5) + 0.015;
  const span = u => mix(from, 1, u);
  return net(along, around, (u, v) => {
    const s = span(u) * 0.9998, far = Math.abs(s), chord = chordAt(far), q = section(v), back = z + (q.w - 0.38) * chord + 0.10 * root * clamp((far - round) / (1 - round)) ** 2, up = q.y * chord * thin;
    return stand ? vec(x + up, y + half * s, back) : vec(x + half * s, y + rise * far * half + up, back);
  }, {closed: false, uv: (u, v) => { const q = section(v); return [(span(u) + 1) / 2, q.top ? 0.5 * (1 - q.w) : 0.5 + 0.5 * q.w]; }, move: (u, v) => { const q = section(v), s = span(u), far = Math.abs(s); return move(s, q.w < hinge ? 0 : (q.w - hinge) * chordAt(far)); }});
}
// ---- Engine, cockpit, skis, wires ----
function fittings(p) {
  const parts = [], STEEL = 0x9aa2ad, DARK = 0x23262d, BARE = 0xd3d8df, LEATHER = 0x6d3d22, add = (g, c, gloss = 0.4, metal = 0) => parts.push([g, c, gloss, metal]);
  const turned = (list, sides = 24) => new THREE.LatheGeometry(list.map(([r, z]) => new THREE.Vector2(r, z)), sides).applyMatrix4(put(0, 0, 0, PI / 2));
  // The wall behind the engine and nine cylinders with cooling fins.
  add(turned([[0.02, -3.30], [0.82, -3.30], [0.83, -3.05]]), 0x14161b, 0.05);
  add(turned([[0.02, -4.06], [0.10, -4.05], [0.15, -4.00], [0.22, -3.92], [0.29, -3.80], [0.31, -3.40]]), 0x5f666f, 0.45, 0.25);
  for (let i = 0; i < 9; i++) add(cylinder(0.018, 0.018, 0.03, 6).applyMatrix4(put(0.255 * Math.cos(i / 9 * TAU), 0.255 * Math.sin(i / 9 * TAU), -3.87, PI / 2)), 0xb9c0c9, 0.6, 0.6);
  add(torus(0.40, 0.022, 8, 40).applyMatrix4(put(0, 0, -3.80)), 0xa67a35, 0.5, 0.4);
  for (let i = 0; i < 9; i++) {
    const a = i / 9 * TAU + PI / 2, out = vec(Math.cos(a), Math.sin(a), 0), side = vec(-out.y, out.x, 0), spot = (r, z, s = 0) => out.clone().multiplyScalar(r).addScaledVector(side, s).add(vec(0, 0, z)), z = -3.60;
    const ring = (r, wide, tall, colour, metal) => add(cylinder(wide, wide, tall, 16).applyMatrix4(new THREE.Matrix4().compose(spot(r, z), new THREE.Quaternion().setFromUnitVectors(vec(0, 1, 0), out), vec(1, 1, 1))), colour, 0.3, metal);
    ring(0.52, 0.085, 0.44, 0x3a3e46, 0.2);
    for (let k = 0; k < 4; k++) ring(0.40 + k * 0.08, 0.118, 0.014, 0x5a6069, 0.45);
    ring(0.735, 0.115, 0.07, 0x7d858f, 0.5);
    for (const s of [-0.055, 0.055]) { add(rod(spot(0.32, -3.79, s * 0.6), spot(0.74, -3.74, s), 0.014, 1, 6), BARE, 0.8, 0.8); add(new THREE.BoxGeometry(0.06, 0.05, 0.10).applyMatrix4(new THREE.Matrix4().compose(spot(0.765, -3.70, s), new THREE.Quaternion().setFromUnitVectors(vec(0, 1, 0), out), vec(1, 1, 1))), 0x23262d, 0.5); }
    add(rod(spot(0.40, -3.80), spot(0.66, -3.70), 0.009, 1, 5), 0xc98b3a, 0.4);
  }
  // Exhaust pipes on both sides, dark inside, blue-brown from the heat.
  for (const s of [-1, 1]) {
    const path = new THREE.CatmullRomCurve3([vec(s * 0.62, -0.62, -3.15), vec(s * 0.80, -0.62, -2.80), vec(s * 0.93, -0.60, -2.35), vec(s * 0.965, -0.60, -1.85)]);
    add(tube(path, 20, 0.085, 14), 0x7b6a60, 0.5, 0.6); add(cylinder(0.070, 0.070, 0.01, 14).applyMatrix4(put(s * 0.966, -0.60, -1.845, PI / 2)), 0x0b0b0d, 0);
  }
  // Inside the cockpit: a tub, the seat, a board with dials, and the stick.
  add(net(3, 20, (u, v) => { const a = v * TAU, r = mix(1.04, 0.90, u); return vec(Math.cos(a) * 0.56 * r, mix(0.86, -0.20, u), 0.62 + Math.sin(a) * 0.80 * r); }, {closed: true}), 0x4a3a30, 0.1);
  add(new THREE.CircleGeometry(1, 16).applyMatrix4(put(0, -0.18, 0.62, -PI / 2, 0, 0, 0.55, 0.78, 1)), 0x1c1a1c, 0);
  add(new THREE.BoxGeometry(0.78, 0.70, 0.10).applyMatrix4(put(0, 0.42, 1.27, 0.14)), LEATHER, 0.35);
  for (const x of [-0.26, -0.09, 0.09, 0.26]) add(rod(vec(x, 0.14, 1.17), vec(x, 0.74, 1.24), 0.055, 1, 8), 0x7d4829, 0.35);
  add(new THREE.BoxGeometry(0.86, 0.34, 0.05).applyMatrix4(put(0, 0.70, -0.13, -0.12)), 0x2a2c33, 0.3);
  for (const [x, y, r] of [[-0.29, 0.74, 0.075], [-0.10, 0.76, 0.085], [0.10, 0.76, 0.085], [0.29, 0.74, 0.075], [-0.19, 0.61, 0.05], [0, 0.61, 0.05], [0.19, 0.61, 0.05]]) { add(cylinder(r, r, 0.03, 20).applyMatrix4(put(x, y, -0.10, PI / 2 - 0.12)), BARE, 0.8, 0.8); add(cylinder(r * 0.86, r * 0.86, 0.034, 20).applyMatrix4(put(x, y, -0.099, PI / 2 - 0.12)), 0x101216, 0.7); add(new THREE.BoxGeometry(0.010, r * 1.1, 0.004).applyMatrix4(put(x, y, -0.080, -0.12, 0, x * 5)), 0xf6efe0, 0); }
  // A soft leather roll round the opening. It follows the skin.
  const lipAt = a => { const x = Math.cos(a) * 0.55, z = 0.62 + Math.sin(a) * 0.79; let hi = PI / 2, lo = 0; for (let k = 0; k < 24; k++) { const m = (hi + lo) / 2; if (hull(z, m).x > Math.abs(x)) lo = m; else hi = m; } return vec(x, hull(z, hi).y + 0.005, z); };
  add(tube(new THREE.CatmullRomCurve3(Array.from({length: 40}, (_, i) => lipAt(i / 40 * TAU)), true), 120, 0.058, 10, true), LEATHER, 0.45);
  // Windscreen frame.
  for (const [a, b] of screenEdges()) add(rod(a, b, 0.024, 1, 8), BARE, 0.8, 0.7);
  // Skis: a broad pan with a rising tip, a runner, the leg with its spring, and cables that hold the tip.
  for (const s of [-1, 1]) {
    const x = s * 1.32, shape = z => z < -1.35 ? 0.62 * Math.pow((-1.35 - z) / 0.75, 1.8) : z > 0.9 ? 0.06 * (z - 0.9) : 0;
    add(net(20, 8, (u, v) => { const z = mix(-2.05, 1.25, u), a = v * TAU, w = 0.23 * Math.pow(Math.sin(PI * clamp(u * 0.93 + 0.055)), 0.22); return vec(x + Math.cos(a) * w, SKI.y + 0.045 + shape(z) + Math.sin(a) * 0.030, z - 0.75); }, {closed: true}), 0xb4bac3, 0.8, 0.75);
    add(net(12, 6, (u, v) => { const z = mix(-1.5, 1.1, u), a = v * TAU; return vec(x + Math.cos(a) * 0.05, SKI.y + 0.10 + shape(z) + Math.sin(a) * 0.05, z - 0.75); }, {closed: true}), new THREE.Color(p.body).getHex(), 0.6);
    const hub = vec(x, SKI.y + 0.36, -0.80);
    for (const z of [-1.12, -0.48]) add(rod(vec(x, SKI.y + 0.10, z), hub, 0.040), STEEL, 0.6, 0.6);
    add(rod(vec(x - 0.13, hub.y, hub.z), vec(x + 0.13, hub.y, hub.z), 0.065), DARK, 0.5);
    // The leg: a slim fairing, with the bright rod of the spring under it.
    add(rod(hub, hub.clone().add(vec(-s * 0.05, 0.36, -0.02)), 0.048), BARE, 0.9, 0.9);
    add(strut(hub.clone().add(vec(-s * 0.03, 0.22, -0.01)), vec(s * 0.98, -0.44, -0.95), 0.085, 0.52), new THREE.Color(p.body).getHex(), 0.7);
    add(strut(hub.clone().add(vec(-s * 0.04, 0.10, 0.02)), vec(s * 0.52, -0.80, -0.10), 0.030, 0.12), STEEL, 0.6, 0.5); add(strut(hub.clone().add(vec(-s * 0.04, 0.10, -0.02)), vec(s * 0.52, -0.82, -1.70), 0.030, 0.12), STEEL, 0.6, 0.5);
    for (const [z, y] of [[-2.55, 0.32], [0.35, 0.08]]) add(rod(vec(x, SKI.y + y, z), vec(s * 0.80, -0.58, z < 0 ? -2.0 : 0.1), 0.011, 1, 5), 0x3b3f47, 0.5, 0.4);
  }
  // Tail: a small ski on a spring, struts under the tailplane, and wires to the fin.
  add(rod(vec(0, 0.0, 4.55), vec(0, -0.66, 5.02), 0.045), STEEL, 0.6, 0.6); add(net(8, 6, (u, v) => { const z = mix(-0.36, 0.34, u), a = v * TAU; return vec(Math.cos(a) * 0.11 * Math.sqrt(Math.sin(PI * (u * 0.9 + 0.05))), -0.74 + 0.16 * Math.pow(1 - u, 4) + Math.sin(a) * 0.022, 5.08 + z); }, {closed: true}), 0xb4bac3, 0.7, 0.7);
  for (const s of [-1, 1]) { add(strut(vec(s * 0.16, 0.02, 4.55), vec(s * 1.15, 0.34, 4.55), 0.022, 0.10), STEEL, 0.5, 0.5); add(rod(vec(s * 1.35, 0.38, 4.50), vec(0, 1.55, 4.70), 0.009, 1, 5), 0x3b3f47, 0.5, 0.4); }
  // Pitot tube, aerial, lamps.
  add(rod(vec(-3.7, -0.14, -1.40), vec(-3.7, -0.14, -2.05), 0.018, 1, 8), BARE, 0.8, 0.8);
  add(strut(vec(0, 0.86, 2.05), vec(0, 1.52, 2.16), 0.022, 0.11), new THREE.Color(p.body).getHex(), 0.5); add(rod(vec(0, 1.50, 2.16), vec(0, 1.97, 5.02), 0.006, 1, 4), 0x3b3f47, 0.3);
  for (const s of [-1, 1]) { add(ball(0.07, 14, 10).applyMatrix4(put(s * 6.02, 0.055, -0.84, 0, 0, 0, 0.9, 0.7, 1.7)), s < 0 ? 0xff3b30 : 0x19d36b, 0.9); }
  add(ball(0.05, 12, 8).applyMatrix4(put(0, 0.24, 5.52)), 0xffffff, 0.9);
  return assemble(parts);
}
// The windscreen: one flat pane in front and one on each side.
const SCREEN = [[-0.66, 0.62, -0.30, -0.63, 1.10, -0.14], [-0.38, 0.83, -1.02, -0.34, 1.46, -0.74], [0.38, 0.83, -1.02, 0.34, 1.46, -0.74], [0.66, 0.62, -0.30, 0.63, 1.10, -0.14]].map(a => [vec(...a.slice(0, 3)), vec(...a.slice(3))]);
const screenEdges = () => { const out = SCREEN.map(([a, b]) => [a, b]); for (let i = 0; i < 3; i++) out.push([SCREEN[i][0], SCREEN[i + 1][0]], [SCREEN[i][1], SCREEN[i + 1][1]]); return out; };

// ---- The propeller ----
function propeller() {
  const blade = s => net(16, 10, (u, v) => {
    const r = mix(0.12, 1.66, u), w = 0.145 * Math.pow(Math.max(0.0, Math.sin(PI * clamp(0.16 + 0.80 * u))), 0.55) * (u > 0.93 ? Math.sqrt(Math.max(0, 1 - ((u - 0.93) / 0.07) ** 2)) : 1) + 0.004, a = Math.atan2(0.95, r * 2.1 + 0.25), t = v * TAU, x = Math.cos(t) * w, z = Math.sin(t) * mix(0.055, 0.010, Math.pow(u, 0.6));
    return vec(s * (x * Math.cos(a) - z * Math.sin(a)), s * r, x * Math.sin(a) + z * Math.cos(a));
  }, {closed: true});
  const cut = (g, from, to) => { const k = g.clone(), P = g.attributes.position, keep = []; for (let i = 0; i < g.index.count; i += 3) { const t = [0, 1, 2].map(j => g.index.array[i + j]), y = Math.abs(P.getY(t[0]) + P.getY(t[1]) + P.getY(t[2])) / 3; if (y >= from && y < to) keep.push(...t); } k.setIndex(keep); return k; };
  const props = []; for (const s of [-1, 1]) { const b = blade(s); props.push([cut(b, 0, 1.44), 0x777e88, 0.7, 0.7], [cut(b, 1.44, 9), 0xf2b41c, 0.5]); }
  return assemble(props);
}

// ---- The parachute ----
// The parachute: a ram-air wing, as skydivers use. Two skins of thin nylon with ribs between them make nine cells that
// are open in front. The wind fills them, and light shines through the cloth. Two brake lines bend the back edge.
const SPAN_M = 9.6, CHORD = 3.3, HANG = 7.3, CELLS = 9;
// The lower skin, seen from the rider's sled. "u" runs from left to right, -1 to 1.
const arch = u => { const x = u * SPAN_M / 2; return [x, HANG - 0.095 * x * x]; };
const leanAt = u => Math.atan(-0.19 * u * SPAN_M / 2), chordAt_ = u => CHORD * (1 - 0.14 * u * u);
// Two skins with ribs between them. "air" is how far the wind lifts a point, "kind" is 0 upper skin, 1 lower skin, 2 rib, 3 end.
function canopy() {
  // Height of the upper skin over the lower one, and how far each cell swells out between its ribs.
  const thick = w => 0.185 * Math.pow(Math.max(0, 1 - w), 0.85) * (0.62 + 1.3 * w), swell = w => Math.sin(PI * clamp(w * 0.86 + 0.13));
  const pos = [], uv = [], air = [], kind = [], index = [];
  function sheet(n, k, place, what) {
    const at = pos.length / 3;
    for (let i = 0; i <= n; i++) for (let j = 0; j <= k; j++) {
      // low is the place without any air in the cell, up is what the air adds.
      const {u, w, up, drop = 0} = place(i / n, j / k), [x, y] = arch(u), a = leanAt(u), c = chordAt_(u), nx = -Math.sin(a), ny = Math.cos(a);
      pos.push(x + nx * up - nx * drop, y + ny * up - ny * drop, (w - 0.36) * c); air.push(nx * up, ny * up); uv.push(u * 0.5 + 0.5, w); kind.push(what);
    }
    for (let i = 0; i < n; i++) for (let j = 0; j < k; j++) { const a = at + i * (k + 1) + j, b = a + k + 1; index.push(a, a + 1, b, a + 1, b + 1, b); }
  }
  // Between two ribs with lines there is one without, so each cell has two humps.
  const humps = u => { const q = (u * 0.5 + 0.5) * CELLS, f = q - Math.floor(q + 1e-6); return 0.075 * Math.pow(Math.abs(Math.sin(PI * 2 * f)), 0.75) + 0.085 * Math.pow(Math.max(0, Math.sin(PI * f)), 0.8); };
  const STEPS = CELLS * 8;
  sheet(STEPS, 12, (i, j) => { const u = i * 2 - 1; return {u, w: j, up: thick(j) * chordAt_(u) + humps(u) * swell(j)}; }, 0);
  sheet(STEPS, 8, (i, j) => { const u = i * 2 - 1, w = mix(0.045, 1, j); return {u, w, up: -0.42 * humps(u) * swell(w)}; }, 1);
  for (let r = 0; r <= CELLS * 2; r++) { const u = r / (CELLS * 2) * 1.9998 - 0.9999, more = r % 2 ? 0.085 : 0; sheet(8, 2, (i, j) => ({u, w: i, up: mix(-0.40 * more * swell(i), thick(i) * chordAt_(u) + more * swell(i), j)}), 2); }
  // The two cloths that hang down at the ends keep the wing straight.
  for (const u of [-1, 1]) sheet(14, 3, (i, j) => ({u, w: mix(0.02, 0.94, i), up: 0, drop: j * (0.62 * Math.pow(Math.sin(PI * clamp(i * 0.80 + 0.16)), 0.7) + 0.05 * Math.abs(Math.sin(i * PI * 3.5)))}), 3);
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setIndex(index); geo.computeVertexNormals();
  return {p: pos, n: [...geo.attributes.normal.array], uv, uv2: air, c: kind.flatMap(k => [k / 3, 0, 0, 1]), index};
}

// Lines, straps, slider, handles and drogue in one shape. The shader puts every corner in its place, because the ends hang
// on the cloth (u and w, up to two places), on the pack ("at") or on a hand (slot 0 and 1, slot 2 is the drogue).
function rigging() {
  const o = {p: [], n: [], uv: [], uv2: [], c: [], m: [], index: []};
  const CORD = [0.85, 0.83, 0.78], WEB = [0.14, 0.16, 0.23], GOLD = [1.0, 0.76, 0.12], ORANGE = [0.94, 0.54, 0.11];
  // An end of a line: at a place, k of the way to the cloth, w of the way to a hand.
  const end = (at, {k = 0, on = [0, 0, 0, 0], hand = 0, w = 0} = {}) => ({at, k, on, hand, w});
  const corner = (e, away, colour, moves = 1) => {
    const long = Math.hypot(...away), n = long ? away.map(v => v / long) : [0, 1, 0];
    o.p.push(...e.at); o.n.push(...n); o.uv.push(e.k, long); o.uv2.push(e.hand, e.w); o.c.push(...colour, moves); o.m.push(...e.on);
    return o.p.length / 3 - 1;
  };
  const tie = (a, b, sides, colour) => {
    const from = sides.map(q => corner(a, q, colour)), to = sides.map(q => corner(b, q, colour)), n = sides.length;
    for (let i = 0; i < n; i++) { const j = (i + 1) % n; o.index.push(from[i], from[j], to[i], from[j], to[j], to[i]); }
  };
  const round = r => [0, 1, 2].map(i => [Math.cos(i * TAU / 3) * r, 0, Math.sin(i * TAU / 3) * r]), THICK = round(0.0095), THIN = round(0.0075), BAND = [[-0.034, 0, -0.009], [0.034, 0, -0.009], [0.034, 0, 0.009], [-0.034, 0, 0.009]];
  const solid = (geo, e, colour) => { const g = geo.index ? geo : geo, P = g.attributes.position, at = o.p.length / 3; for (let i = 0; i < P.count; i++) corner(e, [P.getX(i), P.getY(i), P.getZ(i)], colour); o.index.push(...[...g.index.array].map(i => at + i)); };
  for (const s of [-1, 1]) {
    const front = [s * 0.46, 3.05, 0.02], back = [s * 0.46, 3.05, 0.50], shoulder = [s * 0.32, 1.86, 0.34];
    tie(end(shoulder), end(front), BAND, WEB); tie(end(shoulder), end(back), BAND, WEB);
    // Four lines from each rib, joined in pairs further down.
    for (let r = 0; r < 5; r++) for (const [from, w1, w2] of [[front, 0.06, 0.30], [back, 0.54, 0.76]]) {
      const u = s * (r * 2 + 1) / CELLS, knot = end(from, {k: 0.73, on: [u, w1, u, w2]});
      tie(end(from), knot, THICK, CORD); for (const w of [w1, w2]) tie(knot, end(from, {k: 1, on: [u, w, u, w]}), THIN, CORD);
    }
    // The brake line runs through the hand and fans out to the back edge.
    const hand = s < 0 ? 0 : 1, fan = [0.22, 0.46, 0.70, 0.93].map(u => [s * u, 0.985]), knot = end(back, {k: 0.64, on: [...fan[1], ...fan[2]]});
    tie(end(back, {hand, w: 1}), end(back, {hand, w: 0.12}), THICK, CORD); tie(end(back), knot, THICK, CORD);
    for (const f of fan) tie(knot, end(back, {k: 1, on: [...f, ...f]}), THIN, CORD);
    solid(new THREE.TorusGeometry(0.075, 0.020, 5, 10), end([0, 0, 0], {hand, w: 1}), GOLD);
  }
  // The small drogue that pulled the wing out trails behind it on a long strap.
  tie(end([0, 0, 0], {k: 1, on: [0, 0.55, 0, 0.55]}), end([0, 0, 0], {hand: 2, w: 1}), round(0.012), CORD);
  solid(new THREE.SphereGeometry(0.34, 12, 5, 0, TAU, 0, PI * 0.5).applyMatrix4(put(0, 0, 0, -PI / 2, 0, 0, 1, 0.75, 1)), end([0, 0, 0], {hand: 2, w: 1}), ORANGE);
  // The slider, a square of cloth that comes down the lines and slows the opening.
  const q = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([x, z]) => corner(end([x * 0.49, 0, z * 0.27]), [0, 0, 0], [0.96, 0.94, 0.89], 0));
  o.index.push(q[0], q[1], q[2], q[0], q[2], q[3]);
  return o;
}
// The pack on the back: a rounded container with a flap, a pin, a handle and straps over the shoulders.
function pack() {
  const soft = (w, h, d, e) => net(10, 16, (u, v) => { const a = (u - 0.5) * PI, b = v * TAU, p = (x, k) => Math.sign(x) * Math.pow(Math.abs(x), k); return vec(p(Math.cos(a), e) * p(Math.cos(b), e) * w, p(Math.sin(a), e) * h, p(Math.cos(a), e) * p(Math.sin(b), e) * d); }, {closed: true});
  const at = (g, ...a) => g.applyMatrix4(put(...a)), NAVY = 0x232c47, strap = s => tube(new THREE.CatmullRomCurve3([vec(s * 0.17, 0.24, -0.02), vec(s * 0.25, 0.32, -0.22), vec(s * 0.29, 0.20, -0.52), vec(s * 0.27, -0.08, -0.60), vec(s * 0.33, -0.24, -0.32), vec(s * 0.22, -0.26, -0.04)]), 30, 0.030, 8);
  return painted([[soft(0.25, 0.30, 0.13, 0.55), NAVY], [at(soft(0.215, 0.13, 0.06, 0.5), 0, 0.12, 0.11), 0x2e3a5e], [at(soft(0.215, 0.12, 0.06, 0.5), 0, -0.14, 0.11), 0x2e3a5e], [at(new THREE.BoxGeometry(0.44, 0.02, 0.02), 0, -0.01, 0.155), 0xf08a1c], [at(torus(0.035, 0.010, 6, 14), 0, 0.02, 0.175), 0xc9ced6], [strap(-1), NAVY], [strap(1), NAVY], [at(torus(0.05, 0.016, 8, 14), 0.31, 0.02, -0.56, 0, 0.6), 0xe0342c]]);
}
// Parts in one colour each, for vfx/shaders/item.gdshader.
function painted(parts) {
  const o = {p: [], n: [], uv: [], c: [], index: []};
  for (const [geo, colour] of parts) {
    const at = o.p.length / 3, c = new THREE.Color(colour);
    o.p.push(...geo.attributes.position.array); o.n.push(...geo.attributes.normal.array);
    for (let i = 0; i < geo.attributes.position.count; i++) { o.uv.push(0.12, 0); o.c.push(c.r, c.g, c.b, 1); }
    o.index.push(...[...geo.index.array].map(i => at + i));
  }
  return o;
}

// ---- All of it ----
// Where each picture lies in items/plane.png: x, y, wide, high. The rest is white, for parts of one colour.
export const SHEET = {wide: 1024, high: 2048, hull: [0, 0, 1024, 512], wing: [0, 512, 1024, 512], tail: [0, 1024, 512, 512], fin: [512, 1024, 512, 512], cowl: [0, 1536, 512, 256]};
const plain = (geo, uv, hull) => {
  const a = geo.attributes, o = {p: [...a.position.array], n: [...a.normal.array], uv: [], uv2: [...a.finish.array], c: [], m: [...a.move.array], index: [...geo.index.array]};
  for (let i = 0; i < a.position.count; i++) { o.uv.push(...uv(a.uv.getX(i), a.uv.getY(i))); o.c.push(a.color.getX(i), a.color.getY(i), a.color.getZ(i), hull ? 1 : 0); }
  return o;
};
const white = () => [768 / SHEET.wide, 1700 / SHEET.high];
const onSheet = name => (u, v) => { const [x, y, w, h] = SHEET[name]; return [(x + 1 + u * (w - 2)) / SHEET.wide, (y + 1 + (1 - v) * (h - 2)) / SHEET.high]; };
const joined = parts => parts.reduce((all, o) => { const at = all.p.length / 3; for (const k of ['p', 'n', 'uv', 'uv2', 'c', 'm']) for (const v of o[k]) all[k].push(v); for (const i of o.index) all.index.push(at + i); return all; }, {p: [], n: [], uv: [], uv2: [], c: [], m: [], index: []});

export function models() {
  const skin = (name, geo, gloss) => plain(assemble([[geo, 0xffffff, gloss]]), onSheet(name), name === 'hull');
  const ailerons = (s, w) => [Math.abs(s) > 0.50 && Math.abs(s) < 0.90 ? Math.sign(s) * w : 0, 0, 0];
  const cowl = [[0.845, -3.20], [0.835, -3.70], [0.830, -3.98], [0.865, -4.12], [0.93, -4.09], [0.985, -3.94], [1.01, -3.70], [1.015, -3.45], [1.00, -3.20], [0.975, -3.02], [0.95, -2.90]].map((q, i, l) => [i / (l.length - 1), q]);
  const cone = new THREE.LatheGeometry([[0.001, 0.36], [0.05, 0.35], [0.11, 0.28], [0.155, 0.14], [0.165, -0.10]].map(([r, z]) => new THREE.Vector2(r, z)), 16).applyMatrix4(put(0, 0, -4.20, -PI / 2));
  const panes = []; for (let i = 0; i < 3; i++) { const [a, b] = SCREEN[i], [c, d] = SCREEN[i + 1]; for (const q of [a, c, b, c, d, b]) panes.push(q.x, q.y, q.z); }
  const glass = new THREE.BufferGeometry(); glass.setAttribute('position', new THREE.Float32BufferAttribute(panes, 3)); glass.computeVertexNormals();
  const disc = new THREE.CircleGeometry(1.70, 32);
  return {
    plane: joined([
      skin('hull', net(48, 36, (u, v) => hull(mix(NOSE, END, u), v * TAU - PI / 2), {closed: true}), 0.75),
      skin('wing', plate({half: 6.2, root: 2.35, tip: 1.65, y: -0.46, z: -0.75, rise: 0.085, move: ailerons}), 0.65),
      skin('tail', plate({half: 2.25, root: 1.40, tip: 1.05, y: 0.36, z: 4.62, thin: 0.75, round: 0.55, hinge: 0.52, along: 24, around: 14, move: (s, w) => [0, Math.abs(s) > 0.06 ? w : 0, 0]}), 0.6),
      skin('fin', plate({half: 1.95, root: 1.75, tip: 1.10, y: 0.18, z: 4.78, thin: 0.6, stand: true, from: 0, round: 0.55, hinge: 0.52, along: 20, around: 14, move: (s, w) => [0, 0, w]}), 0.6),
      // Nine small humps give the cylinder heads room.
      skin('cowl', net(24, 54, (u, v) => { const [r, z] = curve(cowl, u), a = v * TAU, hump = 0.045 * Math.pow(Math.max(0, Math.cos(a * 9 - PI * 4.5)), 3) * smooth(0.45, 0.62, u) * (1 - smooth(0.72, 0.88, u)); return vec(Math.cos(a) * (r + hump), Math.sin(a) * (r + hump), z); }, {closed: true, uv: (u, v) => [v, u]}), 0.8),
      plain(fittings(RED), white, false), plain(assemble([[cone, 0xdfe3e8, 0.9, 0.8]]), white, false)
    ]),
    plane_blades: plain(propeller(), white, false),
    plane_disc: {p: [...disc.attributes.position.array], n: [...disc.attributes.normal.array], index: [...disc.index.array]},
    plane_glass: {p: panes, n: [...glass.attributes.normal.array], index: panes.filter((_, i) => i % 3 === 0).map((_, i) => i)},
    chute: canopy(), chute_lines: rigging(), chute_pack: pack()
  };
}
