// The signs, flags, gates, coin, jetpack, magnet, shield and their rings, built from simple shapes. Sizes are metres,
// and everything faces +z, towards the camera. The owner chose these looks on 2026-12-31.
// Called by tools/bake_items.sh. Usage: node tools/items/models.mjs <output folder>
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
const T = createRequire(new URL('../web/package.json', import.meta.url))('three');

const PI = Math.PI, GLOW = 2;
const C = { snow: 0xf6fbff, steel: 0xb9c6d2, orange: 0xff7a1f, gold: 0xffc02e, goldLight: 0xffe27a, goldDark: 0xc97f10, blue: 0x1f6fe0, navy: 0x14264d,
  carbon: 0x232a36, cyan: 0x4fe3ff, rope: 0xe0c48e, canvas: 0xf0dfba, bamboo: 0xc9a45c, knot: 0x9a7836, ink: 0x3a1d12 };

/** Collects shapes with their colours. shine: 0 dull to 1 metal, GLOW stays bright at night. wave: how far a point blows in the wind. */
class Kit {
  p = []; n = []; c = []; a = [];
  add(geo, col, { at = [0, 0, 0], rot = [0, 0, 0], size = [1, 1, 1], shine = 0, wave } = {}) {
    const g = geo.index ? geo.toNonIndexed() : geo, P = g.attributes.position, N = g.attributes.normal, v = new T.Vector3();
    const m = new T.Matrix4().compose(new T.Vector3(...at), new T.Quaternion().setFromEuler(new T.Euler(...rot)), new T.Vector3(...size)), nm = new T.Matrix3().getNormalMatrix(m);
    for (let i = 0; i < P.count; i++) {
      v.fromBufferAttribute(P, i).applyMatrix4(m); this.p.push(v.x, v.y, v.z); this.a.push(shine, wave ? wave(v) : 0);
      v.fromBufferAttribute(N, i).applyMatrix3(nm).normalize(); this.n.push(v.x, v.y, v.z); this.c.push(col >> 16 & 255, col >> 8 & 255, col & 255);
    }
    return this;
  }
}

// Shapes
const box = (x, y, z) => new T.BoxGeometry(x, y, z), cyl = (b, h, t = b, s = 12) => new T.CylinderGeometry(t, b, h, s), ball = (r, s = 14) => new T.SphereGeometry(r, s, Math.ceil(s * .6));
const cap = (r, h, s = 14) => new T.CapsuleGeometry(r, h - 2 * r, 4, s), tor = (r, t, s = 24, k = 8) => new T.TorusGeometry(r, t, k, s);
const poly = pts => pts instanceof T.Shape ? pts : new T.Shape(pts.map(p => new T.Vector2(...p)));
const flat = pts => new T.ShapeGeometry(poly(pts));
const ext = (s, d, b = 0) => new T.ExtrudeGeometry(poly(s), { depth: d, bevelEnabled: b > 0, bevelSize: b, bevelThickness: b, bevelSegments: 2, curveSegments: 12 }).translate(0, 0, -d / 2);
const tube = (pts, r, closed = false, n = 24, k = 6) => new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p => new T.Vector3(...p)), closed), n, r, k, closed);
const ringPts = (n, r, a0 = PI / 2) => Array.from({ length: n }, (_, i) => [Math.cos(a0 + i * 2 * PI / n) * r, Math.sin(a0 + i * 2 * PI / n) * r]);
/** An outline that bulges forward. */
function dome(pts, h, rings = 5) {
  const p = [0, 0, h], ix = [], n = pts.length;
  for (let r = 1; r <= rings; r++) for (const q of pts) p.push(q[0] * r / rings, q[1] * r / rings, h * (1 - (r / rings) ** 2));
  for (let i = 0; i < n; i++) { const j = (i + 1) % n; ix.push(0, 1 + i, 1 + j);
    for (let r = 0; r < rings - 1; r++) { const a = 1 + r * n, b = a + n; ix.push(a + i, b + i, b + j, a + i, b + j, a + j); } }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); g.setIndex(ix); g.computeVertexNormals(); return g;
}
/** Cloth. "shape" bends its outline. */
function sheet(x0, x1, y0, y1, nx = 12, ny = 4, shape = (u, v) => [u, v]) {
  const g = new T.PlaneGeometry(1, 1, nx, ny), P = g.attributes.position;
  for (let i = 0; i < P.count; i++) { const [u, v] = shape(P.getX(i) + .5, P.getY(i) + .5); P.setXY(i, x0 + (x1 - x0) * u, y0 + (y1 - y0) * v); }
  return g;
}
const arrow = (x0, y0, x1, y1, w = .17, h = .42) => {
  const l = Math.hypot(x1 - x0, y1 - y0), a = (x1 - x0) / l, b = (y1 - y0) / l, q = (t, s) => [x0 + a * t - b * s, y0 + b * t + a * s];
  return [q(0, -w), q(l - h * 1.3, -w), q(l - h * 1.3, -h), q(l, 0), q(l - h * 1.3, h), q(l - h * 1.3, w), q(0, w)];
};
/** The picture on a sign: a ramp, a steep way down, or three arrows for a bend. */
function symbol(kind) {
  if (kind === 'jump') return [[[-1.65, -1], [.75, -1], [.75, .2], [.2, -.3], [-.6, -.72]], arrow(-.75, 0, 1.0, 1.15)];
  if (kind === 'drop') return [[[-1.65, -1], [1.65, -1], [.3, -.55], [-.75, .35], [-1.65, .55]], arrow(-.55, 1.1, 1.35, -.25)];
  const w = kind === 'left' ? -1 : 1;
  return [-1.25, 0, 1.25].map(x => { const a = [[-.55, 1], [0, 1], [.6, 0], [0, -1], [-.55, -1], [.05, 0]].map(p => [w * p[0] + x, p[1]]); return w < 0 ? a.reverse() : a; });
}
/** A pile of flat stones, deep enough for a slope. */
function cairn(k, x, s, seed) {
  [[-.3, .74, .3, .66, 0x7f8492], [.12, .62, .26, .55, 0x8b8f9c], [.5, .5, .22, .46, 0x767b8a], [.8, .36, .18, .34, 0x9a9da8], [1.04, .22, .13, .2, 0x82879a]].forEach(([y, a, b, c, col], i) =>
    k.add(new T.IcosahedronGeometry(1, 0), col, { at: [x + .05 * Math.sin(seed + i * 2), y * s, 0], rot: [0, seed + i * 1.3, .08 * (i % 2 ? 1 : -1)], size: [a * s, b * s, c * s] }));
  k.add(ball(.2, 8), C.snow, { at: [x, 1.17 * s, 0], size: [s, .4 * s, s] });
}
function star(k, r, at, a, b) {
  const o = ringPts(5, r), i = ringPts(5, r * .45, PI / 2 + PI / 5), h = r * .28;
  for (let n = 0; n < 5; n++) for (const [e, c, first] of [[i[n], a, true], [i[(n + 4) % 5], b, false]]) {
    const q = first ? [0, 0, h, ...o[n], 0, ...e, 0] : [0, 0, h, ...e, 0, ...o[n], 0];
    const g = new T.BufferGeometry().setAttribute('position', new T.Float32BufferAttribute(q, 3)); g.computeVertexNormals(); k.add(g, c, { at, shine: .5 });
  }
}

function sign(kind) { // painted canvas, laced to bamboo that stands in piles of stones
  const k = new Kit(), paint = kind === 'jump' ? 0xe2611c : kind === 'drop' ? 0x1b67b5 : 0xe0a015, wave = v => .12 * (1 - Math.abs(v.x) / 1.1);
  for (const x of [-1.25, 1.25]) {
    k.add(cyl(.075, 4.6, .065, 8), C.bamboo, { at: [x, 1.1, -.05], rot: [0, 0, -x * .03] }); cairn(k, x, .72, x + 3);
    for (const y of [.9, 1.8, 2.7]) k.add(cyl(.09, .05, .09, 8), C.knot, { at: [x * (1 - y * .012), y, -.05] });
    for (const y of [1.33, 3.02]) k.add(ball(.12, 8), C.rope, { at: [x * .97, y, 0] });
  }
  for (const y of [1.33, 3.02]) k.add(cyl(.06, 2.9, .06, 8), C.bamboo, { at: [0, y, -.02], rot: [0, 0, PI / 2] });
  k.add(sheet(-1.08, 1.08, 1.45, 2.9, 10, 4), C.canvas, { wave, at: [0, 0, .04] });
  for (const [a, b] of [[1.45, 1.63], [2.76, 2.9]]) k.add(sheet(-1.08, 1.08, a, b, 10, 1), paint, { wave, at: [0, 0, .06] });
  for (const q of symbol(kind)) k.add(flat(q), C.ink, { at: [0, 2.2, .075], size: [.47, .47, 1], wave });
  for (const x of [-1, -.6, -.2, .2, .6, 1]) for (const y of [1.39, 2.96]) k.add(tor(.075, .018, 8, 4), C.rope, { at: [x, y, 0], rot: [0, PI / 2, .3] });
  return k.add(cap(.07, 2.2, 8), C.snow, { at: [0, 3.1, 0], rot: [0, 0, PI / 2], size: [.8, 1, 1.3] });
}

function flag() { // a tall race flag with marks that reflect at night
  const k = new Kit(), wave = v => Math.max(0, v.x - .1) * .28;
  k.add(tube([[0, -1.2, 0], [0, 2, 0], [.02, 3.4, 0], [.22, 4.25, 0], [.75, 4.62, 0]], .045, false, 16), C.carbon).add(cyl(.42, .5, .36, 12), C.navy, { at: [0, -.13, 0] });
  const cut = (a, b) => (u, v) => { const t = a + (b - a) * v, e = Math.max(0, (t - .72) / .28) ** 2; return [e * .72 + u * (t > .72 ? 1.12 - .95 * e : 1.12 * (.72 + .28 * Math.min(1, t / .5))), t]; };
  for (const [a, b, c] of [[0, .3, C.navy], [.3, .38, C.snow], [.38, 1, C.orange]]) k.add(sheet(.04, 1.04, .75, 4.6, 8, 6, cut(a, b)), c, { wave });
  for (const z of [.02, -.02]) for (const y of [2.75, 3.15, 3.55]) k.add(flat([[-.28, -.12], [0, .13], [.28, -.12], [.28, .06], [0, .31], [-.28, .06]]), C.snow, { at: [.56, y, z], wave, shine: GLOW });
  return k;
}

function gate(best) { // a blown-up arch, as at a race. The one at the best distance has a star and a board for the number
  const k = new Kit(), pts = [[-7, -1.2, 0], [-7, 3, 0], [-6.7, 6, 0], [-5.2, 8.1, 0], [-2.5, 8.75, 0], [0, 8.85, 0], [2.5, 8.75, 0], [5.2, 8.1, 0], [6.7, 6, 0], [7, 3, 0], [7, -1.2, 0]];
  const curve = new T.CatmullRomCurve3(pts.map(p => new T.Vector3(...p)));
  for (let i = 0; i < 13; i++) k.add(tube([0, 1, 2, 3, 4].map(j => curve.getPointAt((i + j / 4) / 13).toArray()), i % 2 ? .82 : .88, false, 5, 12), i % 2 ? C.snow : best ? C.gold : C.orange, { shine: .12 });
  for (const x of [-7, 7]) k.add(box(2.3, 1.2, 2.3), C.navy, { at: [x, -.25, 0] });
  if (best) {
    star(k, 1.0, [0, 9.0, .84], C.snow, 0xffe9a8); k.add(ext([[-3.3, -.52], [3.3, -.52], [3.3, .52], [-3.3, .52]], .1, .05), C.navy, { at: [0, 7.6, .3] });
    for (const x of [-2.8, 2.8]) k.add(cyl(.05, .5, .05, 6), C.snow, { at: [x, 8.2, .3] });
  }
  return k;
}

function coin() { // about 130 are out at once, so this one stays small
  const k = new Kit(), edge = ringPts(24, 1).map(([x, y], i) => { const r = i % 2 ? .8 : .72; return [x * r, y * r]; });
  k.add(ext(edge, .13), C.gold, { shine: .5 }).add(cyl(.6, .19, .6, 20), C.goldDark, { rot: [PI / 2, 0, 0], shine: .35 });
  for (const q of [[[-.07, -.5], [.07, -.5], [.07, -.3], [-.07, -.3]], [[-.4, -.32], [.4, -.32], [0, .08]], [[-.32, -.08], [.32, -.08], [0, .28]], [[-.23, .15], [.23, .15], [0, .5]]])
    for (const back of [0, 1]) k.add(flat(q), C.goldLight, { at: [0, 0, back ? -.105 : .105], rot: [0, back * PI, 0], shine: .4 });
  return k;
}

function jet() { // a slim pack with two turbines. The flames start at x 0.36, y -0.45, z 0.12, see player/jet_pack.gd
  const k = new Kit();
  k.add(ext([[-.2, -.42], [.2, -.42], [.27, .2], [.12, .52], [-.12, .52], [-.27, .2]], .14, .05), C.carbon, { shine: .25 }).add(ext([[-.05, -.3], [.05, -.3], [.09, .3], [0, .4], [-.09, .3]], .04), C.cyan, { at: [0, 0, .14], shine: GLOW });
  for (const s of [-1, 1]) {
    const x = s * .36, w = [[0, .22], [.62, -.12], [.7, -.36], [.5, -.3], [0, -.16]].map(p => [p[0] * s, p[1]]); if (s < 0) w.reverse();
    k.add(ext(w, .05, .02), C.orange, { at: [s * .2, .05, .02] }).add(ext(w.map(p => [p[0] * .97, p[1] * .3 - .2]), .06, .02), C.snow, { at: [s * .2, .02, .02] });
    k.add(cyl(.14, .5, .165, 18), C.navy, { at: [x, -.08, .12], shine: .4 }).add(tor(.155, .03, 18, 6), C.snow, { at: [x, .17, .12], rot: [PI / 2, 0, 0] }).add(cyl(.13, .02, .13, 14), 0x0a0f1a, { at: [x, .17, .12] })
      .add(cyl(.05, .14, 0, 10), C.steel, { at: [x, .2, .12], shine: .9 }).add(cyl(.15, .12, .13, 18), C.steel, { at: [x, -.38, .12], shine: .9 }).add(cyl(.12, .02, .12, 14), C.cyan, { at: [x, -.44, .12], shine: GLOW });
  }
  return k;
}
const flame = () => new Kit().add(cyl(0, 1.1, .2, 14), 0x35b6ff, { at: [0, -.55, 0], shine: GLOW }).add(cyl(0, .65, .12, 12), 0xe6fbff, { at: [0, -.3, .09], shine: GLOW });

function magnet() {
  const u = (R, r, leg) => { const s = new T.Shape(); s.moveTo(R, -leg); s.lineTo(R, 0); s.absarc(0, 0, R, 0, PI, false); s.lineTo(-R, -leg); s.lineTo(-r, -leg); s.lineTo(-r, 0); s.absarc(0, 0, r, PI, 0, true); s.lineTo(r, -leg); return s; };
  const k = new Kit().add(ext(u(.88, .46, .4), .24, .07), C.navy, { shine: .3, at: [0, .05, 0] }).add(ext(u(.76, .6, .4), .42), C.orange, { shine: GLOW, at: [0, .05, 0] });
  for (const x of [-.67, .67]) { k.add(ext([[-.21, -.17], [.21, -.17], [.21, .17], [-.21, .17]], .24, .07), C.snow, { at: [x, -.57, 0] }); for (const y of [-.52, -.65]) k.add(box(.58, .05, .42), C.cyan, { at: [x, y, 0], shine: GLOW }); }
  return k;
}

function shield() {
  const s = new T.Shape(); s.moveTo(0, .95); s.quadraticCurveTo(.4, .93, .82, .74); s.lineTo(.82, .05); s.quadraticCurveTo(.76, -.7, 0, -1.12); s.quadraticCurveTo(-.76, -.7, -.82, .05); s.lineTo(-.82, .74); s.quadraticCurveTo(-.4, .93, 0, .95);
  const edge = s.getSpacedPoints(36).slice(0, -1).map(p => [p.x, p.y]).reverse();
  return new Kit().add(dome(edge, .3), C.blue, { shine: .25 }).add(tube(edge.map(p => [...p, 0]), .075, true, 60), C.steel, { shine: .9 })
    .add(ext([[-.58, -.3], [-.2, .3], [-.02, .06], [.2, .42], [.58, -.3]], .1, .015), C.snow, { at: [0, .02, .26] }).add(ext([[-.5, -.42], [.5, -.42], [.4, -.54], [-.4, -.54]], .1, .01), C.snow, { at: [0, .02, .2] })
    .add(flat([[.2, .42], [.08, .22], [.2, .1], [.3, .24]]), 0x9cc4f2, { at: [0, .02, .33] });
}

// The rings that mark a waiting pickup from far away.
const lightRing = (r, a, b) => { const k = new Kit().add(tor(r, .09, 36), a, { shine: GLOW }); for (let i = 0; i < 3; i++) k.add(new T.TorusGeometry(r + .17, .045, 6, 14, 1.3), b, { rot: [0, 0, i * 2 * PI / 3], shine: GLOW }); return k; };
const steelRing = r => { const k = new Kit().add(tor(r, .11, 32), 0xdfe9f2, { shine: .4 }); for (let i = 0; i < 4; i++) k.add(new T.TorusGeometry(r, .16, 8, 8, .42), C.blue, { rot: [0, 0, i * PI / 2 - .21] }); return k; };

const ALL = { sign_jump: () => sign('jump'), sign_left: () => sign('left'), sign_right: () => sign('right'), sign_drop: () => sign('drop'), flag, gate_start: () => gate(false), gate_best: () => gate(true),
  coin, jet, flame, magnet, shield, ring_jet: () => lightRing(1.9, 0xffc62e, C.orange), ring_magnet: () => lightRing(1.4, 0xbdf3ff, C.cyan), ring_shield: () => steelRing(1.4) };
for (const [name, make] of Object.entries(ALL)) { const k = make(); fs.writeFileSync(path.join(process.argv[2], name + '.json'), JSON.stringify({ p: k.p.map(v => +v.toFixed(5)), n: k.n.map(v => +v.toFixed(4)), c: k.c, a: k.a.map(v => +v.toFixed(4)) })); }
