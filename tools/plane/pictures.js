// The painted pictures of the aeroplane: panels, rivets, cloth over ribs, letters. Runs in a browser, see bake.mjs.
const TAU = Math.PI * 2, PI = Math.PI;
const clamp = (v, a = 0, b = 1) => Math.min(Math.max(v, a), b);
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const NOSE = -3.05, END = 5.45, FINE = 0.5;
const RED = {body: '#c8242d', trim: '#f4ecd8', line: '#d9a441', dark: '#1d2438'};
function picture(wide, high, draw) {
  const [c, b] = [0, 1].map(() => { const e = document.createElement('canvas'); e.width = wide * FINE; e.height = high * FINE; const x = e.getContext('2d', {willReadFrequently: true}); x.scale(FINE, FINE); return x; });
  b.fillStyle = '#808080'; b.fillRect(0, 0, wide, high);
  const both = {c, b,
    // A gap between two parts: dark, and deeper than the skin.
    gap(points, width = 3, deep = 0.55) { for (const [x, style] of [[c, `rgba(20,14,16,${deep})`], [b, '#101010']]) { x.strokeStyle = style; x.lineWidth = width; x.lineJoin = 'round'; x.beginPath(); points.forEach((p, i) => i ? x.lineTo(...p) : x.moveTo(...p)); x.stroke(); } },
    rivets(x1, y1, x2, y2, every = 20) { const n = Math.max(1, Math.round(Math.hypot(x2 - x1, y2 - y1) / every)); for (let i = 0; i <= n; i++) { const x = mix(x1, x2, i / n), y = mix(y1, y2, i / n); b.fillStyle = '#a4a4a4'; b.beginPath(); b.arc(x, y, 2.6, 0, TAU); b.fill(); c.fillStyle = 'rgba(0,0,0,0.16)'; c.beginPath(); c.arc(x, y + 0.8, 2.0, 0, TAU); c.fill(); } },
    // Cloth stretched over a rib: a soft ridge with tape on it.
    rib(x1, y1, x2, y2, width) {
      // A smooth round ridge, so that no steps show in low light.
      const flat = Math.abs(x2 - x1) > Math.abs(y2 - y1), r = width * 0.75, g = flat ? b.createLinearGradient(0, y1 - r, 0, y1 + r) : b.createLinearGradient(x1 - r, 0, x1 + r, 0);
      for (let i = 0; i <= 16; i++) g.addColorStop(i / 16, `rgba(255,255,255,${(0.42 * (0.5 - 0.5 * Math.cos(i / 16 * TAU))).toFixed(3)})`);
      b.fillStyle = g; const box = flat ? [Math.min(x1, x2), y1 - r, Math.abs(x2 - x1), 2 * r] : [x1 - r, Math.min(y1, y2), 2 * r, Math.abs(y2 - y1)]; b.fillRect(...box);
      c.strokeStyle = 'rgba(255,255,255,0.05)'; c.lineWidth = width * 0.4; c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke();
    },
    // Soft dark places: dirt, oil and shade in corners.
    shade(x, y, rx, ry, dark, tone = '12,10,14') { c.save(); c.translate(x, y); c.scale(rx, ry); const g = c.createRadialGradient(0, 0, 0, 0, 0, 1); g.addColorStop(0, `rgba(${tone},${dark})`); g.addColorStop(1, `rgba(${tone},0)`); c.fillStyle = g; c.fillRect(-1, -1, 2, 2); c.restore(); }
  };
  draw(both, wide, high);
  // One picture: the colour, with the relief where a picture usually has its transparency.
  const w = c.canvas.width, h = c.canvas.height, a = c.getImageData(0, 0, w, h).data, r = b.getImageData(0, 0, w, h).data;
  for (let i = 0; i < a.length; i += 4) a[i + 3] = r[i];
  let text = ''; for (let i = 0; i < a.length; i += 8192) text += String.fromCharCode(...a.subarray(i, i + 8192));
  return {w, h, data: btoa(text)};
}

function hullPicture(p) {
  return picture(2048, 1024, (o, W, H) => {
    const {c, b} = o, X = z => (z - NOSE) / (END - NOSE) * W, right = H * 0.75, left = H * 0.25, top = H * 0.5;
    c.fillStyle = p.body; c.fillRect(0, 0, W, H);
    // The long stripe on each side, with a thin line under it.
    for (const [mid, up] of [[right, -1], [left, 1]]) {
      const shape = (a0, a1, b0, b1) => { c.beginPath(); c.moveTo(0, mid + up * a0); c.bezierCurveTo(X(0), mid + up * a0, X(2), mid + up * a1, W, mid + up * a1); c.lineTo(W, mid + up * b1); c.bezierCurveTo(X(2), mid + up * b1, X(0), mid + up * b0, 0, mid + up * b0); c.fill(); };
      c.fillStyle = p.trim; shape(6, 26, 72, 38); c.fillStyle = p.line; shape(-10, 12, -2, 19);
    }
    // No glare in front of the pilot.
    c.fillStyle = p.dark; c.beginPath(); c.moveTo(0, top - 88); c.lineTo(X(-0.25), top - 74); c.lineTo(X(-0.25), top + 74); c.lineTo(0, top + 88); c.fill();
    // Cloth over long rods behind the cockpit.
    for (let i = 0; i < 18; i++) { const y = (i + 0.5) / 18 * H; o.rib(X(1.75), y, X(5.1), y, 22); }
    for (const z of [2.55, 3.35, 4.1, 4.75]) o.rib(X(z), 0, X(z), H, 12);
    // Metal panels with rivets in front.
    for (const z of [-2.35, -1.25, -0.25, 1.65]) { o.gap([[X(z), 0], [X(z), H]], 3); o.rivets(X(z) - 9, 0, X(z) - 9, H); o.rivets(X(z) + 9, 0, X(z) + 9, H); }
    for (const y of [H * 0.13, H * 0.37, H * 0.63, H * 0.87]) { o.gap([[0, y], [X(1.65), y]], 2.5, 0.45); o.rivets(0, y - 8, X(1.65), y - 8); }
    // Doors to the engine with latches, a step, a filler cap.
    for (const y of [right, left]) {
      const s = y === right ? 1 : -1; o.gap([[X(-2.2), y + s * 14], [X(-1.4), y + s * 14], [X(-1.4), y + s * 96], [X(-2.2), y + s * 96], [X(-2.2), y + s * 14]], 3);
      for (const z of [-2.0, -1.6]) { c.fillStyle = '#b9c0c9'; c.fillRect(X(z), y + s * 14 - 4, 14, 8); }
      for (let i = 0; i < 6; i++) o.gap([[X(-1.05) + i * 15, y + s * 30], [X(-1.05) + i * 15, y + s * 84]], 5, 0.7);
      // Soot behind the exhaust.
      o.shade(X(-1.2), y + s * 152, 330, 34, 0.55); o.shade(X(0.2), y + s * 150, 420, 22, 0.25);
      // Shade where the wing meets the body.
      o.shade(X(-0.7), y + s * 104, 260, 26, 0.45);
    }
    c.fillStyle = '#c3c9d1'; c.beginPath(); c.arc(X(-0.75), top - 40, 13, 0, TAU); c.fill(); o.gap(Array.from({length: 17}, (_, i) => [X(-0.75) + 15 * Math.cos(i / 16 * TAU), top - 40 + 15 * Math.sin(i / 16 * TAU)]), 2);
    // The name of the plane. On the right side the picture is seen from the back, on the left it hangs upside down.
    c.font = '700 74px Fredoka'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = p.trim;
    c.save(); c.translate(X(2.75), right - 92); c.scale(-0.92, 1); c.fillText('PIP-1', 0, 0); c.restore();
    c.save(); c.translate(X(2.75), left + 92); c.scale(0.92, -1); c.fillText('PIP-1', 0, 0); c.restore();
    o.shade(W, H / 2, 260, 520, 0.22); o.shade(W * 0.3, 0, 900, 110, 0.35); o.shade(W * 0.3, H, 900, 110, 0.35);
  });
}

function wingPicture(p, half, chord, letters) {
  return picture(2048, 1024, (o, W, H) => {
    const {c} = o, X = s => (s + 1) / 2 * W;
    c.fillStyle = p.body; c.fillRect(0, 0, W, H);
    for (const top of [true, false]) {
      // On the top the front edge is in the middle of the picture and the back edge at the bottom.
      const Y = w => top ? H / 2 + w * H / 2 : H / 2 - w * H / 2;
      c.fillStyle = p.trim; for (const s of [-1, 1]) { c.fillRect(Math.min(X(s * 0.87), X(s)), Math.min(Y(0), Y(1)), W * 0.065, H / 2); }
      c.fillStyle = p.line; for (const s of [-1, 1]) c.fillRect(X(s * 0.852) - 7, Math.min(Y(0), Y(1)), 14, H / 2);
      const n = Math.round(half / 0.36);
      for (let i = -n; i <= n; i++) o.rib(X(i / n), Y(0.11), X(i / n), Y(1), 26);
      // Front edge of metal, the spars, and the hinged parts at the back.
      o.gap([[0, Y(0.11)], [W, Y(0.11)]], 3, 0.5); o.rivets(0, Y(0.085), W, Y(0.085)); o.rib(0, Y(0.62), W, Y(0.62), 16);
      for (const s of [-1, 1]) {
        o.gap([[X(s * 0.50), Y(1)], [X(s * 0.50), Y(0.76)], [X(s * 0.90), Y(0.76)], [X(s * 0.90), Y(1)]], 7, 0.75);
        o.gap([[X(s * 0.15), Y(1)], [X(s * 0.15), Y(0.78)], [X(s * 0.485), Y(0.78)], [X(s * 0.485), Y(1)]], 5, 0.65);
        for (const a of [0.55, 0.70, 0.85]) { c.fillStyle = 'rgba(20,16,20,0.7)'; c.fillRect(X(s * a) - 4, Y(0.76) - 14, 8, 28); }
        // The walkway beside the body, and shade where the body stands on the wing.
        if (top && letters) { c.fillStyle = 'rgba(28,30,38,0.92)'; c.fillRect(Math.min(X(s * 0.145), X(s * 0.225)), Y(0.16), W * 0.04, H * 0.29); }
        o.shade(X(s * 0.13), Y(0.5), 70, 300, top ? 0.5 : 0.3);
      }
      if (top && letters) { c.fillStyle = p.trim; c.font = '700 250px Fredoka'; c.textAlign = 'center'; c.textBaseline = 'middle'; for (const [s, word] of [[-0.55, 'PIP'], [0.55, '1']]) { c.save(); c.translate(X(s), Y(0.46)); c.scale(W / (2 * half) / (H / 2 / chord), 1); c.fillText(word, 0, 0); c.restore(); } }
      if (!top) o.shade(W / 2, Y(0.4), 800, 200, 0.25);
    }
  });
}
function tailPicture(p, upright) {
  return picture(1024, 1024, (o, W, H) => {
    const {c} = o; c.fillStyle = p.body; c.fillRect(0, 0, W, H);
    for (const top of [true, false]) {
      const Y = w => top ? H / 2 + w * H / 2 : H / 2 - w * H / 2, y0 = Math.min(Y(0), Y(1));
      if (upright) { c.fillStyle = p.trim; c.fillRect(W * 0.84, y0, W * 0.16, H / 2); c.fillStyle = p.line; c.fillRect(W * 0.815, y0, W * 0.014, H / 2); }
      else for (const s of [0, 1]) { c.fillStyle = p.trim; c.fillRect(s ? W * 0.91 : 0, y0, W * 0.09, H / 2); }
      for (let i = 1; i < 12; i++) o.rib(i / 12 * W, Y(0.05), i / 12 * W, Y(1), 16);
      o.gap([[0, Y(0.52)], [W, Y(0.52)]], 8, 0.8);
      if (!upright) o.shade(W / 2, Y(0.4), 130, 260, 0.45);
      else {
        // A white badge with a mountain, on both sides of the fin.
        c.save(); c.translate(W * 0.665, Y(0.44)); c.scale(1, top ? 1 : -1); c.rotate(PI / 2); c.scale(1.45, 1);
        c.fillStyle = '#f4ecd8'; c.beginPath(); c.arc(0, 0, 66, 0, TAU); c.fill(); c.fillStyle = p.dark; c.beginPath(); c.moveTo(-50, 30); c.lineTo(-12, -40); c.lineTo(8, -8); c.lineTo(22, -26); c.lineTo(52, 30); c.fill();
        c.fillStyle = '#f4ecd8'; c.beginPath(); c.moveTo(-12, -40); c.lineTo(-25, -15); c.lineTo(-12, -20); c.lineTo(-2, -12); c.lineTo(1, -20); c.fill(); c.restore();
      }
    }
  });
}
function cowlPicture(p) {
  return picture(1024, 512, (o, W, H) => {
    const {c} = o; c.fillStyle = p.body; c.fillRect(0, 0, W, H);
    // x runs round the nose, y from the front lip (bottom) to the back.
    c.fillStyle = '#17181d'; c.fillRect(0, H * 0.80, W, H * 0.20); c.fillStyle = '#d5dae1'; c.fillRect(0, H * 0.55, W, H * 0.25);
    c.fillStyle = p.line; c.fillRect(0, H * 0.525, W, H * 0.025);
    o.gap([[0, H * 0.55], [W, H * 0.55]], 3); o.gap([[0, H * 0.24], [W, H * 0.24]], 4, 0.7); o.rivets(0, H * 0.50, W, H * 0.50, 12); o.rivets(0, H * 0.27, W, H * 0.27, 12);
    // Flaps that let the hot air out.
    for (let i = 0; i < 22; i++) o.gap([[(i + 0.5) / 22 * W, 0], [(i + 0.5) / 22 * W, H * 0.24]], 4, 0.7);
    for (const u of [0.125, 0.375, 0.625, 0.875]) { o.gap([[u * W, H * 0.24], [u * W, H * 0.55]], 3); o.rivets(u * W - 8, H * 0.26, u * W - 8, H * 0.50, 12); }
    o.shade(W / 2, 0, W * 0.7, H * 0.16, 0.4);
  });
}

window.pictures = async () => {
  await document.fonts.load('700 74px Fredoka'); await document.fonts.load('700 250px Fredoka');
  return {hull: hullPicture(RED), wing: wingPicture(RED, 6.2, 2.0, true), tail: tailPicture(RED, false), fin: tailPicture(RED, true), cowl: cowlPicture(RED)};
};
