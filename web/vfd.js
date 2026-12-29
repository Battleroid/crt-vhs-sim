// The deck's display on the graphics card: which powder is where on its glass, and how bright each piece is now. The tube itself is Blood's (sim/vfd.blood).
import { text } from './gpu.js';
const K = 10, W = 132 * K, H = 26 * K, LEVELS = 6, LEN = 1400, ALL = LEN + 8; // ten dots to a millimeter; Blood's list of segments, then what else it tells

/** Every segment: its digit, its place among that digit's, whether its powder is the red one, and how to paint it. Millimeters from the top left. */
function segments() {
  const S = [], add = (g, s, red, paint) => S.push({ g, s, red, paint }), poly = (...p) => (x) => { x.beginPath(); for (let i = 0; i < p.length; i += 2) x.lineTo(p[i], p[i + 1]); x.closePath(); x.fill(); }, word = (t, px, y, size, w) => (x) => { x.font = `700 ${size}px Bahnschrift, "Arial Narrow", Arial, sans-serif`; x.textBaseline = 'middle'; x.fillText(t, px, y, w); };
  add(0, 0, 0, (x) => { x.lineWidth = .5; x.strokeRect(5, 5.6, 11, 6.6); for (const c of [8.2, 12.8]) { x.beginPath(); x.arc(c, 8.6, 1.35, 0, 7); x.stroke(); } x.fillRect(7.6, 11, 5.8, .5); });
  add(0, 1, 1, word('REC', 4.8, 19, 4.6)); add(0, 2, 0, poly(19, 5.8, 24, 8.9, 19, 12)); add(0, 3, 0, (x) => { poly(17.6, 16.6, 20.8, 19, 17.6, 21.4)(x); poly(21.2, 16.6, 24.4, 19, 21.2, 21.4)(x); }); add(0, 4, 0, (x) => { poly(17, 16.6, 13.9, 19, 17, 21.4)(x); });
  S.pop(); add(0, 4, 0, (x) => { poly(28.4, 16.6, 25.2, 19, 28.4, 21.4)(x); poly(32, 16.6, 28.8, 19, 32, 21.4)(x); }); add(0, 5, 0, (x) => { x.fillRect(26.4, 5.8, 1.7, 6.2); x.fillRect(29.3, 5.8, 1.7, 6.2); });
  const X = [0, 36.5, 46, 58, 67.5, 79.5, 89]; // a figure is 7.4 wide, 16 high, and leans
  for (let g = 1; g <= 6; g++) {
    const w = 7.4, h = 16, t = 1.35, y0 = 5, q = .16, lean = (x, y) => [X[g] + x + (h - y) * .1, y0 + y], P = (...p) => { const o = []; for (let i = 0; i < p.length; i += 2) o.push(...lean(p[i], p[i + 1])); return poly(...o); }, m = h / 2, k = t / 2;
    const flat = (y) => P(k + q, y, t + q, y - k, w - t - q, y - k, w - k - q, y, w - t - q, y + k, t + q, y + k), up = (x, a, b) => P(x, a + q, x + k, a + k + q, x + k, b - k - q, x, b - q, x - k, b - k - q, x - k, a + k + q);
    add(g, 0, 0, flat(k)); add(g, 1, 0, up(w - k, k, m)); add(g, 2, 0, up(w - k, m, h - k)); add(g, 3, 0, flat(h - k)); add(g, 4, 0, up(k, m, h - k)); add(g, 5, 0, up(k, k, m)); add(g, 6, 0, flat(m));
    if (g === 2 || g === 4) add(g, 7, 0, (x) => { for (const y of [5, 11]) { const [a, b] = lean(w + 1.9, y); x.fillRect(a - .75, b - .75, 1.5, 1.5); } });
  }
  add(1, 7, 0, word('AM', 35, 3, 2.6)); add(1, 8, 0, word('PM', 41, 3, 2.6));
  add(7, 0, 0, word('SP', 101, 6, 3.6)); add(7, 1, 0, word('LP', 101, 10.6, 3.6)); add(7, 2, 0, word('EP', 101, 15.2, 3.6)); add(7, 3, 0, word('HI-FI', 99.3, 20.4, 3.2, 7.6));
  add(8, 0, 0, word('L', 107.6, 9, 3)); add(8, 1, 0, word('R', 107.6, 17, 3)); for (let i = 0; i < 12; i++) for (const r of [0, 1]) { const g = i < 6 ? 8 : 9, k = i % 6; add(g, 2 + k + r * 6, i > 9 ? 1 : 0, (x) => x.fillRect(110.6 + i * 1.65, 6.6 + r * 8, 1.2, 4.8)); }
  return S;
}
/** The other glass: two rows of twenty letters, each five dots by seven. The upper row is a letter's first 35 dots. */
function dots() {
  const S = []; for (let g = 0; g < 20; g++) for (let s = 0; s < 70; s++) { const k = s % 35, x0 = 4.6 + g * 6.2 + k % 5, y0 = (s < 35 ? 2.2 : 14.4) + (k / 5 | 0) * 1.36; S.push({ at: g * 70 + s, red: 0, box: [Math.floor(x0 * K) - 1, Math.floor(y0 * K) - 1, 11, 14], paint: (x) => x.fillRect(x0, y0, .8, 1.14) }); } return S;
}
/** Coverage, the segment's place in Blood's list (low and high byte), and whether it is red. */
function draw(S) {
  const px = new Uint8Array(W * H * 4), c = new OffscreenCanvas(W, H), x = c.getContext('2d', { willReadFrequently: true }); x.fillStyle = x.strokeStyle = '#fff';
  for (const s of S) { const at = s.at ?? s.g * 16 + s.s; x.setTransform(1, 0, 0, 1, 0, 0); x.clearRect(0, 0, W, H); x.setTransform(K, 0, 0, K, 0, 0); s.paint(x); const [X, Y, w, h] = s.box ?? [0, 0, W, H], a = x.getImageData(X, Y, w, h).data; for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const p = ((Y + j) * W + X + i) * 4, v = a[(j * w + i) * 4 + 3]; if (v > px[p]) { px[p] = v; px[p + 1] = at & 255; px[p + 2] = s.red * 255; px[p + 3] = at >> 8; } } }
  return px;
}
export class Vfd {
  static async open(g) {
    const v = new Vfd(), d = g.device; v.g = g; const maps = [segments(), dots()].map((S) => { const m = d.createTexture({ size: [W, H], format: 'rgba8unorm', usage: 6 }); d.queue.writeTexture({ texture: m }, draw(S), { bytesPerRow: W * 4 }, [W, H]); return m; }); v.tex = d.createTexture({ size: [W, H], format: 'rgba16float', mipLevelCount: LEVELS, usage: 0x14 }); v.lum = d.createBuffer({ size: ALL * 4, usage: 0x88 }); v.u = d.createBuffer({ size: 32, usage: 0x48 });
    const m = d.createShaderModule({ label: 'vfd', code: await text('wgsl/vfd.wgsl') }), F = 2, lay = (...e) => d.createBindGroupLayout({ entries: e.map((q, binding) => ({ binding, visibility: F, ...q })) }), a = lay({ texture: {} }, { buffer: { type: 'read-only-storage' } }), b = lay({ texture: {} }), pipe = (l, entryPoint) => d.createRenderPipelineAsync({ layout: d.createPipelineLayout({ bindGroupLayouts: [l] }), vertex: { module: m, entryPoint: 'vs' }, fragment: { module: m, entryPoint, targets: [{ format: 'rgba16float' }] } }); [v.pLight, v.pHalf] = await Promise.all([pipe(a, 'light'), pipe(b, 'halve')]);
    v.views = Array.from({ length: LEVELS }, (_, i) => v.tex.createView({ baseMipLevel: i, mipLevelCount: 1 })); v.gLight = maps.map((m) => d.createBindGroup({ layout: a, entries: [{ binding: 0, resource: m.createView() }, { binding: 1, resource: { buffer: v.lum } }] })); v.gHalf = v.views.slice(0, -1).map((q) => d.createBindGroup({ layout: b, entries: [{ binding: 0, resource: q }] })); v.q = g.sim.alloc(64); v.o = g.sim.alloc(ALL * 4); v.level = [0, 0]; return v;
  }
  /** On by `dt` seconds of the room's time, with everything on the bench slowed to `slow`. The eye takes in about 1/25 s. */
  step(dt, slow, tape) {
    if (dt <= 0) return; const { x } = this.g.sim, m = () => x.memory.buffer, t = new Date(), eye = slow < 1 ? Math.max(dt, .004) : .04; new Float64Array(m(), this.q, 8).set([dt, dt * slow, eye * slow, tape ? 1 : 0, this.level[0], this.level[1], t.getHours() * 3600 + t.getMinutes() * 60 + t.getSeconds()]); x.cv_vfd(this.g.h, this.q, 8, this.o, ALL); this.now = new Float32Array(m(), this.o, ALL).slice();
  }
  /** Paints the light, at every size it may be seen in. */
  paint(at, filter) {
    if (!this.now) return; const d = this.g.device, c = d.createCommandEncoder(); d.queue.writeBuffer(this.lum, 0, this.now); d.queue.writeBuffer(this.u, 0, Float32Array.of(...at, this.now[LEN], filter, 0, 0, 0)); for (let i = 0; i < LEVELS; i++) { const r = c.beginRenderPass({ colorAttachments: [{ view: this.views[i], loadOp: 'clear', storeOp: 'store' }] }); r.setPipeline(i ? this.pHalf : this.pLight); r.setBindGroup(0, i ? this.gHalf[i - 1] : this.gLight[this.now[LEN + 3] > 10 ? 1 : 0]); r.draw(3); r.end(); } d.queue.submit([c.finish()]);
  }
}
