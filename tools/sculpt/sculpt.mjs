// Soft shapes that melt into each other, turned into one skin with colours, soft shadow and bones.
// The same method as tools/godot/bake_characters.gd, with parts of different fineness.
export const V = {
  add: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]],
  sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]],
  mul: (a, s) => [a[0] * s, a[1] * s, a[2] * s],
  dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: a => Math.hypot(a[0], a[1], a[2]),
  norm: a => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; },
  mix: (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t],
};
const clamp = (x, a, b) => Math.min(b, Math.max(a, x));
export const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
export const dark = (c, t) => c.map(x => x * (1 - t));
export const light = (c, t) => c.map(x => x + (1 - x) * t);
export const mixc = (a, b, t) => a.map((x, i) => x + (b[i] - x) * t);
// Rows of a turn: euler x, then y, then z.
function basis([x, y, z]) {
  const [cx, sx, cy, sy, cz, sz] = [Math.cos(x), Math.sin(x), Math.cos(y), Math.sin(y), Math.cos(z), Math.sin(z)];
  return [[cy * cz, -cy * sz, sy], [cx * sz + sx * sy * cz, cx * cz - sx * sy * sz, -sx * cy], [sx * sz - cx * sy * cz, sx * cz + cx * sy * sz, cx * cy]];
}
function along(way) { // turns up into way
  const y = V.norm(way), h = Math.abs(y[1]) > 0.99 ? [1, 0, 0] : [0, 1, 0];
  const x = V.norm(V.cross(h, y)), z = V.cross(x, y);
  return [[x[0], y[0], z[0]], [x[1], y[1], z[1]], [x[2], y[2], z[2]]];
}
const noise3 = (() => {
  const h = (x, y, z) => { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s); };
  return (x, y, z) => {
    const i = [x, y, z].map(Math.floor), f = [x - i[0], y - i[1], z - i[2]].map(t => t * t * (3 - 2 * t));
    let r = 0;
    for (let k = 0; k < 8; k++) {
      const a = k & 1, b = k >> 1 & 1, c = k >> 2;
      r += h(i[0] + a, i[1] + b, i[2] + c) * (a ? f[0] : 1 - f[0]) * (b ? f[1] : 1 - f[1]) * (c ? f[2] : 1 - f[2]);
    }
    return r;
  };
})();
export { noise3 };
const melt = (a, b, k) => { const h = Math.max(Math.abs(k) - Math.abs(a - b), 0) / Math.abs(k); return k > 0 ? Math.min(a, b) - h * h * k * 0.25 : Math.max(a, b) + h * h * -k * 0.25; };

class Shape {
  constructor(o) { Object.assign(this, { melt: 0.03, seam: 0, every: 0.085, shine: 0, ribs: 0, bump: 0, bumpAt: 20 }, o); }
  far(q) {
    const d0 = q[0] - this.at[0], d1 = q[1] - this.at[1], d2 = q[2] - this.at[2], m = this.m;
    let x = m[0][0] * d0 + m[1][0] * d1 + m[2][0] * d2, y = m[0][1] * d0 + m[1][1] * d1 + m[2][1] * d2, z = m[0][2] * d0 + m[1][2] * d1 + m[2][2] * d2;
    let least = 1;
    if (this.scale) { x /= this.scale[0]; y /= this.scale[1]; z /= this.scale[2]; least = Math.min(...this.scale); }
    let d; const s = this.size;
    switch (this.kind) {
      case 'ball': { const a = Math.hypot(x / s[0], y / s[1], z / s[2]), b = Math.hypot(x / (s[0] * s[0]), y / (s[1] * s[1]), z / (s[2] * s[2])); d = b > 1e-6 ? a * (a - 1) / b : -Math.min(...s); break; }
      case 'cone': {
        const L = this.length, sl = (s[0] - s[1]) / L, c = Math.sqrt(Math.max(0, 1 - sl * sl)), r = Math.hypot(x, z), k = -sl * r + c * y;
        d = k < 0 ? Math.hypot(r, y) - s[0] : k > c * L ? Math.hypot(r, y - L) - s[1] : c * r + sl * y - s[0];
        if (this.seam) d += this.seam * Math.pow(Math.abs(Math.cos((q[1] * 0 + y) / this.every * Math.PI)), 6);
        break;
      }
      case 'box': { const r = this.round, e = [Math.abs(x) - s[0] + r, Math.abs(y) - s[1] + r, Math.abs(z) - s[2] + r]; d = Math.hypot(Math.max(e[0], 0), Math.max(e[1], 0), Math.max(e[2], 0)) + Math.min(Math.max(...e), 0) - r; break; }
      case 'ring': { const r = Math.hypot(x, z) - s[0]; d = (Math.hypot(r, y * s[1] / s[2]) - s[1]) * Math.min(1, s[2] / s[1]); if (this.ribs) d += 0.0022 * Math.cos(Math.atan2(z, x) * this.ribs); break; }
    }
    d *= least;
    if (this.bump) d += this.bump * (noise3(q[0] * this.bumpAt, q[1] * this.bumpAt, q[2] * this.bumpAt) - 0.5) * 2;
    if (this.cut) for (const [n, w] of this.cut) d = Math.max(d, V.dot(q, n) - w);
    if (this.dig) for (const h of this.dig) d = melt(d, -h.far(q), -0.006);
    return d;
  }
}

export class Sculpt {
  static coarse = 1;
  constructor() { this.bones = []; this.p = []; this.n = []; this.c = []; this.f = []; this.b = []; this.w = []; this.i = []; this.shapes = []; this.paints = []; this.all = []; this.bone = 0; this.reach = 0.02; }
  newBone(name, parent, at) { this.bones.push({ name, parent: this.bones.findIndex(b => b.name === parent), at }); this.bone = this.bones.length - 1; return this; }
  use(name) { this.bone = this.bones.findIndex(b => b.name === name); if (this.bone < 0) throw Error('no bone ' + name); return this; }
  #add(o) { const s = new Shape({ bone: this.bone, ...o }); this.shapes.push(s); return s; }
  ball(at, size, colour, o = {}) { return this.#add({ kind: 'ball', at, size, colour, m: basis(o.turn || [0, 0, 0]), name: 'a', ...o }); }
  cone(a, b, r0, r1, colour, o = {}) { const way = V.sub(b, a); let L = V.len(way); if (o.scale && o.scale[1] !== 1) throw Error('y'); return this.#add({ kind: 'cone', at: a, size: [r0, r1], length: Math.max(L, Math.abs(r0 - r1) * 1.01), colour, m: o.turned || along(way), name: 'a', ...o }); }
  // A chain of cones.
  limb(points, radii, colour, o = {}) { for (let i = 0; i < points.length - 1; i++) this.cone(points[i], points[i + 1], radii[i], radii[i + 1], colour, o); }
  box(at, half, round, colour, o = {}) { return this.#add({ kind: 'box', at, size: half, round, colour, m: basis(o.turn || [0, 0, 0]), name: 'a', ...o }); }
  ring(at, r, thick, high, colour, o = {}) { return this.#add({ kind: 'ring', at, size: [r, thick, high], colour, m: basis(o.turn || [0, 0, 0]), name: 'a', ...o }); }
  // Colours the inside of a ball on shapes with this name. soft: width of the edge.
  paint(on, at, size, colour, soft = 0.004, turn = [0, 0, 0], shine) { this.paints.push(new Shape({ kind: 'ball', at, size, colour, m: basis(turn), name: on, melt: soft, shine })); }
  hollow(at, size, turn = [0, 0, 0]) { return new Shape({ kind: 'ball', at, size, m: basis(turn), name: 'h' }); }

  // Turns the shapes so far into skin with this fineness, and starts a new part.
  // tidy: function (at, out, colour) that can change the colour of a point.
  carve(cell, tidy) {
    cell *= Sculpt.coarse;
    const S = this.shapes, P = this.paints; this.shapes = []; this.all.push(...S);
    const far = (at, L) => { let a = 9; for (const s of L) { const d = s.far(at); a = s.melt <= 0 ? Math.min(a, d) : melt(a, d, s.melt); } return a; };
    const slope = (at, L) => { const e = cell * 0.12, f = (x, y, z) => far([at[0] + x * e, at[1] + y * e, at[2] + z * e], L), a = f(1, -1, -1), b = f(-1, -1, 1), c = f(-1, 1, -1), d = f(1, 1, 1); return V.norm([a - b - c + d, -a - b + c + d, -a + b - c + d]); };
    let lo = [9, 9, 9], hi = [-9, -9, -9];
    for (const s of S) {
      const r = (s.kind === 'ring' ? s.size[0] + s.size[1] + s.size[2] : s.kind === 'box' ? V.len(s.size) : Math.max(...s.size)) * (s.scale ? Math.max(...s.scale) : 1) + (s.bump || 0) + 0.03;
      const ends = s.kind === 'cone' ? [s.at, V.add(s.at, [s.m[0][1] * s.length, s.m[1][1] * s.length, s.m[2][1] * s.length])] : [s.at];
      for (const e of ends) for (let k = 0; k < 3; k++) { lo[k] = Math.min(lo[k], e[k] - r); hi[k] = Math.max(hi[k], e[k] + r); }
    }
    const B = 6, blocks = [0, 1, 2].map(k => Math.ceil((hi[k] - lo[k]) / (cell * B)) + 1), G = blocks.map(b => b * B + 1);
    const field = new Float32Array(G[0] * G[1] * G[2]).fill(NaN), id = (x, y, z) => x + G[0] * (y + G[1] * z);
    const reach = cell * B * 0.87, busy = [];
    for (let bz = 0; bz < blocks[2]; bz++) for (let by = 0; by < blocks[1]; by++) for (let bx = 0; bx < blocks[0]; bx++) {
      const mid = [bx, by, bz].map((b, k) => lo[k] + (b + 0.5) * cell * B), ds = S.map(s => s.far(mid));
      if (Math.min(...ds) > reach * 1.35 + 0.05) continue;
      const near = S.filter((s, i) => ds[i] < reach * 2 + 0.12);
      busy.push([bx, by, bz, near]);
      for (let z = 0; z <= B; z++) for (let y = 0; y <= B; y++) for (let x = 0; x <= B; x++) {
        const gx = bx * B + x, gy = by * B + y, gz = bz * B + z, n = id(gx, gy, gz);
        if (Number.isNaN(field[n])) field[n] = far([lo[0] + gx * cell, lo[1] + gy * cell, lo[2] + gz * cell], near);
      }
    }
    const first = this.p.length / 3, pointOf = new Map(), nears = [], stride = [1, G[0], G[0] * G[1]], shades = [], border = new Set();
    const colourOf = (s, at) => { let c = [...s.colour, s.shine]; for (const p of P) if (p.name === s.name) { const t = clamp((p.melt - p.far(at)) / (2 * p.melt), 0, 1), k = t * t * (3 - 2 * t); if (k > 0) c = [...mixc(c.slice(0, 3), p.colour, k), p.shine === undefined ? c[3] : c[3] + (p.shine - c[3]) * k]; } return c; };
    const colourAt = (at, near) => { const ds = near.map(s => s.far(at)), m = Math.min(...ds); let sum = [0, 0, 0, 0], total = 0; near.forEach((s, i) => { const k = Math.exp((m - ds[i]) / (cell * 0.05)); if (k > 0.002) { const c = colourOf(s, at); sum = sum.map((x, j) => x + c[j] * k); total += k; } }); return sum.map(x => x / total); };
    const same = (a, b) => a.name === b.name && a.colour.every((x, i) => Math.abs(x - b.colour[i]) < 0.004);
    const toBorder = (at, out, near) => {
      let one = null, two = null, d1 = 9, d2 = 9;
      for (const s of near) { const d = s.far(at); if (d < d1) { if (!one || !same(one, s)) { two = one; d2 = d1; } one = s; d1 = d; } else if (d < d2 && !same(one, s)) { two = s; d2 = d; } }
      let best = cell * 0.6, f = null;
      if (two && d2 - d1 < best * 1.4) { best = (d2 - d1) / 1.4; f = q => one.far(q) - two.far(q); }
      for (const p of P) if (p.name === one.name && p.melt < cell && Math.abs(p.far(at)) < best) { best = Math.abs(p.far(at)); f = q => p.far(q); }
      if (!f) return null;
      let q = at;
      for (let k = 0; k < 4; k++) {
        const e = cell * 0.08, h = f(q); let g = [f(V.add(q, [e, 0, 0])) - h, f(V.add(q, [0, e, 0])) - h, f(V.add(q, [0, 0, e])) - h].map(x => x / e);
        g = V.sub(g, V.mul(out, V.dot(g, out))); const l = V.dot(g, g); if (l < 0.04) return null;
        q = V.sub(q, V.mul(g, h / l)); out = slope(q, near); q = V.sub(q, V.mul(out, far(q, near)));
      }
      return V.len(V.sub(q, at)) < cell * 0.9 ? q : null;
    };
    for (const [bx, by, bz, near] of busy) for (let z = 0; z < B; z++) for (let y = 0; y < B; y++) for (let x = 0; x < B; x++) {
      const gx = bx * B + x, gy = by * B + y, gz = bz * B + z, n = id(gx, gy, gz), v = [];
      let inside = 0;
      for (let k = 0; k < 8; k++) { const f = field[n + (k & 1) + stride[1] * (k >> 1 & 1) + stride[2] * (k >> 2)]; v.push(f); if (f < 0) inside++; }
      if (!inside || inside === 8) continue;
      let sum = [0, 0, 0], count = 0;
      for (let a = 0; a < 8; a++) for (let bit = 1; bit < 8; bit <<= 1) if (!(a & bit)) { const b = a | bit; if (v[a] < 0 !== v[b] < 0) { const t = v[a] / (v[a] - v[b]); [0, 1, 2].forEach(k => { const p = a >> k & 1, q = b >> k & 1; sum[k] += p + (q - p) * t; }); count++; } }
      let at = [gx, gy, gz].map((g, k) => lo[k] + (g + sum[k] / count) * cell), out;
      for (let k = 0; k < 4; k++) { out = slope(at, near); at = V.sub(at, V.mul(out, clamp(far(at, near), -cell * 0.5, cell * 0.5))); }
      const moved = toBorder(at, out, near); if (moved) { at = moved; border.add(this.p.length / 3); }
      out = slope(at, near);
      const point = this.p.length / 3; pointOf.set(n, point); nears.push(near);
      // Soft shadow where parts are close to each other, also of earlier parts.
      let open = 1;
      for (const [far_, much] of [[0.02, 0.5], [0.05, 0.6], [0.11, 0.55], [0.2, 0.3]]) { const r = far_ * (this.big || 1), q = V.add(at, V.mul(out, r)); let d = 9; for (const s of this.all) d = Math.min(d, s.far(q)); open -= much * clamp((r - d) / r, 0, 1) * 0.5; }
      open = clamp(open, 0.12, 1);
      const shade = [0.42, 0.40, 0.55].map(x => x + (1 - x) * open); shades.push(shade);
      let c = colourAt(at, near); if (tidy) c = tidy(at, out, c);
      this.f.push(this.hair && c[3] < 0.3 ? this.hair(at, out) : 0); this.p.push(...at); this.n.push(...out); this.c.push(...c.slice(0, 3).map((x, k) => clamp(x * shade[k], 0, 1)), c[3]);
      const ds = near.map(s => s.far(at)), m = Math.min(...ds), pull = {};
      near.forEach((s, i) => { const k = Math.exp((m - ds[i]) / this.reach); if (k > 0.02) pull[s.bone] = Math.max(pull[s.bone] || 0, k); });
      const order = Object.entries(pull).sort((a, b) => b[1] - a[1]).slice(0, 4), total = order.reduce((s, o) => s + o[1], 0);
      for (let k = 0; k < 4; k++) { this.b.push(order[k] ? +order[k][0] : 0); this.w.push(order[k] ? order[k][1] / total : 0); }
    }
    const begin = this.i.length;
    for (const n of pointOf.keys()) for (let axis = 0; axis < 3; axis++) {
      const a = field[n], b = field[n + stride[axis]]; if (a < 0 === b < 0) continue;
      const u = stride[(axis + 1) % 3], v = stride[(axis + 2) % 3], q = [n, n - u, n - u - v, n - v].map(k => pointOf.get(k));
      if (q.includes(undefined)) continue;
      if (a >= 0) q.reverse(); // counter-clockwise from outside
      const D = (i, j) => (this.p[i * 3] - this.p[j * 3]) ** 2 + (this.p[i * 3 + 1] - this.p[j * 3 + 1]) ** 2 + (this.p[i * 3 + 2] - this.p[j * 3 + 2]) ** 2;
      D(q[0], q[2]) <= D(q[1], q[3]) ? this.i.push(q[0], q[1], q[2], q[0], q[2], q[3]) : this.i.push(q[1], q[2], q[3], q[1], q[3], q[0]);
    }
    // Every triangle at a border takes the colour of its own side.
    const twins = new Map(), at3 = i => this.p.slice(i * 3, i * 3 + 3);
    for (let t = begin; t < this.i.length; t += 3) {
      const tri = this.i.slice(t, t + 3); if (!tri.some(i => border.has(i))) continue;
      const mid = V.mul(tri.map(at3).reduce(V.add), 1 / 3);
      tri.forEach((i, k) => {
        if (!border.has(i)) return;
        const at = V.mix(at3(i), mid, 0.5); let c = colourAt(at, nears[i - first]); if (tidy) c = tidy(at, this.n.slice(i * 3, i * 3 + 3), c);
        c = [...c.slice(0, 3).map((x, j) => clamp(x * shades[i - first][j], 0, 1)), c[3]];
        const key = i + ':' + c.map(x => Math.round(x * 24));
        if (!twins.has(key)) { twins.set(key, this.p.length / 3); this.f.push(this.f[i]); this.p.push(...at3(i)); this.n.push(...this.n.slice(i * 3, i * 3 + 3)); this.c.push(...c); this.b.push(...this.b.slice(i * 4, i * 4 + 4)); this.w.push(...this.w.slice(i * 4, i * 4 + 4)); }
        this.i[t + k] = twins.get(key);
      });
    }
    return this;
  }
  // Where the skin of a part is seen from the front at this spot.
  front(x, y, name) { const L = this.all.filter(s => s.name === name); let z = -0.35; for (let i = 0; i < 300; i++) { let d = 9; for (const s of L) d = s.melt <= 0 ? Math.min(d, s.far([x, y, z])) : melt(d, s.far([x, y, z]), s.melt); if (d < 0.0004) break; z += d * 0.5; } return z; }
  // Where a line from outside first meets the skin of a part.
  hit(from, way, name) { const L = this.all.filter(s => s.name === name); let q = from; way = V.norm(way); for (let i = 0; i < 400; i++) { let d = 9; for (const s of L) d = s.melt <= 0 ? Math.min(d, s.far(q)) : melt(d, s.far(q), s.melt); if (d < 0.0004) break; q = V.add(q, V.mul(way, d * 0.5)); } return q; }
  endPaint() { this.paints = []; return this; }

  // ---- Plain meshes for thin parts ----
  point(p, n, c) { this.f.push(0); this.p.push(...p); this.n.push(...n); this.c.push(...c.slice(0, 3), c[3] || 0); this.b.push(this.bone, 0, 0, 0); this.w.push(1, 0, 0, 0); return this.p.length / 3 - 1; }
  // A smooth curved tube through points. colour: one or a function of 0 to 1.
  tube(points, radii, colour, { sides = 8, steps = 4, flat = 1, shine = 0 } = {}) {
    const P = i => points[clamp(i, 0, points.length - 1)], N = (points.length - 1) * steps, cs = [];
    for (let k = 0; k <= N; k++) { const i = Math.min(Math.floor(k / steps), points.length - 2), t = k / steps - i, [a, b, c, d] = [P(i - 1), P(i), P(i + 1), P(i + 2)]; cs.push([[0, 1, 2].map(j => 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t)), radii[i] + (radii[i + 1] - radii[i]) * t]); }
    let side = null; const rows = [];
    cs.forEach(([at, r], k) => {
      const way = V.norm(V.sub(cs[Math.min(k + 1, N)][0], cs[Math.max(k - 1, 0)][0]));
      if (!side) side = V.norm(V.cross(way, Math.abs(way[1]) > 0.9 ? [1, 0, 0] : [0, 1, 0]));
      side = V.norm(V.sub(side, V.mul(way, V.dot(way, side)))); const up = V.cross(way, side), c = typeof colour === 'function' ? colour(k / N) : colour;
      rows.push(Array.from({ length: sides }, (_, s) => { const a = s / sides * Math.PI * 2, x = Math.cos(a), y = Math.sin(a); return this.point(V.add(at, V.add(V.mul(side, x * r), V.mul(up, y * r * flat))), V.norm(V.add(V.mul(side, x * flat), V.mul(up, y))), [...c.slice(0, 3), shine]); }));
    });
    for (let k = 0; k < N; k++) for (let s = 0; s < sides; s++) { const t = (s + 1) % sides, [a, b, c, d] = [rows[k][s], rows[k][t], rows[k + 1][s], rows[k + 1][t]]; this.i.push(a, b, c, b, d, c); }
    for (const [row, k, w] of [[rows[0], 0, -1], [rows[N], N, 1]]) { const way = V.mul(V.norm(V.sub(cs[k ? N : 1][0], cs[k ? N - 1 : 0][0])), w), c = typeof colour === 'function' ? colour(k / N) : colour, m = this.point(V.add(cs[k][0], V.mul(way, cs[k][1] * 0.8)), way, [...c.slice(0, 3), shine]); for (let s = 0; s < sides; s++) { const t = (s + 1) % sides; w > 0 ? this.i.push(m, row[s], row[t]) : this.i.push(m, row[t], row[s]); } }
    return this;
  }
  dot(at, size, colour, shine = 0, turn = [0, 0, 0], n = 14) {
    const m = basis(turn), rows = [];
    for (let r = 0; r <= n / 2; r++) rows.push(Array.from({ length: n + 1 }, (_, s) => { const t = r / (n / 2) * Math.PI, a = s / n * Math.PI * 2, u = [Math.sin(t) * Math.cos(a), Math.cos(t), Math.sin(t) * Math.sin(a)], T = v => m.map(row => V.dot(row, v)); return this.point(V.add(at, T(u.map((x, k) => x * size[k]))), V.norm(T(u.map((x, k) => x / size[k]))), [...colour, shine]); }));
    for (let r = 0; r < n / 2; r++) for (let s = 0; s < n; s++) { const [a, b, c, d] = [rows[r][s], rows[r][s + 1], rows[r + 1][s], rows[r + 1][s + 1]]; this.i.push(a, b, c, b, d, c); }
    return this;
  }
  // A sheet from a function (u, v) => { p, c }. Two-sided when thick.
  sheet(nu, nv, f, flip = false) {
    const e = 1e-3, rows = [];
    for (let i = 0; i <= nu; i++) rows.push(Array.from({ length: nv + 1 }, (_, j) => { const u = i / nu, v = j / nv, a = f(u, v), du = V.sub(f(Math.min(u + e, 1), v).p, f(Math.max(u - e, 0), v).p), dv = V.sub(f(u, Math.min(v + e, 1)).p, f(u, Math.max(v - e, 0)).p); let n = V.norm(V.cross(du, dv)); if (flip) n = V.mul(n, -1); return this.point(a.p, n, a.c); }));
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const [a, b, c, d] = [rows[i][j], rows[i + 1][j], rows[i][j + 1], rows[i + 1][j + 1]]; flip ? this.i.push(a, c, b, b, c, d) : this.i.push(a, b, c, b, d, c); }
    return this;
  }
  // Small arrays for the page.
  pack() {
    const b64 = a => Buffer.from(a.buffer, a.byteOffset, a.byteLength).toString('base64'), big = Math.max(...this.p.reduce((m, x) => (m[0] = Math.max(m[0], Math.abs(x)), m), [0])), n = this.p.length / 3;
    return { ...(this.hair ? { f: b64(Uint8Array.from(this.f, x => Math.round(clamp(x / 0.1, 0, 1) * 255))) } : {}), count: n, scale: big, p: b64(Int16Array.from(this.p, x => Math.round(x / big * 32767))), n: b64(Int8Array.from(this.n, x => Math.round(clamp(x, -1, 1) * 127))), c: b64(Uint8Array.from(this.c, x => Math.round(clamp(x, 0, 1) * 255))), b: b64(Uint8Array.from(this.b)), w: b64(Uint8Array.from(this.w, x => Math.round(x * 255))), i: b64(n > 65535 ? Uint32Array.from(this.i) : Uint16Array.from(this.i)), bones: this.bones };
  }
}
