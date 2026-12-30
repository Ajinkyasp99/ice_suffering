// Sculpts the people, animals and things on the mountains. Called by tools/bake_mountain.sh, one process for each model.
// Usage: node tools/sculpt/bake.mjs <output folder> <model>. Without a model it prints all their names.
import { Sculpt, V, hex, dark, light, mixc, noise3 } from './sculpt.mjs';
import fs from 'fs';
import path from 'path';
const S2 = [-1, 1], T = s => s < 0 ? 'l' : 'r', [folder, only] = process.argv.slice(2), names = [];
// How much coarser than sculpted. The rider never comes near, so this is as fine as anybody can see.
const COARSE = [[/^(cabin|ledge|tent|fire)/, 1.55], [/^(p_|deer|calf|penguin|chick|bear|cub|leopard)/, 2.1], [/./, 1.4]];
const make = (name, f) => {
  names.push(name); if (name !== only) return;
  Sculpt.coarse = COARSE.find(([test]) => test.test(name))[1];
  const s = f(); fs.writeFileSync(path.join(folder, name + '.json'), JSON.stringify(s.pack())); };

// ---------------- People, 1.75 m, looking along -z ----------------
function person(o) {
  const s = new Sculpt(), K = o.child ? 1.22 : 1, skin = hex(o.skin), hair = hex(o.hair || '#2b1d17'), coat = hex(o.coat), trim = hex(o.trim), legs = hex(o.legs), glove = hex(o.glove || '#23262f'), hat = hex(o.hat || '#ffffff'), W = o.wide || 1;
  s.newBone('body', '', [0, 0.92, 0]);
  s.newBone('chest', 'body', [0, 1.14, 0]);
  s.use('body');
  s.ball([0, 0.93, 0.005], [0.148 * W, 0.11, 0.115 * W], legs, { name: 'legs', melt: 0 });
  for (const a of S2) {
    s.newBone('leg_' + T(a), 'body', [a * 0.095, 0.90, 0]); s.cone([a * 0.084, 0.85, 0], [a * 0.108, 0.50, -0.012], 0.090, 0.079, legs, { name: 'legs', melt: 0.05 });
    s.newBone('shin_' + T(a), 'leg_' + T(a), [a * 0.108, 0.49, -0.012]); s.cone([a * 0.108, 0.49, -0.012], [a * 0.112, 0.17, 0.012], 0.078, 0.080, legs, { name: 'legs', melt: 0.03, bump: 0.004, bumpAt: 14 });
    s.newBone('foot_' + T(a), 'shin_' + T(a), [a * 0.112, 0.10, 0.012]);
    const boot = hex(o.boot || '#3a2f2b');
    s.ring([a * 0.112, 0.205, 0.008], 0.055, 0.026, 0.026, light(boot, 0.45), { name: 'cuff', melt: 0.006 });
    s.cone([a * 0.112, 0.17, 0.012], [a * 0.113, 0.075, 0.016], 0.062, 0.060, boot, { name: 'boot', melt: 0.01 });
    s.cone([a * 0.113, 0.068, 0.010], [a * 0.125, 0.056, -0.145], 0.058, 0.050, boot, { name: 'boot', melt: 0.04 });
    s.box([a * 0.119, 0.018, -0.062], [0.060, 0.020, 0.150], 0.018, dark(boot, 0.55), { name: 'sole', melt: 0.004, turn: [0, a * -0.08, 0] });
  }
  // Jacket: hem, waist, chest, shoulders. Puffy ones have seams.
  const puff = o.puffy ? 0.017 : 0.004, long = o.long ? 0.13 : 0;
  s.use('body');
  s.cone([0, 0.76 - long, 0.004], [0, 1.13, 0], 0.226 * W, 0.174 * W, coat, { name: 'coat', melt: 0.004, scale: [1.0, 1, 0.80], seam: puff * 0.8, every: 0.088, cut: [[[0, -1, 0], -(0.838 - long)]] });
  s.ring([0, 0.846 - long, 0.004], 0.194 * W, 0.031, 0.026, dark(coat, 0.25), { name: 'hem', melt: 0.010, scale: [1.0, 1, 0.80] });
  s.use('chest');
  s.cone([0, 1.13, 0], [0, 1.345, 0.004], 0.177 * W, 0.160 * W, coat, { name: 'coat', melt: 0.04, scale: [1.10, 1, 0.80], seam: puff, every: 0.088 });
  s.cone([-0.128 * W, 1.385, 0.008], [0.128 * W, 1.385, 0.008], 0.088, 0.088, coat, { name: 'coat', melt: 0.07 });
  if (o.block) s.paint('coat', [0, 1.47, 0], [0.6, 0.20, 0.6], trim, 0.003);
  s.ring([0, 1.475, 0.0], 0.066, 0.034, 0.045, o.block ? trim : dark(coat, 0.10), { name: 'collar', melt: 0.03 });
  // Zip, pockets.
  s.cone([0, 0.87 - long, -0.176 * W], [0, 1.44, -0.112], 0.008, 0.008, dark(coat, 0.45), { name: 'zip', melt: 0.006 });
  for (const a of S2) {
    const way = [a * 0.52, -0.854, 0], sh = [a * 0.180 * W, 1.385, 0.006], el = V.add(sh, V.mul(way, 0.285)), wr = V.add(el, V.mul(way, 0.250));
    s.newBone('arm_' + T(a), 'chest', sh); s.cone(sh, el, 0.080, 0.066, coat, { name: 'coat', melt: 0.045, seam: puff * 0.8, every: 0.078 });
    s.newBone('fore_' + T(a), 'arm_' + T(a), el); s.cone(el, wr, 0.066, 0.052, o.block ? trim : coat, { name: o.block ? 'low' : 'coat', melt: 0.02, seam: puff * 0.8, every: 0.078 });
    s.newBone('hand_' + T(a), 'fore_' + T(a), wr);
  }
  if (o.scarf) { const c = hex(o.scarf); s.use('chest'); s.ring([0, 1.490, -0.004], 0.074, 0.040, 0.038, c, { name: 'scarf', melt: 0.012, turn: [0.12, 0, 0.05] }); s.ring([0, 1.450, -0.008], 0.092, 0.036, 0.030, dark(c, 0.12), { name: 'scarf2', melt: 0.01, turn: [-0.05, 0, -0.08] }); s.box([0.052, 1.335, -0.152], [0.036, 0.115, 0.016], 0.015, c, { name: 'scarf', melt: 0.02, turn: [-0.10, 0, 0.06] }); }
  if (o.pack) { const c = hex(o.pack); s.use('chest'); s.box([0, 1.22, 0.215], [0.150, 0.215, 0.095], 0.06, c, { name: 'pack', melt: 0.01 }); s.box([0, 1.13, 0.312], [0.105, 0.095, 0.036], 0.03, dark(c, 0.2), { name: 'pocket', melt: 0.008 }); s.cone([-0.16, 1.475, 0.20], [0.16, 1.475, 0.20], 0.058, 0.058, hex('#d9c08a'), { name: 'roll', melt: 0.006, bump: 0.003 }); for (const a of S2) s.limb([[a * 0.105, 1.44, 0.11], [a * 0.112, 1.475, 0.0], [a * 0.118, 1.38, -0.118], [a * 0.128, 1.20, -0.136], [a * 0.165, 1.08, -0.02]], [0.019, 0.019, 0.019, 0.017, 0.015], dark(c, 0.35), { name: 'strap', melt: 0.006 }); }
  s.reach = 0.026; s.carve(0.0275);

  // Gloves with fingers.
  for (const a of S2) {
    const way = [a * 0.52, -0.854, 0], wr = V.add([a * 0.180 * W, 1.385, 0.006], V.mul(way, 0.535)), at = (d, f, u = 0) => V.add(V.add(wr, V.mul(way, d)), [a * u * 0.854, u * 0.52, f]);
    s.use('hand_' + T(a));
    s.cone(at(-0.045, 0), at(0.012, 0), 0.066, 0.050, dark(glove, 0.15), { name: 'gc', melt: 0, cut: [[way.map(q => -q), -V.dot(wr, way) + 0.050]] });
    s.ball(at(0.068, 0), [0.030, 0.050, 0.045], glove, { name: 'g', melt: 0.02, turn: [0, 0, a * 0.547] });
    for (let f = 0; f < 4; f++) { const z = (f - 1.5) * 0.0225, l = [0.066, 0.078, 0.074, 0.058][f]; s.limb([at(0.095, z), at(0.095 + l * 0.55, z * 1.18, -0.004), at(0.095 + l, z * 1.25, -0.012)], [0.0135, 0.0130, 0.0115], glove, { name: 'g', melt: 0.008 }); }
    s.limb([at(0.045, -0.030), at(0.082, -0.066, -0.006), at(0.108, -0.074, -0.012)], [0.018, 0.0155, 0.0130], glove, { name: 'g', melt: 0.014 });
  }
  s.reach = 0.01; s.carve(0.0150);

  // Head.
  s.newBone('head', 'chest', [0, 1.52, 0.005]);
  const k = K, h = (x, y, z) => [x * k, 1.52 + (y - 1.52) * k, z * k], m = r => r.map(x => x * k), blush = mixc(skin, [0.90, 0.36, 0.32], 0.26);
  s.cone([0, 1.42, 0.012], h(0, 1.585, 0.006), 0.050, 0.050 * k, skin, { name: 'skin', melt: 0 });
  s.ball(h(0, 1.662, 0.012), m([0.0765, 0.098, 0.094]), skin, { name: 'skin', melt: 0.03 });
  s.ball(h(0, 1.606, -0.026), m([0.060, 0.064, 0.066]), skin, { name: 'skin', melt: 0.045 });
  s.ball(h(0, 1.561, -0.066), m([0.024, 0.019, 0.020]), skin, { name: 'skin', melt: 0.035 });
  for (const a of S2) { s.ball(h(a * 0.039, 1.622, -0.057), m([0.026, 0.024, 0.024]), skin, { name: 'skin', melt: 0.03 }); s.ball(h(a * 0.079, 1.640, 0.012), m([0.012, 0.030, 0.019]), skin, { name: 'skin', melt: 0.010, turn: [0, a * 0.3, 0] }); s.paint('skin', h(a * 0.050, 1.618, -0.078), m([0.024, 0.017, 0.040]), blush, 0.014); }
  s.cone(h(-0.034, 1.673, -0.072), h(0.034, 1.673, -0.072), 0.013 * k, 0.013 * k, skin, { name: 'skin', melt: 0.03 });
  s.cone(h(0, 1.660, -0.080), h(0, 1.622, -0.103), 0.0085 * k, 0.0128 * k, skin, { name: 'skin', melt: 0.020 });
  for (const a of S2) s.ball(h(a * 0.0115, 1.6175, -0.092), m([0.0085, 0.0075, 0.010]), skin, { name: 'skin', melt: 0.010 });
  s.paint('skin', h(0, 1.619, -0.108), m([0.013, 0.010, 0.016]), blush, 0.010);
  const dig = [...S2.map(a => s.hollow(h(a * 0.0305, 1.647, -0.094), m([0.0190, 0.0105, 0.020])))];
  if (o.cheer) { dig.push(s.hollow(h(0, 1.5895, -0.092), m([0.0270, 0.0100, 0.026]))); s.paint('skin', h(0, 1.5895, -0.092), m([0.0280, 0.0110, 0.028]), [0.30, 0.07, 0.08], 0.002); }
  for (const x of s.shapes) if (x.name === 'skin') x.dig = dig;
  const lip = mixc(skin, [0.72, 0.22, 0.24], 0.55);
  if (!o.cheer) { s.limb([h(-0.023, 1.5905, -0.0845), h(-0.010, 1.5880, -0.0920), h(0, 1.5870, -0.0935), h(0.010, 1.5880, -0.0920), h(0.023, 1.5905, -0.0845)], [0.0030, 0.0050, 0.0055, 0.0050, 0.0030].map(x => x * k), lip, { name: 'lip', melt: 0.004 }); }
  // Hair.
  if (o.long_hair) {
    s.ball(h(0, 1.672, 0.030), m([0.088, 0.100, 0.093]), hair, { name: 'hair', melt: 0.006, cut: [[[0, -0.35, -0.94], 0.0 - 0.585 * k + (1 - k) * -0.532]] });
    for (const a of S2) s.limb([h(a * 0.068, 1.70, -0.020), h(a * 0.086, 1.62, -0.014), h(a * 0.096, 1.52, -0.030), h(a * 0.100, 1.41, -0.075), h(a * 0.094, 1.33, -0.105)], [0.022, 0.028, 0.032, 0.030, 0.010], hair, { name: 'hair', melt: 0.02 });
    s.limb([h(0, 1.66, 0.075), h(0, 1.54, 0.090), h(0, 1.42, 0.112)], [0.070, 0.070, 0.048], hair, { name: 'hair', melt: 0.03 });
  } else if (!o.bald) s.ball(h(0, 1.668, 0.024), m([0.0835, 0.092, 0.090]), hair, { name: 'hair', melt: 0.004, cut: [[[0, -0.42, -0.907], -0.693 * k + (1 - k) * -0.638]] });
  if (o.beard) { const b = hex(o.beard); s.limb([h(-0.070, 1.628, -0.010), h(-0.058, 1.578, -0.044), h(-0.028, 1.553, -0.074), h(0.028, 1.553, -0.074), h(0.058, 1.578, -0.044), h(0.070, 1.628, -0.010)], [0.014, 0.024, 0.027, 0.027, 0.024, 0.014].map(x => x * k), b, { name: 'beard', melt: 0.010, bump: 0.0035, bumpAt: 90 }); s.limb([h(-0.030, 1.592, -0.082), h(0, 1.604, -0.094), h(0.030, 1.592, -0.082)], [0.007, 0.010, 0.007].map(x => x * k), b, { name: 'beard', melt: 0.006, bump: 0.002, bumpAt: 90 }); }
  // Hats.
  const tilt = [0.13, 0, 0];
  if (o.hatKind === 'pom' || o.hatKind === 'beanie') {
    s.ball(h(0, 1.712, 0.024), m([0.0925, 0.094, 0.104]), hat, { name: 'hat', melt: 0.004, turn: tilt, cut: [[[0, -1, -0.13], -1.697 - (k - 1) * 0.176]] });
    s.ring(h(0, 1.703, 0.016), 0.0835 * k, 0.0150 * k, 0.026 * k, hex(o.hat2 || o.hat), { name: 'fold', melt: 0.006, turn: tilt, ribs: 26, scale: [0.98, 1, 1.10] });
    if (o.stripe) s.paint('hat', h(0, 1.762, 0.024), m([0.2, 0.013, 0.2]), hex(o.stripe), 0.003);
    if (o.hatKind === 'pom') s.ball(h(0, 1.832, 0.034), m([0.038, 0.036, 0.038]), hex(o.pom || '#ffffff'), { name: 'pom', melt: 0.006, bump: 0.008, bumpAt: 70 });
  } else if (o.hatKind === 'hood') {
    s.ball(h(0, 1.672, 0.034), m([0.112, 0.122, 0.112]), coat, { name: 'hood', melt: 0.01, dig: [s.hollow(h(0, 1.650, -0.062), m([0.080, 0.100, 0.115]))] });
    s.cone([0, 1.46, 0.05], h(0, 1.60, 0.05), 0.075, 0.095, coat, { name: 'hood', melt: 0.03, dig: [s.hollow(h(0, 1.650, -0.062), m([0.080, 0.100, 0.115]))] });
    s.ring(h(0, 1.655, -0.046), 0.090 * k, 0.026 * k, 0.026 * k, hex(o.fur || '#e9dcc6'), { name: 'fur', melt: 0.01, turn: [Math.PI / 2 - 0.10, 0, 0], scale: [0.94, 1, 1.16], bump: 0.010, bumpAt: 60 });
  } else if (o.hatKind === 'trapper') {
    const f = hex(o.fur || '#cdb596');
    s.ball(h(0, 1.722, 0.022), m([0.096, 0.082, 0.106]), hat, { name: 'hat', melt: 0.004, cut: [[[0, -1, 0.05], -1.700 - (k - 1) * 0.18]] });
    s.ring(h(0, 1.712, 0.014), 0.084 * k, 0.020 * k, 0.030 * k, f, { name: 'fur', melt: 0.008, turn: tilt, bump: 0.008, bumpAt: 60, scale: [0.98, 1, 1.10] });
    for (const a of S2) s.box(h(a * 0.090, 1.635, 0.016), m([0.018, 0.060, 0.038]), 0.017 * k, f, { name: 'fur', melt: 0.02, bump: 0.007, bumpAt: 60, turn: [0, 0, a * 0.08] });
  } else if (o.hatKind === 'band') {
    s.ring(h(0, 1.692, 0.016), 0.0835 * k, 0.012 * k, 0.034 * k, hat, { name: 'fold', melt: 0.006, turn: [0.16, 0, 0], ribs: 30, scale: [0.99, 1, 1.12] });
    s.ball(h(0, 1.752, 0.085), m([0.044, 0.044, 0.040]), hair, { name: 'hair', melt: 0.02 });
  }
  if (o.goggles) {
    const y = o.goggles === 'up' ? 1.722 : 1.650, z = o.goggles === 'up' ? -0.082 : -0.078, g = o.goggles === 'up' ? -0.30 : 0;
    s.ring(h(0, y, 0.012), (o.goggles === 'up' ? 0.097 : 0.088) * k, 0.007 * k, 0.016 * k, hex('#22252e'), { name: 'strap', melt: 0.003, turn: [g * 0.5, 0, 0], scale: [0.98, 1, 1.12] });
    s.ball(h(0, y, z), m([0.070, 0.038, 0.030]), hex('#f4f4f6'), { name: 'frame', melt: 0.003, turn: [g, 0, 0] });
    s.ball(h(0, y, z - 0.010), m([0.061, 0.030, 0.0275]), hex(o.lens || '#ff8a2a'), { name: 'lens', melt: 0.001, shine: 1, turn: [g, 0, 0] });
  }
  s.reach = 0.012; s.carve(0.0092);
  // Eyes, brows, teeth.
  s.newBone('eyes', 'head', h(0, 1.647, -0.075));
  if (o.goggles !== 'on') for (const a of S2) {
    const e = h(a * 0.0315, 1.6475, 0); e[2] = s.front(e[0], e[1], 'skin') + 0.0040 * k; s.dot(e, m([0.0158, 0.0118, 0.0120]), [0.90, 0.88, 0.87], 0.5);
    s.dot(V.add(e, m([a * -0.0008, 0, -0.0078])), m([0.0090, 0.0092, 0.0050]), hex(o.eye || '#4a3020'), 0.8); s.dot(V.add(e, m([a * -0.0008, 0, -0.0112])), m([0.0048, 0.0050, 0.0022]), [0.02, 0.02, 0.03], 1);
    s.dot(V.add(e, m([0.0030, 0.0036, -0.0122])), m([0.0022, 0.0022, 0.0012]), [1, 1, 1], 0, [0, 0, 0], 8);
    s.use('head'); s.tube([-1, -0.35, 0.35, 1].map(t => { const q = h(a * 0.0315 + t * 0.0180, 1.6500 + 0.0072 * (1 - t * t), 0); q[2] = Math.min(e[2] - 0.0120 * k * Math.sqrt(1 - 0.75 * t * t), s.front(q[0], q[1], 'skin') + 0.001); return q; }), [0.0016, 0.0034, 0.0034, 0.0016].map(x => x * k), dark(skin, 0.50), { sides: 6 });
    s.tube([-1, -0.2, 0.5, 1].map(t => { const q = h(a * (0.034 + t * 0.019), 1.6780 + 0.0050 * (1 - t * t) + (o.cheer ? 0.003 : 0), 0); q[2] = s.front(q[0], q[1], 'skin') - 0.0004; return q; }), [0.0026, 0.0036, 0.0030, 0.0014].map(x => x * k), hex(o.beard || o.hair || '#2b1d17'), { sides: 6 }); s.use('eyes');
  }
  if (o.cheer) { // an open smile: corners up, upper teeth
    s.use('head'); const at = (x, y, out) => { const q = h(x, y, 0); q[2] = s.front(q[0], q[1], 'skin') + out * k; return q; }, X = [-0.030, -0.018, 0, 0.018, 0.030];
    s.tube(X.slice(1, 4).map(x => { const q = h(x * 0.95, 1.5935 + 5 * x * x, 0); q[2] = h(0, 0, -0.0800 + 9 * x * x)[2]; return q; }), [0.0040, 0.0052, 0.0040].map(x => x * k), [0.97, 0.96, 0.93], { sides: 6, shine: 0.5 });
    s.tube(X.map(x => at(x, 1.5975 + 5.5 * x * x, 0.0005)), [0.0016, 0.0032, 0.0036, 0.0032, 0.0016].map(x => x * k), lip, { sides: 6 });
    s.tube(X.map(x => at(x, 1.5785 + 26 * x * x, 0.0005)), [0.0016, 0.0036, 0.0044, 0.0036, 0.0016].map(x => x * k), lip, { sides: 6 });
  }
  return s;
}
const people = {
  p_red: { skin: '#f0c3a0', coat: '#d9322e', trim: '#ffffff', legs: '#2a3040', hair: '#3c2418', long_hair: 1, hatKind: 'pom', hat: '#fbf3e4', pom: '#fbf3e4', puffy: 1, scarf: '#f6e6c8', cheer: 1, eye: '#55705a' },
  p_navy: { skin: '#e3aa82', coat: '#24406e', trim: '#f0822c', legs: '#3b3f47', hair: '#5b3a22', beard: '#5b3a22', hatKind: 'beanie', hat: '#f0822c', block: 1, wide: 1.07, cheer: 1, eye: '#3f6a86' },
  p_kid: { skin: '#f3cba9', coat: '#ffc42e', trim: '#ff7a2e', legs: '#2f63b0', hair: '#8a5a2c', hatKind: 'pom', hat: '#2f7fd6', hat2: '#ffffff', pom: '#ffffff', stripe: '#ffffff', puffy: 1, child: 1, cheer: 1, glove: '#d8352f', boot: '#7a3f2a' },
  p_teal: { skin: '#8d5a3b', coat: '#138a86', trim: '#0e5e63', legs: '#22262f', hair: '#17110f', hatKind: 'hood', fur: '#eadfcd', puffy: 1, long: 1, cheer: 1, eye: '#2e1c12' },
  p_violet: { skin: '#f2c9ab', coat: '#7a4cc2', trim: '#f4c6dd', legs: '#e9edf5', hair: '#c98f45', long_hair: 1, hatKind: 'beanie', hat: '#f4c6dd', goggles: 'up', lens: '#ff7f3f', block: 1, glove: '#f1f2f6', eye: '#3a6f9c' },
  p_scout: { skin: '#d99d74', coat: '#5d6b36', trim: '#3c4526', legs: '#6b5540', hair: '#2a1a12', hatKind: 'trapper', hat: '#7a3b28', fur: '#d2bb9b', pack: '#c4622d', long: 1, beard: '#3a2418', eye: '#4b3a24' },
  p_mustard: { skin: '#c98d63', coat: '#d98f1f', trim: '#7a3b28', legs: '#394a63', hair: '#1f1512', hatKind: 'band', hat: '#f7f1e6', scarf: '#a8322c', puffy: 1, cheer: 1, eye: '#3b2415' },
  p_skier: { skin: '#eebd98', coat: '#f3f5f9', trim: '#e23b34', legs: '#d9322e', hair: '#7a4a28', hatKind: 'beanie', hat: '#1f2a44', hat2: '#e23b34', goggles: 'on', lens: '#38b6e8', block: 1, glove: '#1f2a44', cheer: 1 },
};
for (const [name, o] of Object.entries(people)) make(name, () => person(o));

// ---------------- Emperor penguin, 1.1 m, and a chick ----------------
make('penguin', () => {
  const s = new Sculpt(), coal = hex('#15181f'), back = hex('#4d596c'), white = hex('#f8f6f0'), sun = hex('#ff9f1c'), gold = hex('#ffd674'), G = 0.16;
  s.newBone('body', '', [0, 0.10, 0]);
  // One skin from tail to beak: heavy below, a full chest, a slim neck.
  s.ball([0, 0.335, 0.000], [0.198, 0.268, 0.192], back, { name: 'b', melt: 0, shine: G });
  s.cone([0, 0.38, 0.004], [0, 0.665, 0.004], 0.186, 0.126, back, { name: 'b', melt: 0.08, shine: G });
  s.ball([0, 0.585, -0.040], [0.122, 0.150, 0.112], back, { name: 'b', melt: 0.06, shine: G });
  s.cone([0, 0.13, 0.12], [0, 0.028, 0.205], 0.062, 0.016, coal, { name: 'tail', melt: 0.06, scale: [1.25, 1, 1], shine: G });
  s.newBone('head', 'body', [0, 0.790, 0.0]);
  s.cone([0, 0.690, 0.004], [0, 0.865, -0.004], 0.110, 0.069, back, { name: 'b', melt: 0.08, shine: G });
  s.ball([0, 0.925, -0.016], [0.0620, 0.0600, 0.0740], back, { name: 'b', melt: 0.045, shine: G });
  s.cone([0, 0.922, -0.060], [0, 0.921, -0.112], 0.040, 0.0165, back, { name: 'b', melt: 0.035, shine: G });
  // Black edge down the flank, white front, gold that fades into the chest.
  s.paint('b', [0, 0.400, -0.196], [0.196, 0.480, 0.196], coal, 0.012); s.paint('b', [0, 0.395, -0.210], [0.178, 0.465, 0.188], white, 0.005);
  s.paint('b', [0, 0.745, -0.120], [0.110, 0.135, 0.090], gold, 0.055);
  s.paint('b', [0, 0.935, 0.012], [0.140, 0.138, 0.170], coal, 0.007);
  for (const a of S2) { s.paint('b', [a * 0.074, 0.872, 0.014], [0.030, 0.058, 0.030], sun, 0.008, [0.30, 0, a * -0.12]); s.paint('b', [a * 0.080, 0.805, -0.022], [0.032, 0.056, 0.036], hex('#ffc24a'), 0.016, [0.55, 0, 0]); }
  s.reach = 0.040; s.carve(0.0128);
  for (const a of S2) {
    // Flippers: flat blades that stand off the body here; the page folds them in.
    const P = (r, z) => [a * (0.112 + 0.581 * r), 0.700 - 0.814 * r, z], F = { name: 'f', melt: 0.03, scale: [1, 1, 0.27], shine: G }, ink = hex('#2c3443');
    s.newBone('flip_' + T(a), 'body', [a * 0.116, 0.694, 0.0]);
    s.cone(P(-0.01, 0), P(0.12, 0.004), 0.046, 0.057, ink, F); s.cone(P(0.12, 0.004), P(0.27, 0.014), 0.057, 0.040, ink, F); s.cone(P(0.27, 0.014), P(0.375, 0.030), 0.040, 0.013, ink, F);
    const m = P(0.20, 0.006); s.paint('f', [m[0] - a * 0.0185, m[1] - 0.0132, m[2]], [0.0185, 0.165, 0.043], white, 0.005, [0.05, 0, a * 0.620]);
  }
  s.reach = 0.02; s.carve(0.0098);
  for (const a of S2) {
    s.newBone('foot_' + T(a), 'body', [a * 0.080, 0.075, 0.0]);
    s.cone([a * 0.076, 0.110, 0.010], [a * 0.082, 0.036, -0.020], 0.050, 0.040, hex('#23262e'), { name: 'ft', melt: 0.03 });
    for (let t = -1; t < 2; t++) { const b = [a * 0.084 + t * 0.043, 0.017, -0.128 + Math.abs(t) * 0.018]; s.cone([a * 0.082 + t * 0.016, 0.028, -0.030], b, 0.025, 0.0165, hex('#2b2e37'), { name: 'ft', melt: 0.018 }); s.cone(b, V.add(b, [t * 0.006, -0.008, -0.030]), 0.0085, 0.0025, hex('#0e0f13'), { name: 'claw', melt: 0.003, shine: 0.5 }); }
  }
  s.reach = 0.012; s.carve(0.0100);
  s.use('head'); s.limb([[0, 0.929, -0.092], [0, 0.930, -0.140], [0, 0.924, -0.180], [0, 0.915, -0.206]], [0.0170, 0.0115, 0.0085, 0.0045], hex('#14161c'), { name: 'beak', melt: 0.010, shine: 0.6 });
  s.newBone('jaw', 'head', [0, 0.916, -0.085]); s.limb([[0, 0.915, -0.088], [0, 0.914, -0.135], [0, 0.904, -0.182]], [0.0135, 0.0085, 0.0035], hex('#17191f'), { name: 'beak2', melt: 0.004, shine: 0.5 });
  for (const a of S2) s.paint('beak2', [a * 0.0125, 0.914, -0.134], [0.0080, 0.0060, 0.040], hex('#e58a72'), 0.002, [0.10, 0, 0]);
  s.reach = 0.004; s.carve(0.0042);
  s.newBone('eyes', 'head', [0, 0.940, -0.05]);
  for (const a of S2) { const o = [a * 0.30, 0.955, -0.20], e = s.hit(o, V.sub([0, 0.936, -0.035], o), 'b'); s.dot(e, [0.0085, 0.0098, 0.0098], [0.10, 0.06, 0.05], 1); s.dot(V.add(e, [a * 0.0070, 0.0040, -0.0035]), [0.0023, 0.0026, 0.0026], [1, 1, 1], 0, [0, 0, 0], 6); }
  return s;
});
make('chick', () => {
  const s = new Sculpt(), fluff = hex('#a9b1bd'), pale = hex('#dfe3e8'), coal = hex('#20242e'); s.hair = ([, y]) => y < 0.05 ? 0 : y > 0.455 ? 0.005 : 0.020;
  s.newBone('body', '', [0, 0.06, 0]);
  s.ball([0, 0.235, 0.01], [0.152, 0.205, 0.148], fluff, { name: 'b', melt: 0, bump: 0.0045, bumpAt: 42 });
  s.cone([0, 0.26, 0.01], [0, 0.425, 0.0], 0.130, 0.090, fluff, { name: 'b', melt: 0.05, bump: 0.004, bumpAt: 42 });
  s.paint('b', [0, 0.25, -0.16], [0.115, 0.19, 0.10], pale, 0.040);
  for (const a of S2) {
    s.newBone('flip_' + T(a), 'body', [a * 0.105, 0.385, 0.0]); s.ball([a * 0.146, 0.285, 0.008], [0.019, 0.118, 0.045], dark(fluff, 0.16), { name: 'f', melt: 0.02, turn: [0, 0, a * 0.20], bump: 0.003, bumpAt: 42 });
    s.newBone('foot_' + T(a), 'body', [a * 0.058, 0.06, 0]); s.cone([a * 0.058, 0.055, 0.0], [a * 0.064, 0.016, -0.075], 0.030, 0.018, coal, { name: 'ft', melt: 0.02 });
  }
  s.reach = 0.025; s.carve(0.018);
  s.newBone('head', 'body', [0, 0.440, 0]);
  s.ball([0, 0.515, -0.008], [0.080, 0.078, 0.084], coal, { name: 'h', melt: 0, bump: 0.002, bumpAt: 60 });
  s.cone([0, 0.42, 0.0], [0, 0.48, 0.0], 0.088, 0.068, fluff, { name: 'n', melt: 0.02, bump: 0.003, bumpAt: 50 });
  for (const a of S2) s.paint('h', [a * 0.042, 0.512, -0.066], [0.046, 0.050, 0.055], hex('#fbfbf8'), 0.004);
  s.limb([[0, 0.505, -0.082], [0, 0.500, -0.108], [0, 0.492, -0.128]], [0.0165, 0.0110, 0.0050], coal, { name: 'beak', melt: 0.004, shine: 0.5 });
  s.reach = 0.012; s.carve(0.0105);
  s.newBone('eyes', 'head', [0, 0.52, -0.06]);
  for (const a of S2) { s.dot([a * 0.040, 0.523, -0.0775], [0.0120, 0.0135, 0.0100], [0.04, 0.03, 0.04], 1); s.dot([a * 0.040 + 0.003, 0.5285, -0.0865], [0.0035, 0.0038, 0.0030], [1, 1, 1], 0, [0, 0, 0], 6); }
  return s;
});

// ---------------- Reindeer, 1.15 m at the shoulder ----------------
export const LEGS = { // hip, knee, hock, fetlock, hoof tip, for the right side
  f: [[0.112, 0.900, -0.420], [0.122, 0.690, -0.330], [0.122, 0.405, -0.375], [0.122, 0.125, -0.365], [0.122, 0.0, -0.410]],
  h: [[0.110, 0.960, 0.500], [0.128, 0.720, 0.360], [0.114, 0.490, 0.625], [0.114, 0.125, 0.560], [0.114, 0.0, 0.515]],
};
function deer(o) {
  const s = new Sculpt(), coat = hex(o.coat), deep = hex(o.deep), pale = hex(o.pale), white = hex('#efe8dc'), hoof = hex('#231c1a'), J = [0, 1.195, -0.885], K = o.child ? 1.02 : 1.10;
  // Head shapes were made round another joint; this moves and grows them.
  const h = (x, y, z) => [x * K, J[1] + (y - 1.335) * K, J[2] + (z + 0.830) * K], m = r => r.map(q => q * K);
  s.big = 1.6;
  // Winter coat: long on the neck and under the belly, short on face and legs.
  s.hair = ([x, y, z]) => { const thick = Math.max(0, Math.min(1, (y - 0.40) / 0.22)); if (z < -0.93 && y > 1.0) return 0.007; if (z < -0.52) return y < 1.02 ? 0.062 * thick : 0.030; return Math.max(0.006, (0.024 + 0.018 * Math.max(0, Math.min(1, (0.78 - y) / 0.2))) * thick); };
  s.newBone('body', '', [0, 0.98, 0]); s.newBone('neck', 'body', [0, 1.02, -0.50]);
  s.use('body');
  s.cone([0, 0.930, 0.40], [0, 0.905, -0.32], 0.245, 0.275, coat, { name: 'c', melt: 0, scale: [0.82, 1, 1] });
  s.ball([0, 0.800, 0.02], [0.205, 0.215, 0.450], coat, { name: 'c', melt: 0.07 });
  s.ball([0, 0.985, 0.500], [0.182, 0.212, 0.205], coat, { name: 'c', melt: 0.08 });
  s.ball([0, 1.020, -0.36], [0.150, 0.205, 0.260], coat, { name: 'c', melt: 0.09 });
  s.ball([0, 0.815, -0.485], [0.150, 0.205, 0.175], coat, { name: 'c', melt: 0.09 });
  s.paint('c', [0, 1.22, 0.05], [0.16, 0.16, 0.62], deep, 0.090);
  s.paint('c', [0, 0.95, 0.745], [0.105, 0.190, 0.105], white, 0.030);
  s.paint('c', [0, 0.545, 0.04], [0.24, 0.130, 0.52], pale, 0.070);
  s.paint('c', [0, 0.900, -0.650], [0.27, 0.380, 0.270], pale, 0.130);
  for (const a of S2) {
    s.paint('c', [a * 0.24, 0.80, 0.06], [0.09, 0.050, 0.36], light(coat, 0.30), 0.050);
    const R = k => LEGS[k].map(([x, y, z]) => [a * x, y, z]), f = R('f'), b = R('h');
    s.newBone('f1_' + T(a), 'body', f[0]); s.cone(V.add(f[0], [a * -0.015, 0.03, 0.02]), f[1], 0.140, 0.084, coat, { name: 'c', melt: 0.09, scale: [0.72, 1, 1] });
    s.newBone('f2_' + T(a), 'f1_' + T(a), f[1]); s.cone(f[1], V.mix(f[1], f[2], 0.62), 0.078, 0.050, mixc(coat, deep, 0.4), { name: 'l', melt: 0.06 });
    s.newBone('h1_' + T(a), 'body', b[0]); s.cone(V.add(b[0], [a * -0.01, -0.02, 0.0]), b[1], 0.185, 0.118, coat, { name: 'c', melt: 0.09, scale: [0.68, 1, 1] });
    s.newBone('h2_' + T(a), 'h1_' + T(a), b[1]); s.cone(b[1], V.mix(b[1], b[2], 0.62), 0.104, 0.056, mixc(coat, deep, 0.4), { name: 'l', melt: 0.07 });
  }
  s.newBone('tail', 'body', [0, 1.06, 0.69]); s.cone([0, 1.060, 0.68], [0, 0.930, 0.755], 0.045, 0.024, white, { name: 't', melt: 0.03 });
  // A thick low neck with the long mane under it.
  s.use('neck');
  s.cone([0, 0.985, -0.46], [0, 1.165, -0.855], 0.205, 0.122, mixc(coat, pale, 0.70), { name: 'n', melt: 0.13, scale: [0.80, 1, 1] });
  s.limb([[0, 1.050, -0.905], [0, 0.900, -0.830], [0, 0.745, -0.670]], [0.070, 0.098, 0.060], white, { name: 'm', melt: 0.09 });
  s.paint('n', [0, 1.23, -0.55], [0.11, 0.12, 0.26], coat, 0.080);
  s.reach = 0.05; s.carve(o.cell || 0.029);
  for (const a of S2) for (const k of ['f', 'h']) {
    const L = LEGS[k].map(([x, y, z]) => [a * x, y, z]), t = T(a), r = k === 'f' ? [0.052, 0.044, 0.0275, 0.034] : [0.058, 0.043, 0.0285, 0.035];
    s.use(k + '2_' + t); s.cone(V.mix(L[1], L[2], 0.42), L[2], r[0], r[1], deep, { name: 'l', melt: 0.02 });
    s.newBone(k + '3_' + t, k + '2_' + t, L[2]); s.cone(L[2], V.mix(L[2], L[3], 0.5), r[1], r[2], deep, { name: 'l', melt: 0.025 }); s.cone(V.mix(L[2], L[3], 0.5), L[3], r[2], r[3], deep, { name: 'l', melt: 0.015 });
    s.newBone(k + '4_' + t, k + '3_' + t, L[3]);
    s.cone(L[3], V.mix(L[3], L[4], 0.42), 0.036, 0.040, mixc(deep, white, 0.62), { name: 'sock', melt: 0.014 });
    // Wide split hooves and the two small claws behind them.
    for (const b of S2) { s.cone(V.add(V.mix(L[3], L[4], 0.58), [b * 0.019, 0, 0]), V.add(L[4], [b * 0.031, 0.022, -0.020]), 0.032, 0.028, hoof, { name: 'hoof', melt: 0.008, shine: 0.32 }); s.cone(V.add(V.mix(L[3], L[4], 0.42), [b * 0.022, 0, 0.026]), V.add(V.mix(L[3], L[4], 0.75), [b * 0.027, 0, 0.044]), 0.014, 0.009, hoof, { name: 'hoof', melt: 0.006, shine: 0.32 }); }
  }
  s.reach = 0.015; s.carve(0.0170);
  // Head: long and deep, with a broad furry muzzle.
  s.newBone('head', 'neck', J); const face = mixc(coat, deep, 0.45);
  s.cone(h(0, 1.300, -0.785), h(0, 1.385, -0.885), 0.108 * K, 0.088 * K, mixc(coat, pale, 0.55), { name: 'h', melt: 0, scale: [0.90, 1, 1] });
  s.ball(h(0, 1.398, -0.915), m([0.074, 0.076, 0.105]), face, { name: 'h', melt: 0.04 });
  s.cone(h(0, 1.374, -0.955), h(0, 1.272, -1.160), 0.068 * K, 0.054 * K, face, { name: 'h', melt: 0.05, scale: [0.86, 1, 1] });
  s.cone(h(0, 1.325, -0.925), h(0, 1.238, -1.120), 0.058 * K, 0.044 * K, face, { name: 'h', melt: 0.04, scale: [0.95, 1, 1] });
  s.ball(h(0, 1.256, -1.178), m([0.056, 0.049, 0.046]), face, { name: 'h', melt: 0.03 });
  s.paint('h', h(0, 1.375, -1.040), m([0.040, 0.10, 0.150]), deep, 0.035); s.paint('h', h(0, 1.246, -1.205), m([0.080, 0.056, 0.050]), mixc(deep, white, 0.62), 0.014); s.paint('h', h(0, 1.215, -1.02), m([0.060, 0.050, 0.140]), mixc(coat, pale, 0.6), 0.030);
  const nose = S2.map(a => s.hollow(h(a * 0.031, 1.270, -1.212), m([0.012, 0.010, 0.016]))); for (const x of s.shapes) x.dig = nose;
  for (const a of S2) { s.paint('h', h(a * 0.031, 1.270, -1.208), m([0.013, 0.011, 0.018]), [0.06, 0.04, 0.05], 0.003); s.paint('h', h(a * 0.066, 1.402, -0.968), m([0.024, 0.026, 0.032]), mixc(face, pale, 0.22), 0.010); }
  s.limb([[-0.046, 1.236, -1.140], [-0.030, 1.231, -1.194], [0, 1.230, -1.210], [0.030, 1.231, -1.194], [0.046, 1.236, -1.140]].map(p => h(...p)), m([0.003, 0.004, 0.004, 0.004, 0.003]), [0.12, 0.08, 0.08], { name: 'mouth', melt: 0.004 });
  for (const a of S2) {
    s.newBone('ear_' + T(a), 'head', h(a * 0.066, 1.425, -0.845));
    s.ball(h(a * 0.128, 1.440, -0.818), m([0.078, 0.036, 0.020]), face, { name: 'e', melt: 0.022, turn: [0, a * 0.42, a * 0.20] }); s.paint('e', h(a * 0.136, 1.440, -0.842), m([0.058, 0.022, 0.018]), pale, 0.010, [0, a * 0.42, a * 0.20]);
    s.use('head');
  }
  s.reach = 0.012; s.carve(0.0135);
  s.newBone('eyes', 'head', h(0, 1.405, -0.97));
  for (const a of S2) { const o = h(a * 0.40, 1.410, -1.06), e = s.hit(o, V.sub(h(0, 1.402, -0.955), o), 'h'); s.dot(V.add(e, [a * -0.003, 0, 0]), m([0.0115, 0.0150, 0.0175]), [0.06, 0.035, 0.03], 1); s.dot(V.add(e, m([a * 0.0070, 0.0070, -0.0060])), m([0.0024, 0.0030, 0.0032]), [1, 1, 1], 0, [0, 0, 0], 6); }
  s.use('head');
  if (!o.child) {
    // Heavy beams that sweep back, out and forward again, with a broad blade over the face. No two sides are the same.
    const bark = t => { const k = 0.82 + 0.30 * noise3(t * 23, o.odd * 9, 3); return mixc(hex('#3e2b20'), hex('#a58a68'), Math.min(1, Math.max(0, t * 1.25 - 0.12))).map(x => x * k); };
    for (const a of S2) {
      const w = a > 0 ? 1 : 0.94 + 0.10 * o.odd, P = L => L.map(([x, y, z], i) => h(a * x * w, 1.455 + (y - 1.455) * (a > 0 ? 1 : 1.03 - 0.07 * o.odd), z + (a > 0 ? 0 : 0.025 * Math.sin(i * 2 + o.odd * 5)))), tip = t => bark(0.42 + t * 0.60);
      const A = [[0.034, 1.450, -0.885], [0.090, 1.555, -0.765], [0.205, 1.675, -0.580], [0.330, 1.860, -0.480], [0.400, 2.060, -0.530], [0.385, 2.225, -0.700], [0.320, 2.320, -0.890]];
      s.tube(P(A), m([0.0290, 0.0250, 0.0225, 0.0210, 0.0195, 0.0160, 0.0070]), bark, { sides: 10, steps: 5 });
      s.tube(P([[0.050, 1.490, -0.870], [0.075, 1.545, -0.990], [0.055, 1.560, -1.095], [0.045, 1.545, -1.160]]), m([0.019, 0.017, 0.019, 0.010]), tip, { flat: 1.9 });
      if (a > 0 === o.odd < 0.5) for (const [x, y, z] of [[0.030, 1.660, -1.130], [0.045, 1.615, -1.200], [0.060, 1.545, -1.225], [0.072, 1.480, -1.180]]) s.tube(P([[0.056, 1.560, -1.080], [(0.056 + x) / 2, (1.56 + y) / 2, (-1.08 + z) / 2 - 0.01], [x, y, z]]), m([0.0145, 0.0120, 0.0050]), tip, { sides: 7 });
      s.tube(P([[0.130, 1.600, -0.695], [0.190, 1.680, -0.830], [0.215, 1.790, -0.935], [0.195, 1.880, -0.985]]), m([0.0185, 0.0165, 0.0150, 0.0060]), tip, { flat: 1.4 });
      s.tube(P([[0.205, 1.730, -0.880], [0.260, 1.755, -0.960], [0.275, 1.800, -1.010]]), m([0.0125, 0.0100, 0.0045]), tip, { sides: 7 }); s.tube(P([[0.212, 1.790, -0.930], [0.255, 1.870, -0.950]]), m([0.0115, 0.0045]), tip, { sides: 7 });
      s.tube(P([[0.318, 1.835, -0.485], [0.365, 1.900, -0.395], [0.375, 1.985, -0.345]]), m([0.0155, 0.0120, 0.0050]), tip, { sides: 7 });
      s.tube(P([[0.400, 2.090, -0.555], [0.455, 2.200, -0.520], [0.470, 2.320, -0.550]]), m([0.0165, 0.0130, 0.0055]), tip, { sides: 7 });
      s.tube(P([[0.392, 2.190, -0.650], [0.435, 2.320, -0.665], [0.425, 2.435, -0.730]]), m([0.0155, 0.0125, 0.0050]), tip, { sides: 7 });
      s.tube(P([[0.355, 2.280, -0.795], [0.375, 2.385, -0.825], [0.350, 2.470, -0.905]]), m([0.0130, 0.0105, 0.0045]), tip, { sides: 7 });
    }
  }
  return s;
}
make('deer', () => deer({ coat: '#735c49', deep: '#41332a', pale: '#d9cbb6', odd: 0.2 }));
make('deer_pale', () => deer({ coat: '#b3a28e', deep: '#6f5e50', pale: '#ebe3d6', odd: 0.8 }));
make('calf', () => deer({ coat: '#866a52', deep: '#4c3b30', pale: '#d8c8b2', child: 1 }));

// ---------------- Polar bear and snow leopard ----------------
// Height and depth of shoulder or hip, elbow or knee, wrist or hock, paw joint, toes. The same numbers are in actors.js.
const PAWS = {
  bear: { x: 0.215, f: [[0.980, -0.480], [0.640, -0.360], [0.200, -0.460], [0.085, -0.480], [0.050, -0.640]], h: [[0.960, 0.620], [0.600, 0.420], [0.220, 0.640], [0.085, 0.560], [0.050, 0.390]] },
  leopard: { x: 0.082, f: [[0.500, -0.340], [0.335, -0.270], [0.115, -0.325], [0.045, -0.335], [0.026, -0.405]], h: [[0.500, 0.420], [0.340, 0.300], [0.155, 0.470], [0.045, 0.420], [0.026, 0.345]] },
};
function legs(s, kind, colour, low, r, part) { // part 1: thighs with the body, part 2: lower legs and paws
  for (const a of S2) for (const k of ['f', 'h']) {
    const t = T(a), L = PAWS[kind][k].map(([y, z]) => [a * PAWS[kind].x, y, z]), R = r[k];
    if (part === 1) { s.newBone(k + '1_' + t, 'body', L[0]); s.cone(V.add(L[0], [a * -R[0] * 0.25, 0, 0]), L[1], R[0], R[1], colour, { name: 'c', melt: R[0] * 0.7, scale: [0.74, 1, 1], shine: r.mark }); s.newBone(k + '2_' + t, k + '1_' + t, L[1]); s.cone(L[1], V.mix(L[1], L[2], 0.55), R[1] * 0.92, R[2], colour, { name: 'c', melt: R[1] * 0.6, shine: r.mark }); continue; }
    s.use(k + '2_' + t); s.cone(V.mix(L[1], L[2], 0.35), L[2], R[2] * 1.02, R[3], low, { name: 'l', melt: 0.02, shine: r.mark });
    s.newBone(k + '3_' + t, k + '2_' + t, L[2]); s.cone(L[2], L[3], R[3], R[4], low, { name: 'l', melt: 0.03, shine: r.mark });
    s.newBone(k + '4_' + t, k + '3_' + t, L[3]); const w = r.paw, m = V.mix(L[3], L[4], 0.45);
    s.ball([m[0], w * 0.62, m[2]], [w, w * 0.62, w * 1.25], low, { name: 'l', melt: w * 0.4, shine: r.mark });
    for (let i = 0; i < 4; i++) { const x = (i - 1.5) * w * 0.50, z = L[4][1] !== undefined ? L[4][2] - w * 0.25 + Math.abs(i - 1.5) * w * 0.16 : 0; s.ball([L[4][0] + x, w * 0.42, z], [w * 0.31, w * 0.40, w * 0.46], low, { name: 'l', melt: w * 0.16, shine: r.mark }); if (r.claw) s.cone([L[4][0] + x, w * 0.40, z - w * 0.38], [L[4][0] + x, w * 0.14, z - w * 0.72], w * 0.10, w * 0.035, hex('#2b2523'), { name: 'claw', melt: 0.002, shine: 0.4 }); }
  }
}
function bear(cub) {
  const s = new Sculpt(), fur = hex('#fbf1dc'), low = hex('#f0e2c6'), pale = hex('#fffaf0'), black = hex('#1b181b'), K = cub ? 1.42 : 1, N = [0, 1.15, -1.06], h = (x, y, z) => [x * K, N[1] + (y - N[1]) * K, N[2] + (z - N[2]) * K], m = r => r.map(q => q * K); s.big = 2.2;
  s.hair = ([x, y, z]) => z < -0.98 && y > 0.95 ? 0.010 + 0.016 * Math.max(0, Math.min(1, (z + 1.22) / 0.2)) : y < 0.16 ? 0.012 : 0.030 + 0.018 * Math.max(0, Math.min(1, (0.80 - y) / 0.25)) * (y > 0.35 ? 1 : (y - 0.16) / 0.19);
  s.newBone('body', '', [0, 0.98, 0]);
  s.cone([0, 1.00, 0.52], [0, 0.99, -0.42], 0.395, 0.365, fur, { name: 'c', melt: 0, scale: [0.88, 1, 1] });
  s.ball([0, 1.03, 0.66], [0.325, 0.375, 0.330], fur, { name: 'c', melt: 0.14 }); s.ball([0, 0.86, 0.10], [0.340, 0.310, 0.600], fur, { name: 'c', melt: 0.12 }); s.ball([0, 1.07, -0.50], [0.290, 0.335, 0.330], fur, { name: 'c', melt: 0.14 });
  s.cone([0, 1.06, 0.96], [0, 0.97, 1.05], 0.075, 0.045, fur, { name: 'c', melt: 0.05 });
  s.paint('c', [0, 0.50, 0.05], [0.40, 0.20, 0.80], low, 0.10); s.paint('c', [0, 1.52, 0], [0.30, 0.22, 1.00], pale, 0.12);
  const r = { f: [0.225, 0.158, 0.128, 0.108, 0.098], h: [0.275, 0.185, 0.135, 0.105, 0.098], paw: 0.118, claw: 1, mark: 0 };
  legs(s, 'bear', fur, low, r, 1);
  s.newBone('neck', 'body', [0, 1.08, -0.64]); s.cone([0, 1.07, -0.58], [0, 1.15, -1.04], 0.275, 0.165 * (cub ? 1.2 : 1), fur, { name: 'c', melt: 0.13, scale: [0.88, 1, 1] });
  s.reach = 0.07; s.carve(0.045);
  legs(s, 'bear', fur, low, r, 2); s.reach = 0.03; s.carve(0.0225);
  s.newBone('head', 'neck', N);
  s.cone([0, 1.14, -0.98], h(0, 1.185, -1.13), 0.165 * (cub ? 1.2 : 1), 0.125 * K, fur, { name: 'h', melt: 0 }); s.ball(h(0, 1.195, -1.165), m([0.138, 0.128, 0.165]), fur, { name: 'h', melt: 0.05 });
  for (const a of S2) { s.ball(h(a * 0.070, 1.145, -1.170), m([0.080, 0.085, 0.115]), fur, { name: 'h', melt: 0.05 }); s.newBone('ear_' + T(a), 'head', h(a * 0.100, 1.262, -1.085)); s.ball(h(a * 0.112, 1.300, -1.085), m([0.046, 0.050, 0.026]), fur, { name: 'h', melt: 0.022, turn: [0, a * -0.35, 0] }); s.use('head'); s.paint('h', h(a * 0.108, 1.302, -1.112), m([0.028, 0.031, 0.020]), hex('#a8917c'), 0.010); }
  s.cone(h(0, 1.172, -1.250), h(0, 1.128, -1.435), 0.088 * K, 0.060 * K, fur, { name: 'h', melt: 0.05, scale: [0.94, 1, 1] }); s.cone(h(0, 1.110, -1.250), h(0, 1.082, -1.405), 0.055 * K, 0.036 * K, fur, { name: 'h', melt: 0.012, scale: [1.05, 1, 1] });
  s.ball(h(0, 1.150, -1.482), m([0.040, 0.030, 0.026]), black, { name: 'nose', melt: 0.012, shine: 0.75 });
  s.limb([h(-0.056, 1.098, -1.330), h(-0.038, 1.094, -1.425), h(0, 1.098, -1.462), h(0.038, 1.094, -1.425), h(0.056, 1.098, -1.330)], [0.004, 0.006, 0.007, 0.006, 0.004].map(q => q * K), black, { name: 'mouth', melt: 0.003 });
  s.reach = 0.02; s.carve(cub ? 0.0165 : 0.0135);
  s.newBone('eyes', 'head', h(0, 1.215, -1.26));
  for (const a of S2) { const o = h(a * 0.32, 1.222, -1.62), e = s.hit(o, V.sub(h(a * 0.045, 1.216, -1.255), o), 'h'); s.dot(e, m([0.0155, 0.0165, 0.0155]), [0.05, 0.035, 0.03], 1); s.dot(V.add(e, m([a * 0.004, 0.007, -0.013])), m([0.0042, 0.0042, 0.0035]), [1, 1, 1], 0, [0, 0, 0], 6); }
  return s;
}
make('bear', () => bear(false)); make('cub', () => bear(true));
make('leopard', () => { // The spots are drawn by the shader, wherever "shine" is MARK.
  const s = new Sculpt(), MARK = 0.06, fur = hex('#cbc3b6'), white = hex('#f6f2ea'), dusk = hex('#b3aa9d'), black = hex('#2a272b'), o = { shine: MARK };
  s.hair = ([x, y, z]) => z > 0.60 ? 0.024 : z < -0.56 && y > 0.60 ? (z < -0.66 ? 0.004 : 0.011) : y < 0.10 ? 0.006 : y < 0.30 ? 0.010 : y < 0.42 ? 0.028 : 0.016;
  s.newBone('body', '', [0, 0.50, 0]);
  s.cone([0, 0.505, 0.36], [0, 0.500, -0.28], 0.138, 0.150, fur, { name: 'c', melt: 0, scale: [0.84, 1, 1], ...o }); s.ball([0, 0.515, 0.42], [0.118, 0.148, 0.155], fur, { name: 'c', melt: 0.05, ...o }); s.ball([0, 0.485, -0.335], [0.114, 0.160, 0.155], fur, { name: 'c', melt: 0.06, ...o }); s.ball([0, 0.440, 0.06], [0.108, 0.105, 0.290], fur, { name: 'c', melt: 0.05, ...o });
  s.paint('c', [0, 0.290, 0.03], [0.130, 0.105, 0.480], white, 0.035, [0, 0, 0], 0); s.paint('c', [0, 0.690, 0.05], [0.070, 0.075, 0.520], dusk, 0.05);
  const r = { f: [0.098, 0.066, 0.049, 0.041, 0.040], h: [0.122, 0.076, 0.051, 0.038, 0.038], paw: 0.050, mark: MARK };
  legs(s, 'leopard', fur, mixc(fur, white, 0.35), r, 1);
  s.newBone('neck', 'body', [0, 0.550, -0.400]); s.cone([0, 0.540, -0.380], [0, 0.660, -0.560], 0.118, 0.088, fur, { name: 'c', melt: 0.06, ...o }); s.paint('c', [0, 0.500, -0.560], [0.085, 0.140, 0.085], white, 0.030, [0, 0, 0], 0);
  s.reach = 0.03; s.carve(0.0205);
  legs(s, 'leopard', fur, mixc(fur, white, 0.35), r, 2); s.reach = 0.012; s.carve(0.0100);
  for (let i = 0; i < 8; i++) { const at = [0, 0.530 - i * 0.004, 0.520 + i * 0.125], to = [0, 0.526 - i * 0.004, 0.645 + i * 0.125], w = q => 0.043 + 0.012 * Math.sin(Math.min(1, q / 8) * Math.PI) - (q > 7 ? 0.008 : 0); s.newBone('tail_' + i, i ? 'tail_' + (i - 1) : 'body', at); s.cone(at, to, w(i), w(i + 1), i > 6 ? black : fur, { name: i > 6 ? 'tip' : 'tail', melt: 0.012, shine: i > 6 ? 0 : MARK }); }
  s.reach = 0.03; s.carve(0.0170);
  s.newBone('head', 'neck', [0, 0.655, -0.555]);
  s.cone([0, 0.640, -0.540], [0, 0.690, -0.610], 0.090, 0.082, fur, { name: 'h', melt: 0, ...o }); s.ball([0, 0.700, -0.630], [0.092, 0.080, 0.096], fur, { name: 'h', melt: 0.03, ...o });
  for (const a of S2) { s.ball([a * 0.052, 0.664, -0.640], [0.044, 0.040, 0.056], fur, { name: 'h', melt: 0.03, ...o }); s.ball([a * 0.0215, 0.6640, -0.7180], [0.0270, 0.0220, 0.0270], fur, { name: 'h', melt: 0.016, ...o }); s.newBone('ear_' + T(a), 'head', [a * 0.062, 0.745, -0.606]); s.ball([a * 0.066, 0.772, -0.606], [0.034, 0.034, 0.015], fur, { name: 'h', melt: 0.016, turn: [-0.15, a * -0.35, a * -0.25], ...o }); s.use('head'); s.paint('h', [a * 0.064, 0.772, -0.622], [0.022, 0.023, 0.012], white, 0.006, [0, 0, 0], 0); s.paint('h', [a * 0.036, 0.7000, -0.712], [0.027, 0.0230, 0.030], white, 0.006, [0, 0, 0], 0); s.paint('h', [a * 0.024, 0.660, -0.735], [0.034, 0.024, 0.036], white, 0.006, [0, 0, 0], 0); }
  s.cone([0, 0.716, -0.700], [0, 0.690, -0.736], 0.024, 0.0165, fur, { name: 'h', melt: 0.018 }); s.ball([0, 0.640, -0.700], [0.026, 0.017, 0.026], white, { name: 'h', melt: 0.014 });
  s.ball([0, 0.6860, -0.7480], [0.0155, 0.0100, 0.0090], hex('#b77a74'), { name: 'nose', melt: 0.005, shine: 0.5 });
  s.limb([[-0.032, 0.6510, -0.7240], [-0.014, 0.6480, -0.7420], [0, 0.6570, -0.7450], [0.014, 0.6480, -0.7420], [0.032, 0.6510, -0.7240]], [0.0014, 0.0022, 0.0024, 0.0022, 0.0014], black, { name: 'mouth', melt: 0.002 });
  s.reach = 0.012; s.carve(0.0088);
  s.newBone('eyes', 'head', [0, 0.708, -0.700]);
  for (const a of S2) { const e = s.hit([a * 0.062, 0.712, -0.95], V.sub([a * 0.034, 0.708, -0.66], [a * 0.062, 0.712, -0.95]), 'h'), t = [0, a * -0.32, a * 0.16]; s.dot(V.add(e, [0, 0, 0.0030]), [0.0150, 0.0108, 0.0085], black, 0.2, t); s.dot(V.add(e, [a * 0.0008, 0, -0.0010]), [0.0118, 0.0086, 0.0078], hex('#b9c98a'), 0.9, t); s.dot(V.add(e, [a * 0.0016, 0, -0.0072]), [0.0042, 0.0048, 0.0030], [0.02, 0.02, 0.02], 1, t); s.dot(V.add(e, [a * 0.0016 + 0.003, 0.0030, -0.0095]), [0.0018, 0.0018, 0.0014], [1, 1, 1], 0, t, 6); }
  s.use('head'); for (const a of S2) for (let i = 0; i < 4; i++) s.tube([[a * 0.036, 0.668 - i * 0.005, -0.732], [a * 0.080, 0.674 - i * 0.012, -0.742], [a * 0.122, 0.664 - i * 0.019, -0.728]], [0.0011, 0.0009, 0.0005], [0.98, 0.98, 0.97], { sides: 4, steps: 2 });
  return s;
});

// ---------------- Things ----------------
make('binoculars', () => {
  const s = new Sculpt(), b = hex('#23262d'); s.newBone('body', '', [0, 0, 0]);
  for (const a of S2) { s.cone([a * 0.034, 0, 0.050], [a * 0.034, 0, -0.020], 0.022, 0.026, b, { name: 'b', melt: 0.004, shine: 0.3 }); s.cone([a * 0.040, 0, -0.030], [a * 0.040, 0, -0.092], 0.031, 0.035, b, { name: 'b', melt: 0.02, shine: 0.3 }); s.ball([a * 0.034, 0, 0.066], [0.022, 0.022, 0.014], dark(b, 0.4), { name: 'cup', melt: 0.003 }); s.ball([a * 0.040, 0, -0.118], [0.028, 0.028, 0.013], hex('#ff9d3d'), { name: 'lens', melt: 0.0005, shine: 1 }); }
  s.box([0, 0.006, 0.0], [0.030, 0.012, 0.030], 0.010, b, { name: 'b', melt: 0.01 }); s.ball([0, 0.020, 0.012], [0.009, 0.009, 0.014], hex('#8d939e'), { name: 'k', melt: 0.002 });
  return s.carve(0.0068);
});
make('phone', () => { const s = new Sculpt(); s.newBone('body', '', [0, 0, 0]); s.box([0, 0, 0], [0.080, 0.040, 0.006], 0.005, hex('#1c1e25'), { name: 'p', melt: 0, shine: 0.5 }); s.box([-0.052, 0.018, -0.007], [0.016, 0.014, 0.004], 0.004, hex('#e8ebf2'), { name: 'c', melt: 0.001 }); return s.carve(0.0055); });
make('mug', () => { const s = new Sculpt(); s.newBone('body', '', [0, 0, 0]); s.cone([0, -0.035, 0], [0, 0.030, 0], 0.040, 0.041, hex('#e23b34'), { name: 'm', melt: 0, cut: [[[0, 1, 0], 0.045], [[0, -1, 0], 0.045]], dig: [s.hollow([0, 0.050, 0], [0.034, 0.045, 0.034])] }); s.paint('m', [0, 0.05, 0], [0.034, 0.047, 0.034], hex('#4a2a18'), 0.002); s.ring([0.050, 0, 0], 0.024, 0.007, 0.007, hex('#e23b34'), { name: 'm', melt: 0.004, turn: [Math.PI / 2, 0, 0] }); return s.carve(0.0065); });
make('bell', () => { const s = new Sculpt(); s.newBone('body', '', [0, 0, 0]); s.cone([0, 0.02, 0], [0, -0.075, 0], 0.030, 0.055, hex('#e8b13a'), { name: 'm', melt: 0, scale: [1, 1, 0.75], cut: [[[0, -1, 0], 0.085]], shine: 0.9 }); s.ball([0, -0.090, 0], [0.014, 0.018, 0.014], hex('#6b4a1c'), { name: 'k', melt: 0.001 }); s.ring([0, 0.062, 0], 0.024, 0.008, 0.008, hex('#8a3b24'), { name: 'h', melt: 0.004, turn: [Math.PI / 2, 0, 0] }); return s.carve(0.0075); });

function tent(main, second) {
  const s = new Sculpt(), R = 1.45, H = 1.42, A = hex(main), B = hex(second), pole = hex('#33384a'), snow = [0.95, 0.98, 1]; s.newBone('body', '', [0, 0, 0]);
  // A dome over two crossed poles. Cloth hangs in a little between the poles. u goes around, v goes up.
  const skin = (u, v, grow = 1) => {
    const a = u * Math.PI * 2 + Math.PI / 4, e = v * Math.PI / 2, sag = 1 - 0.085 * Math.sin((a - Math.PI / 4) * 2) ** 2 * Math.cos(e) - 0.012 * Math.sin(a * 11) * Math.cos(e) ** 2 * (1 - v);
    const sq = 1 / Math.pow(Math.abs(Math.cos(a - Math.PI / 4)) ** 5 + Math.abs(Math.sin(a - Math.PI / 4)) ** 5, 0.2), r = R * (1 + (sq - 1) * -0.10) * sag * Math.pow(Math.cos(e), 0.82) * grow;
    return [Math.sin(a) * r, H * Math.sin(e) * grow - 0.02, Math.cos(a) * r];
  };
  // The door is at -z.
  const door = p => { const x = Math.abs(p[0]) / 0.46, y = p[1] / 0.98; return p[2] < 0 && x * x + Math.max(0, y - 0.25) ** 2 * 1.75 < 1; };
  s.sheet(128, 34, (u, v) => {
    const p = skin(u, v), a = u * 4 % 1, seam = Math.min(a, 1 - a) < 0.012, n = noise3(p[0] * 3, p[1] * 3, p[2] * 3);
    let c = Math.floor(u * 4) % 2 ? A : B; c = v < 0.13 ? dark(A, 0.35) : c; if (seam) c = dark(c, 0.35);
    c = c.map(x => x * (0.88 + 0.16 * v + 0.06 * n)); if (v > 0.80 + 0.12 * n) c = mixc(c, snow, 0.92);
    const w = p[1] > 0.02 && door(p); if (w) return { p: [p[0], p[1], p[2] + 0.03], c: [1.0, 0.74 - 0.20 * p[1], 0.36 - 0.16 * p[1], 1] };
    return { p, c: [...c, 0.06] };
  });
  for (const k of [0, 1]) s.tube(Array.from({ length: 17 }, (_, i) => { const t = i / 16 * 2 - 1, p = skin(k * 0.25 + (t < 0 ? 0 : 0.5), 1 - Math.abs(t), 1.012); return p; }), Array(17).fill(0.017), pole, { sides: 6, steps: 2, shine: 0.4 });
  // Door frame, rolled flap.
  const arch = Array.from({ length: 15 }, (_, i) => { const t = i / 14 * Math.PI, x = -Math.cos(t) * 0.47, y = Math.max(0.0, 0.245 + Math.sin(t) * 0.745) * (i === 0 || i === 14 ? 0 : 1); let z = -R; for (let q = 0; q < 1; q += 0.004) { const p = skin(0.375, q); } return [x, y, z]; });
  for (const p of arch) { let best = 9, z = -1; for (let u = 0.40; u < 0.86; u += 0.004) for (let v = 0; v < 0.85; v += 0.02) { const q = skin(u, v, 1.0), d = (q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2; if (q[2] < 0 && d < best) { best = d; z = q[2]; } } p[2] = z - 0.012; }
  s.tube(arch, Array(15).fill(0.022), dark(A, 0.30), { sides: 7, steps: 2 });
  s.tube([[0.50, 0.93, arch[11][2] + 0.03], [0.545, 0.60, arch[13][2] + 0.02], [0.555, 0.22, arch[14][2]]], [0.045, 0.062, 0.050], light(A, 0.12), { sides: 9 });
  // Guy lines and pegs.
  for (let i = 0; i < 4; i++) { const p = skin(i / 4, 0.42, 1.01), g = skin(i / 4, 0, 1.55); s.tube([p, V.mix(p, g, 0.5), [g[0], 0.02, g[2]]], [0.006, 0.006, 0.006], [0.95, 0.55, 0.2], { sides: 5, steps: 1 }); s.tube([[g[0], -0.05, g[2]], [g[0] * 1.03, 0.16, g[2] * 1.03]], [0.014, 0.014], hex('#8a93a3'), { sides: 6, steps: 1 }); }
  // Snow pushed up around the tent, not at the door.
  s.big = 3;
  for (let i = 0; i < 18; i++) { const u = i / 18, p = skin(u, 0, 1.08); if (p[2] < -0.8 && Math.abs(p[0]) < 0.75) continue; s.ball([p[0], -0.03, p[2]], [0.36, 0.13 + 0.05 * Math.sin(i * 5), 0.36], snow, { name: 's', melt: i ? 0.14 : 0, bump: 0.02, bumpAt: 4 }); }
  s.carve(0.06);
  return s;
}
make('tent', () => tent('#f0702a', '#ffb13c')); make('tent2', () => tent('#13808a', '#e9f2f0'));

// Small mountain houses. The door looks along -z. Windows are lamps.
function cabin(red) {
  const s = new Sculpt(), wood = hex(red ? '#9c3328' : '#8a5a38'), deep = dark(wood, 0.35), trim = hex(red ? '#f3efe6' : '#5b3a25'), snow = [0.95, 0.985, 1], stone = hex('#8b8791'), W = 2.3, D = 1.9, H = 2.3, lampy = [1.0, 0.76, 0.36, 1]; s.newBone('body', '', [0, 0, 0]); s.big = 3.5;
  const plank = (x, y, z, hx, hy, hz, c, shine = 0.05) => { const P = [[-1, 0, 0], [1, 0, 0], [0, -1, 0], [0, 1, 0], [0, 0, -1], [0, 0, 1]]; for (const q of P) { const u = V.cross(q, Math.abs(q[1]) ? [0, 0, 1] : [0, 1, 0]), v = V.cross(q, u), h = [hx, hy, hz], at = (i, j) => [0, 1, 2].map(k => [x, y, z][k] + (q[k] + u[k] * i + v[k] * j) * h[k]), id = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([i, j]) => s.point(at(i, j), q, [...c.slice(0, 3), c[3] === undefined ? shine : c[3]])); s.i.push(id[0], id[1], id[2], id[0], id[2], id[3]); } };
  plank(0, H / 2, 0, W - 0.02, H / 2, D - 0.02, dark(deep, 0.5)); plank(0, -0.95, 0, W + 0.24, 1.10, D + 0.24, stone);
  // Walls of round logs that cross at the corners, dark chinks between them.
  const n = 9, r = H / n / 2, log = (a, b, i) => { const end = hex(red ? '#c98a66' : '#d3a877'), c = i % 2 ? wood : mixc(wood, deep, 0.28); s.tube([a, V.mix(a, b, 0.012), V.mix(a, b, 0.33), V.mix(a, b, 0.66), V.mix(a, b, 0.988), b], [r * 0.95, r * 1.08, r * 1.12, r * 1.06, r * 1.08, r * 0.95], q => q < 0.01 || q > 0.99 ? end : c.map(x => x * (0.88 + 0.24 * noise3(q * 14, i * 3.1, 2))), { sides: 9, steps: 2 }); };
  for (let i = 0; i < n; i++) { const y = r + i * r * 2; for (const a of S2) { log([-W - 0.24, y, a * D], [W + 0.24, y, a * D], i); log([a * W, y + r, -D - 0.24], [a * W, y + r, D + 0.24], i + 5); } }
  for (const a of S2) for (let i = 0; i < 7; i++) { const y = H + r + i * r * 2, w = (W + 0.10) * (1 - (y - H + 0.02) / 1.72); if (w > 0.1) log([-w, y, a * D], [w, y, a * D], i + n); }
  // Roof boards with a thick, soft load of snow and drooping edges.
  const pitch = Math.atan2(1.66, W + 0.1), len = 1.62; for (const a of S2) { const c = [a * 1.30, H + 0.80, -0.12]; s.box(c, [len, 0.085, D + 0.60], 0.04, hex('#4a3224'), { name: 'roof', melt: 0.01, turn: [0, 0, a * -pitch] }); }
  s.carve(0.110);
  for (const a of S2) s.box([a * 1.27, H + 1.035, -0.12], [len + 0.02, 0.19, D + 0.66], 0.17, snow, { name: 'sn', melt: a > 0 ? 0.30 : 0, turn: [0, 0, a * -pitch] });
  for (let i = 0; i < 13; i++) { const a = i % 2 ? 1 : -1, z = -D - 0.55 + i * 0.36; s.ball([a * 2.62, H + 0.03 + 0.03 * Math.sin(i * 7), z], [0.17, 0.15, 0.30], snow, { name: 'sn', melt: 0.16 }); }
  s.carve(0.135);
  // Chimney of field stone.
  for (let y = 0; y < 5; y++) for (let k = 0; k < 4; k++) { const a = k * Math.PI / 2 + y * 0.8; s.ball([1.25 + Math.cos(a) * 0.17, H + 0.75 + y * 0.27, 0.75 + Math.sin(a) * 0.17], [0.23, 0.17, 0.23], mixc(stone, hex('#6b6672'), (y * 7 + k * 5) % 4 / 4), { name: 'c' + (y * 4 + k) % 3, melt: 0.015 }); }
  s.ball([1.25, H + 2.02, 0.75], [0.40, 0.11, 0.40], snow, { name: 'sn2', melt: 0.02 }); s.carve(0.065);
  // Door, step and windows with crossed bars and snowy sills.
  const F = -D - 0.16; plank(-0.75, 0.98, F, 0.50, 0.98, 0.05, trim); plank(-0.75, 0.95, F - 0.03, 0.40, 0.88, 0.05, hex(red ? '#2d4f6e' : '#a33b2c')); plank(-0.75, 1.38, F - 0.06, 0.20, 0.20, 0.035, lampy); plank(-1.02, 0.92, F - 0.10, 0.03, 0.05, 0.03, hex('#e8b13a'), 0.8);
  plank(-0.75, 0.10, F - 0.42, 0.80, 0.09, 0.40, hex('#7b7680')); plank(-0.75, 0.205, F - 0.45, 0.76, 0.03, 0.36, snow);
  const window_ = (x, y, z, w, h, side) => { const at = (a, b, c, ha, hb, hc, col) => side ? plank(x + side * c, y + b, z + a, hc, hb, ha, col) : plank(x + a, y + b, z - c, ha, hb, hc, col); at(0, 0, 0, w + 0.09, h + 0.09, 0.05, trim); at(0, 0, 0.035, w, h, 0.03, lampy); at(0, 0, 0.055, 0.028, h, 0.03, trim); at(0, 0, 0.055, w, 0.028, 0.03, trim); at(0, -h - 0.12, 0.07, w + 0.14, 0.05, 0.10, snow); };
  window_(0.95, 1.30, F, 0.42, 0.40, 0); window_(0, 2.92, F + 0.02, 0.26, 0.26, 0); for (const a of S2) { window_(a * (W + 0.16), 1.32, -0.55, 0.40, 0.40, a); window_(a * (W + 0.16), 1.32, 0.80, 0.34, 0.40, a); }
  for (const a of S2) { s.tube([[a * 2.35, H + 0.02, -D - 0.58], [0, H + 1.78, -D - 0.58]], [0.07, 0.07], trim, { sides: 6, steps: 1 }); s.tube([[a * 2.05, -0.2, -D - 0.50], [a * 2.05, H + 0.22, -D - 0.50]], [0.075, 0.065], trim, { sides: 8, steps: 1 }); }
  // Firewood on one side, snow piled against the walls.
  for (let y = 0; y < 4; y++) for (let i = 0; i < 7 - y; i++) s.tube([[W + 0.30, 0.24 + y * 0.17, 0.95 - 1.9 * 0 + (i - 3 + y * 0.5) * 0.19 + 0.2], [W + 0.80, 0.24 + y * 0.17, 1.15 + (i - 3 + y * 0.5) * 0.19]], [0.088, 0.088], t => t > 0.5 ? hex('#d3a877') : hex('#7d5638'), { sides: 7, steps: 1 });
  for (let i = 0; i < 20; i++) { const u = i / 20 * Math.PI * 2, x = Math.cos(u) * (W + 0.5), z = Math.sin(u) * (D + 0.5); if (z < -1.6 && x < 0.1 && x > -1.7) continue; s.ball([x, -0.12, z], [0.75, 0.30 + 0.10 * Math.sin(i * 5), 0.60], snow, { name: 'p', melt: 0.22 }); }
  s.carve(0.17);
  return s;
}
make('cabin', () => cabin(false)); make('cabin2', () => cabin(true));

// Pip's goggles, worn over the eyes. The middle of the head is at 0, so they turn up onto the forehead.
make('fire', () => { // stones, logs and a pot on a tripod
  const s = new Sculpt(), bark = hex('#5b3d2a'); s.newBone('body', '', [0, 0, 0]);
  for (let i = 0; i < 11; i++) { const a = i / 11 * Math.PI * 2; s.ball([Math.cos(a) * 0.46, 0.05, Math.sin(a) * 0.46], [0.115, 0.095 + 0.02 * Math.sin(i * 3), 0.105], hex(['#8b8791', '#75727f', '#9c97a0'][i % 3]), { name: 's' + i, melt: 0.004, bump: 0.018, bumpAt: 9, turn: [0, i, 0.2] }); }
  s.ball([0, -0.03, 0], [0.42, 0.09, 0.42], [0.16, 0.11, 0.11], { name: 'ash', melt: 0.02 });
  for (let i = 0; i < 5; i++) { const a = i / 5 * Math.PI * 2 + 0.3; s.cone([Math.cos(a) * 0.36, 0.07, Math.sin(a) * 0.36], [Math.cos(a) * -0.03, 0.40, Math.sin(a) * -0.03], 0.050, 0.040, i % 2 ? bark : dark(bark, 0.35), { name: 'l', melt: 0.004, bump: 0.008, bumpAt: 22 }); }
  s.carve(0.024);
  for (let i = 0; i < 3; i++) { const a = i / 3 * Math.PI * 2 + 0.5; s.tube([[Math.cos(a) * 0.72, 0, Math.sin(a) * 0.72], [Math.cos(a) * -0.05, 1.45, Math.sin(a) * -0.05]], [0.022, 0.017], hex('#6b4a32'), { sides: 7, steps: 1 }); }
  s.tube([[0, 1.36, 0], [0, 0.98, 0]], [0.006, 0.006], [0.25, 0.25, 0.28], { sides: 5, steps: 1 });
  s.ball([0, 0.80, 0], [0.165, 0.150, 0.165], hex('#2d3038'), { name: 'pot', melt: 0, cut: [[[0, 1, 0], 0.88]], shine: 0.4, dig: [s.hollow([0, 0.92, 0], [0.14, 0.10, 0.14])] }); s.ring([0, 0.88, 0], 0.142, 0.012, 0.012, hex('#4a4e59'), { name: 'rim', melt: 0.003 });
  s.carve(0.016); s.tube(Array.from({ length: 9 }, (_, i) => { const t = i / 8 * Math.PI; return [Math.cos(t) * 0.15, 0.88 + Math.sin(t) * 0.13, 0]; }), Array(9).fill(0.007), [0.3, 0.3, 0.34], { sides: 5, steps: 1 });
  return s;
});
make('log', () => { const s = new Sculpt(), b = hex('#6a4730'); s.newBone('body', '', [0, 0, 0]); s.cone([-0.80, 0.20, 0], [0.80, 0.20, 0], 0.215, 0.200, b, { name: 'b', melt: 0, bump: 0.018, bumpAt: 9, cut: [[[1, 0, 0], 0.80], [[-1, 0, 0], 0.80]] }); for (const a of S2) s.paint('b', [a * 0.86, 0.20, 0], [0.075, 0.170, 0.170], hex('#d9b483'), 0.006); s.ball([0, 0.415, 0.03], [0.62, 0.040, 0.13], [0.95, 0.98, 1], { name: 'sn', melt: 0.01, bump: 0.01, bumpAt: 6 }); return s.carve(0.032); });
make('skis', () => { // a pair of skis and poles standing in the snow
  const s = new Sculpt(); s.newBone('body', '', [0, 0, 0]);
  for (const a of S2) { s.box([a * 0.075, 0.75, a * 0.02], [0.045, 0.95, 0.010], 0.009, hex(a < 0 ? '#e23b34' : '#d6322c'), { name: 'k', melt: 0, turn: [0.10, 0, a * -0.045] }); s.box([a * 0.121, 1.765, 0.085 + a * 0.02], [0.043, 0.085, 0.010], 0.009, hex('#ffffff'), { name: 'k2', melt: 0.012, turn: [-0.30, 0, a * -0.045] }); s.box([a * 0.08, 0.72, -0.028], [0.034, 0.12, 0.022], 0.012, hex('#23262f'), { name: 'b', melt: 0.002, turn: [0.10, 0, a * -0.045] }); }
  s.carve(0.0165);
  for (const a of S2) { s.tube([[a * 0.24, -0.1, 0.04], [a * 0.17, 1.22, -0.03]], [0.011, 0.012], hex('#2b7fd6'), { sides: 7, steps: 1, shine: 0.5 }); s.tube([[a * 0.172, 1.10, -0.025], [a * 0.165, 1.27, -0.034]], [0.019, 0.021], hex('#1d2028'), { sides: 8, steps: 1 }); }
  return s;
});
make('rail', () => { // a rope fence, 3 m
  const s = new Sculpt(), w = hex('#8a5c3a'); s.newBone('body', '', [0, 0, 0]);
  for (const x of [-1.5, 0]) { s.cone([x, -0.4, 0], [x, 0.98, 0], 0.062, 0.055, w, { name: 'w' + x, melt: 0, bump: 0.008, bumpAt: 14 }); s.ball([x, 1.03, 0], [0.085, 0.050, 0.085], [0.95, 0.98, 1], { name: 'sn', melt: 0.01 }); }
  s.carve(0.024); for (const y of [0.80, 0.45]) s.tube([[-1.5, y, 0], [-0.75, y - 0.11, 0], [0, y, 0], [0.75, y - 0.11, 0], [1.5, y, 0]], Array(5).fill(0.021), hex('#e8b13a'), { sides: 7, steps: 4 }); return s;
});
function rock(seed, balls, cell) { // natural stone with snow lying on it
  const s = new Sculpt(), a = hex('#8d8792'), b = hex('#6d6977'); s.newBone('body', '', [0, 0, 0]); s.big = 9;
  balls.forEach(([at, r], i) => s.box(at, r, Math.min(...r) * 0.35, a, { name: 'r', melt: i ? 0.55 : 0, bump: 0.36, bumpAt: 0.85, turn: [0.08 * Math.sin(seed + i * 2), seed + i * 1.7, 0.08 * Math.cos(seed * 2 + i)] }));
  return s.carve(cell, (at, n, c) => { const k = noise3(at[0] * 1.7 + seed, at[1] * 6, at[2] * 1.7), w = n[1] + (k - 0.5) * 0.35; const g = mixc(mixc(b, a, Math.min(1, k * 1.25)), hex('#a98f86'), 0.35 * noise3(at[0], at[1] * 0.8, at[2] + 9)), u = Math.min(1, Math.max(0, (w - 0.52) / 0.16)); return [...mixc(g, [0.95, 0.985, 1], u * u * (3 - 2 * u)), 0]; });
}
make('ledge', () => rock(1.0, [[[0, -0.9, 0], [4.6, 2.3, 2.6]], [[-3.4, -1.7, 1.0], [2.4, 2.0, 2.3]], [[3.6, -1.9, 0.4], [2.2, 1.9, 2.4]], [[0.6, -2.0, 2.3], [3.0, 1.9, 1.5]]], 0.17));
make('stone', () => rock(4.2, [[[0, 0.1, 0], [1.1, 0.9, 0.95]], [[0.9, -0.2, 0.5], [0.8, 0.7, 0.8]]], 0.13));

if (!only) console.log(names.join('\n'));
