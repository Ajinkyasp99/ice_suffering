// The shapes of the hot air balloon. The owner chose this look on 2026-12-31 from a preview.
// Built like a real one: 24 cloth gores between load tapes, a skirt that shields the flame, steel cables, a burner frame on
// padded poles, a woven basket and a rope ladder. The floor of the basket is y = 0, and the ladder hangs on the +z side.
import { createRequire } from 'node:module';
const THREE = createRequire(new URL('../web/package.json', import.meta.url))('three');
THREE.ColorManagement.enabled = false;
const V3 = THREE.Vector3, vec = (x, y, z) => new V3(x, y, z);
const TAU = Math.PI * 2, PI = Math.PI;
const clamp = (v, a = 0, b = 1) => Math.min(Math.max(v, a), b), mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const put = (x, y, z, rx = 0, ry = 0, rz = 0, sx = 1, sy = sx, sz = sx) => new THREE.Matrix4().compose(vec(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')), vec(sx, sy, sz));

// These numbers are also in player/balloon_model.gd, player/rope_ladder.gd and player/balloon_ride.gd.
const GORES = 24, FRAME_Y = 3.35, MOUTH_Y = 5.55, RIM = 1.3, BASKET = { x: 1.32, z: 1.17 }, GAP = 0.34, RUNGS = 22, HALF = 0.31;
const PROFILE = new THREE.CatmullRomCurve3([[2.0, 0], [3.15, 2.0], [4.62, 4.5], [6.10, 7.1], [7.15, 9.4], [7.6, 11.5], [7.32, 13.5], [6.15, 15.3], [4.1, 16.55], [1.9, 17.05], [0.02, 17.15]].map(p => vec(p[0], p[1], 0)), false, 'centripetal');

// Collects corners. Each part is [shape, colour or (x, y, z) => colour, {at, shine, kind, sways, uv}].
function assemble(parts) {
  const out = { p: [], n: [], uv: [], uv2: [], c: [], index: [] }, c = new THREE.Color();
  for (const [shape, colour, { at = null, shine = 0, kind = 0, sways = false } = {}] of parts) {
    const from = shape.attributes.position, own = Array.from({ length: from.count }, (_, i) => typeof colour === 'function' ? colour(from.getX(i), from.getY(i), from.getZ(i)) : colour);
    const g = at ? shape.clone().applyMatrix4(at) : shape, start = out.p.length / 3, { position: P, normal: N, uv: U } = g.attributes;
    for (let i = 0; i < P.count; i++) {
      out.p.push(P.getX(i), P.getY(i), P.getZ(i)); out.n.push(N.getX(i), N.getY(i), N.getZ(i)); out.uv.push(U && kind ? U.getX(i) : shine, U && kind ? U.getY(i) : 0); out.uv2.push(shine, kind);
      c.set(own[i]); out.c.push(c.r, c.g, c.b, sways ? 0 : 1);
    }
    const index = g.index ? [...g.index.array] : [...Array(P.count).keys()];
    // Godot wants the corners of a front side the other way round.
    for (let i = 0; i < index.length; i += 3) out.index.push(start + index[i], start + index[i + 2], start + index[i + 1]);
  }
  return out;
}
const tidy = shape => { for (const k of ['p', 'n', 'uv', 'uv2', 'c']) shape[k] = shape[k].map(v => +v.toFixed(5)); return shape; };

// ---- The cloth ----
// uv: which gore, and how far up. uv2: radius, and 1 for the skirt.
function bag() {
  const PER = 4, AROUND = GORES * PER, UP = 46, line = PROFILE.getSpacedPoints(UP * 2), out = { p: [], n: [], uv: [], uv2: [], c: [], index: [] };
  const at = (i, j) => {
    const k = clamp(j * 2, 0, UP * 2), lo = Math.floor(k), hi = Math.min(UP * 2, lo + 1), r = mix(line[lo].x, line[hi].x, k - lo), y = mix(line[lo].y, line[hi].y, k - lo), a = i / AROUND * TAU, f = ((i / PER) % 1 + 1) % 1, s = k / UP / 2;
    // The cloth swells out between two tapes.
    const swell = 0.125 * r * TAU / GORES * Math.pow(Math.sin(PI * f), 0.8) * smooth(0, 0.16, s) * smooth(1, 0.86, s);
    return vec(Math.sin(a) * (r + swell), y, Math.cos(a) * (r + swell));
  };
  for (let j = 0; j <= UP; j++) for (let i = 0; i <= AROUND; i++) {
    const p = at(i, j), n = at(i + 0.5, j).sub(at(i - 0.5, j)).cross(at(i, j + 0.5).sub(at(i, j - 0.5))).normalize();
    if (j === UP) n.set(0, 1, 0);
    out.p.push(p.x, p.y, p.z); out.n.push(n.x, n.y, n.z); out.uv.push(i / PER, j / UP); out.uv2.push(line[j * 2].x, 0); out.c.push(1, 1, 1, 1);
    if (j < UP && i < AROUND) { const a = j * (AROUND + 1) + i, b = a + AROUND + 1; out.index.push(a, b, a + 1, a + 1, b, b + 1); }
  }
  // The skirt, a little wavy.
  const SIDES = 48, ROWS = 3, start = out.p.length / 3, ring = (i, j) => { const a = i / SIDES * TAU, v = j / ROWS, y = -0.72 + 0.72 * v, k = 1 + 0.018 * Math.cos(a * 24) + 0.012 * Math.sin(a * 17 + y * 3); return vec(Math.sin(a) * mix(1.8, 2.0, v) * k, y, Math.cos(a) * mix(1.8, 2.0, v) * k); };
  for (let j = 0; j <= ROWS; j++) for (let i = 0; i <= SIDES; i++) {
    const p = ring(i, j), n = vec(p.x, 0.25, p.z).normalize(); out.p.push(p.x, p.y, p.z); out.n.push(n.x, n.y, n.z); out.uv.push(i / SIDES * GORES, 0); out.uv2.push(2, 1); out.c.push(1, 1, 1, 1);
    if (j < ROWS && i < SIDES) { const a = start + j * (SIDES + 1) + i, b = a + SIDES + 1; out.index.push(a, b, a + 1, a + 1, b, b + 1); }
  }
  return out;
}

// A strip that runs round a rectangle with round corners. rows: [grow, y] from bottom to top. Its uv is in metres.
function roundStrip(x, z, r, rows, per = 5) {
  const line = [];
  for (const [cx, cz, a0] of [[x - r, z - r, 0], [-(x - r), z - r, PI / 2], [-(x - r), -(z - r), PI], [x - r, -(z - r), PI * 1.5]]) for (let i = 0; i <= per; i++) { const a = a0 + i / per * PI / 2; line.push([cx, cz, Math.cos(a), Math.sin(a)]); }
  line.push(line[0]);
  const pos = [], uv = [], index = [], n = line.length; let go = 0;
  const long = line.map((p, i) => { if (i) { const o = line[i - 1]; go += Math.hypot(p[0] + p[2] * r - o[0] - o[2] * r, p[1] + p[3] * r - o[1] - o[3] * r); } return go; });
  rows.forEach(([grow, y], j) => line.forEach((p, i) => { pos.push(p[0] + p[2] * (r + grow), y, p[1] + p[3] * (r + grow)); uv.push(long[i], y); if (j < rows.length - 1 && i < n - 1) { const k = j * n + i; index.push(k, k + n, k + 1, k + 1, k + n, k + n + 1); } }));
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(index); g.computeVertexNormals();
  return g;
}
const tube = (r, points, long, sides = 6) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points), long, r, sides);
const bar = (a, b, r, sides = 6) => { const w = b.clone().sub(a), g = new THREE.CylinderGeometry(r, r, w.length(), sides, 1, true); return g.applyMatrix4(new THREE.Matrix4().compose(a.clone().addScaledVector(w, 0.5), new THREE.Quaternion().setFromUnitVectors(vec(0, 1, 0), w.normalize()), vec(1, 1, 1))); };

// ---- The basket, the burner and the cables ----
// uv: metres on the wicker, or shine. uv2: shine, and 1 for wicker. COLOR.a: 0 for what sways with the cloth.
function gear() {
  const parts = [], corners = [[1, 1], [-1, 1], [-1, -1], [1, -1]].map(([x, z]) => vec(x * 0.92, 0, z * 0.82)), F = FRAME_Y, hang = { shine: 0.8, sways: true, at: put(0, F, 0) }, steel = { shine: 0.85 };
  for (let i = 0; i < GORES; i++) {
    const a = i / GORES * TAU, m = vec(Math.sin(a) * 2.0, MOUTH_Y - F + 0.02, Math.cos(a) * 2.0), c = corners.reduce((p, q) => q.distanceTo(m) < p.distanceTo(m) ? q : p);
    parts.push([bar(c.clone().setY(0.05), m, 0.018, 4), 0x5a6470, { ...hang, shine: 0.4 }]);
  }
  for (const c of corners) parts.push([new THREE.TorusGeometry(0.09, 0.028, 5, 10).applyMatrix4(put(c.x, 0.10, c.z, 0, PI / 4)), 0xc8d0d8, hang]);
  parts.push([new THREE.TorusGeometry(2.0, 0.035, 5, 48).applyMatrix4(put(0, MOUTH_Y - F, 0, PI / 2)), 0x39414c, { ...hang, shine: 0.3 }]);
  // Two cans with a coil that warms the gas, on a frame of steel tube.
  parts.push([roundStrip(0.92, 0.82, 0.16, [[0.0, -0.045], [0.045, 0], [0, 0.045], [-0.045, 0], [0, -0.045]], 4), 0x8f99a5, { ...steel, at: put(0, F, 0) }]);
  for (const s of [-1, 1]) {
    const x = s * 0.30;
    parts.push([bar(vec(x, F, -0.82), vec(x, F, 0.82), 0.032), 0x8f99a5, steel], [new THREE.CylinderGeometry(0.21, 0.17, 0.46, 14, 1, true), 0xb9c2cc, { ...steel, at: put(x, F + 0.24, 0) }], [new THREE.CylinderGeometry(0.17, 0.17, 0.10, 12), 0x4d5660, { ...steel, at: put(x, F + 0.02, 0) }], [new THREE.CylinderGeometry(0.055, 0.075, 0.20, 8), 0x2a2f36, { shine: 0.3, at: put(x, F - 0.12, 0) }], [new THREE.BoxGeometry(0.05, 0.035, 0.34), 0xd3222a, { shine: 0.2, at: put(x, F - 0.20, 0.13, 0.25) }]);
    for (let i = 0; i < 5; i++) parts.push([new THREE.TorusGeometry(0.225, 0.027, 5, 16), i % 2 ? 0xd9b27a : 0xc79a5c, { ...steel, at: put(x, F + 0.08 + i * 0.082, 0, PI / 2) }]);
    // Fuel bottles inside, with straps, and black hoses up the poles.
    const b = s * 0.88, z = -0.74;
    parts.push([new THREE.CylinderGeometry(0.25, 0.25, 0.95, 14, 1, true), 0xc3ccd5, { ...steel, at: put(b, 0.53, z) }], [new THREE.SphereGeometry(0.25, 14, 5, 0, TAU, 0, PI / 2), 0xc3ccd5, { ...steel, at: put(b, 1.0, z, 0, 0, 0, 1, 0.55, 1) }], [new THREE.CylinderGeometry(0.257, 0.257, 0.07, 14, 1, true), 0x7a2b20, { at: put(b, 0.75, z) }], [new THREE.CylinderGeometry(0.05, 0.05, 0.16, 8), 0xd2a13c, { ...steel, at: put(b, 1.2, z) }]);
  }
  // The cord that the rider pulls to burn.
  parts.push([bar(vec(0.30, F - 0.20, 0.02), vec(0.30, 2.66, 0.02), 0.012, 4), 0xe8d3a2], [new THREE.CylinderGeometry(0.035, 0.035, 0.16, 8), 0xd3222a, { shine: 0.2, at: put(0.30, 2.62, 0.02) }]);
  for (const c of corners) {
    const a = vec(c.x * 1.24, RIM - 0.1, c.z * 1.24), b = vec(c.x, F - 0.04, c.z), mid = (u, o = 0) => a.clone().lerp(b, u).multiply(vec(1 + 0.05 * Math.sin(PI * u) + o, 1, 1 + 0.05 * Math.sin(PI * u) + o));
    // Padded leather, laced along its length.
    parts.push([tube(0.075, [mid(0), mid(0.3), mid(0.6), mid(1)], 12, 8), (x, y) => Math.abs(((y * 3.2) % 1 + 1) % 1 - 0.5) > 0.42 ? 0x5a3520 : 0x7b4a2a]);
    if (a.z < 0) parts.push([tube(0.030, [vec(Math.sign(a.x) * 0.88, 1.25, -0.74), mid(0.25, 0.10), mid(0.7, 0.09), vec(Math.sign(a.x) * 0.34, F - 0.10, -0.05)], 14, 5), 0x1c1f24, { shine: 0.25 }]);
  }
  // Leather on the rim and round the foot of the basket, wooden runners, and rope handles.
  const { x: bx, z: bz } = BASKET, loop = []; for (let i = 0; i <= 8; i++) { const a = i / 8 * TAU; loop.push([Math.cos(a) * 0.105, RIM + Math.sin(a) * 0.085]); }
  parts.push([roundStrip(bx, bz, 0.30, loop), 0x8a5230, { shine: 0.12 }], [roundStrip(bx, bz, 0.30, [[-0.03, 0.0], [0.03, 0.02], [0.035, 0.22], [0.0, 0.25]]), 0x6b4022]);
  for (const x of [-0.8, 0, 0.8]) parts.push([new THREE.BoxGeometry(0.16, 0.12, bz * 2 + 0.05), 0x9a6b3c, { at: put(x, -0.05, 0) }]);
  parts.push([new THREE.BoxGeometry(bx * 2 - 0.12, 0.05, bz * 2 - 0.12), 0x7d5733, { at: put(0, 0.05, 0) }]);
  for (const z of [-1, 1]) for (const x of [-0.72, 0.72]) parts.push([tube(0.032, [vec(x - 0.2, 0.86, z * (bz + 0.02)), vec(x - 0.13, 0.72, z * (bz + 0.10)), vec(x + 0.13, 0.72, z * (bz + 0.10)), vec(x + 0.2, 0.86, z * (bz + 0.02))], 8, 5), 0xd2b27c]);
  parts.push([roundStrip(bx, bz, 0.30, [[-0.03, 0.03], [0.0, 0.3], [0.015, 0.7], [0.0, 1.0], [0.0, RIM]]), 0xffffff, { kind: 1 }]);
  return assemble(parts);
}

// ---- The flames: two flat pieces that turn to the camera ----
// p: across -1 to 1, and up 0 to 1. uv: where it begins. uv2: a number that keeps the two out of step.
function flame() {
  const out = { p: [], n: [], uv: [], uv2: [], c: [], index: [] };
  for (const s of [-1, 1]) {
    const k = out.p.length / 3;
    for (const y of [0, 0.5, 1]) for (const x of [-1, 1]) { out.p.push(x, y, 0); out.n.push(0, 0, 1); out.uv.push(s * 0.30, 0.42); out.uv2.push(0.35 + 0.3 * s, 0); out.c.push(1, 1, 1, 1); }
    for (const j of [0, 2]) out.index.push(k + j, k + j + 1, k + j + 2, k + j + 1, k + j + 3, k + j + 2);
  }
  return out;
}

// ---- The ladder: straight here, and bent along the hanging rope by the shader ----
// p: across, along the ladder and away from it, from the middle of a rung or rope. uv: how far down, as a share of the
// ladder for the ropes and in metres for the rungs. uv2.x: 0 rope, 1 rung, 2 the roll that is still tied up.
function ladder() {
  const CUTS = 40, SIDES = 6, out = { p: [], n: [], uv: [], uv2: [], c: [], index: [] }, c = new THREE.Color();
  for (const s of [-1, 1]) {
    const start = out.p.length / 3;
    for (let j = 0; j <= CUTS; j++) for (let i = 0; i <= SIDES; i++) {
      const a = i / SIDES * TAU, x = Math.cos(a), z = Math.sin(a);
      out.p.push(s * HALF + x * 0.042, 0, z * 0.042); out.n.push(x, 0, z); out.uv.push(j / CUTS, i / SIDES); out.uv2.push(0, 0); c.set(0xd0b27a); out.c.push(c.r, c.g, c.b, 1);
      if (j < CUTS && i < SIDES) { const k = start + j * (SIDES + 1) + i, m = k + SIDES + 1; out.index.push(k, k + 1, m, k + 1, m + 1, m); }
    }
  }
  const add = (parts, depth, kind) => {
    const got = assemble(parts), start = out.p.length / 3;
    out.p.push(...got.p); out.n.push(...got.n); out.c.push(...got.c); got.index.forEach(i => out.index.push(start + i));
    for (let i = 0; i < got.p.length / 3; i++) { out.uv.push(depth, 0); out.uv2.push(kind, 0); }
  };
  const flat = put(0, 0, 0, 0, 0, PI / 2), wood = new THREE.CylinderGeometry(0.047, 0.047, HALF * 2 + 0.16, 8, 2);
  for (let j = 1; j <= RUNGS; j++) add([[wood, j % 3 ? 0xb98148 : 0xa8733c, { at: flat }], ...[-1, 1].map(s => [new THREE.SphereGeometry(0.072, 8, 5), 0xc9a970, { at: put(s * HALF, -0.01, 0, 0, 0, 0, 0.85, 1.05, 1) }])], j * GAP, 1);
  add([...Array(7)].map((_, i) => { const a = i * 0.95, r = 0.10 + i * 0.026; return [new THREE.CylinderGeometry(0.047, 0.047, HALF * 2 + 0.14, 7), i % 2 ? 0xb98148 : 0x9c6a38, { at: put(0, Math.cos(a) * r, Math.sin(a) * r, 0, 0, PI / 2) }]; }).concat([-1, 1].map(s => [new THREE.TorusGeometry(0.21, 0.075, 6, 12), 0xc9a970, { at: put(s * HALF, 0, 0, 0, PI / 2, 0) }])), 0, 2);
  return out;
}

// Pieces of rope from y = 0 to 1, for the small balloon and for the ride of the rider, and the peg in the ice that holds the small balloon.
const piece = colour => () => assemble([[new THREE.CylinderGeometry(1, 1, 1, 6, 1, true), colour, { at: put(0, 0.5, 0) }]]);
const peg = () => assemble([[new THREE.CylinderGeometry(0.055, 0.04, 0.62, 8), 0x8a5a2c, { at: put(0, 0.18, 0, 0, 0, 0.12) }], [new THREE.CylinderGeometry(0.075, 0.075, 0.07, 8), 0x5a3a1c, { at: put(-0.035, 0.47, 0, 0, 0, 0.12) }], [new THREE.TorusGeometry(0.075, 0.022, 5, 10), 0xe8d3a2, { at: put(-0.02, 0.35, 0, PI / 2) }]]);

export const models = () => Object.fromEntries(Object.entries({ balloon_bag: bag, balloon_gear: gear, balloon_flame: flame, balloon_ladder: ladder, balloon_cord: piece(0xe8d3a2), balloon_rope: piece(0xe64554), balloon_peg: peg }).map(([name, make]) => [name, tidy(make())]));
