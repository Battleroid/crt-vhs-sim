// DV, as consumer camcorders recorded it: the tables of the compression (SMPTE 314M), and the recorder on the graphics card (wgsl/dv.wgsl).

// The variable-length codes: each stands for a run of zeros and the size of the number after them. In order, every code is the one before plus one.
const RUN = [0, 0, -1, 1, 0, 0, 2, 1, 0, 0, 3, 4, 0, 0, 5, 6, 2, 1, 1, 0, 0, 0, 7, 8, 9, 10, 3, 4, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 11, 12, 13, 14, 5, 6, 3, 4, 2, 2, 1, 0, 0, 0, 0, 0, 5, 3, 3, 2, 1, 1, 1, 0, 1, 6, 4, 3, 1, 1, 1, 2, 3, 4, 5, 7, 8, 9, 10, 7, 8, 4, 3, 2, 2, 2, 2, 2, 1, 1, 1];
const AMP = [1, 2, 0, 1, 3, 4, 1, 2, 5, 6, 1, 1, 7, 8, 1, 1, 2, 3, 4, 9, 10, 11, 1, 1, 1, 1, 2, 2, 3, 5, 6, 7, 12, 13, 14, 15, 16, 17, 1, 1, 1, 1, 2, 2, 3, 3, 4, 5, 8, 18, 19, 20, 21, 22, 3, 4, 5, 6, 9, 10, 11, 0, 0, 3, 4, 6, 12, 13, 14, 0, 0, 0, 0, 2, 2, 2, 2, 3, 3, 5, 7, 7, 8, 9, 10, 11, 15, 16, 17];
const LONG = [[2, 1], [3, 1], [4, 4], [5, 4], [6, 4], [7, 8], [8, 16], [9, 16], [10, 7], [11, 8], [12, 20]].flatMap(([bits, n]) => Array(n).fill(bits));
export const EOB = 6;
/** Every code: { run, amp, code, bits }, the sign not counted. A run of -1 is the end of a block. */
export const CODES = (() => {
  const o = []; let c = 0, last = 2; LONG.forEach((bits, i) => { if (i) c = (c + 1) << (bits - last); last = bits; o.push({ run: RUN[i], amp: AMP[i], code: c, bits }); });
  for (let r = 6; r < 62; r++) o.push({ run: r, amp: 0, code: 0x1f80 | r, bits: 13 });
  for (let a = 23; a < 256; a++) o.push({ run: 0, amp: a, code: 0x7f00 | a, bits: 15 });
  return o;
})();
/** For writing: code and length for each run (0 to 62) and size (0 to 255), with room for the sign in the last bit. What has no code of its own is a run, then a number. */
export function writing() {
  const o = new Uint32Array(63 * 256 * 2), has = new Map(CODES.map((c) => [c.run * 256 + c.amp, c]));
  for (let r = 0; r < 63; r++) for (let a = 1; a < 256; a++) { const c = has.get(r * 256 + a), i = (r * 256 + a) * 2; if (c) { o[i] = c.code << 1; o[i + 1] = c.bits + 1; } else { const p = has.get((r - 1) * 256), q = has.get(a); o[i] = ((p.code << (q.bits + 1)) | (q.code << 1)) >>> 0; o[i + 1] = p.bits + q.bits + 1; } }
  return o;
}
/** For reading: what the next 16 bits begin with. Bits 0 to 4: how many belong to it; 5 to 12: size; 13 to 18: run; 19: minus; 20: the end of the block. */
export function reading() {
  const o = new Uint32Array(65536); const put = (code, bits, v) => { const s = 16 - bits; o.fill(v | bits, code << s, (code + 1) << s); };
  for (const c of CODES) { if (c.run < 0) put(c.code, c.bits, 1 << 20); else if (!c.amp) put(c.code, c.bits, c.run << 13); else for (const s of [0, 1]) put(c.code << 1 | s, c.bits + 1, (s << 19) | (c.run << 13) | (c.amp << 5)); }
  return o;
}

const CS = (m) => Math.cos(m * Math.PI / 16), W1 = [1, CS(4) / (4 * CS(7) * CS(2)), CS(4) / (2 * CS(6)), 1 / (2 * CS(5)), 7 / 8, CS(4) / CS(3), CS(4) / CS(2), CS(4) / CS(1)];
/** How much of each part of a block is kept, across then down. `two`: for a block taken as two fields, whose sums are the upper four rows and differences the lower. */
export const weights = (two) => Float32Array.from({ length: 64 }, (_, i) => (i ? W1[i & 7] * W1[two ? ((i >> 3) & 3) * 2 : i >> 3] / 2 : .25));
/** The order in which a block's numbers are written: place in the block for each of the 64. */
export const ZIGZAG = [[0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5, 12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13, 6, 7, 14, 21, 28, 35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63],
  [0, 8, 1, 9, 16, 24, 2, 10, 17, 25, 32, 40, 48, 56, 33, 41, 18, 26, 3, 11, 4, 12, 19, 27, 34, 42, 49, 57, 50, 58, 35, 43, 20, 28, 5, 13, 6, 14, 21, 29, 36, 44, 51, 59, 52, 60, 37, 45, 22, 30, 7, 15, 23, 31, 38, 46, 53, 61, 54, 62, 39, 47, 55, 63].map((q) => (((q >> 3) & 1) * 4 + (q >> 4)) * 8 + (q & 7))];
/** The steps numbers are rounded to, as shifts: for each step number from 0 to 21 and each of four areas of the block. */
export const SHIFT = [[3, 3, 4, 4], [3, 3, 4, 4], [2, 3, 3, 4], [2, 3, 3, 4], [2, 2, 3, 3], [2, 2, 3, 3], [1, 2, 2, 3], [1, 2, 2, 3], [1, 1, 2, 2], [1, 1, 2, 2], [0, 1, 1, 2], [0, 1, 1, 2], [0, 0, 1, 1], [0, 0, 1, 1], [0, 0, 0, 1], ...Array(7).fill([0, 0, 0, 0])];
export const CLASS = [6, 3, 0, 1];
export const area = (i) => (i < 6 ? 0 : i < 21 ? 1 : i < 43 ? 2 : 3);

/** Where each macroblock of a frame lies: across, down, and whether it is one of the square ones at the right edge of an NTSC picture. Five in a row share their room on the tape, and come from five places far apart. */
export function places(pal) {
  const n = pal ? 12 : 10, o = new Uint32Array(n * 135 * 2), row = [2, 6, 8, 0, 4], col = [2, 1, 3, 0, 4]; let at = 0;
  for (let i = 0; i < n; i++) for (let k = 0; k < 27; k++) for (let m = 0; m < 5; m++) {
    const s = (i + row[m]) % n, j = col[m]; let x, y, square = 0;
    if (pal) { const c = Math.floor(k / 3), r = k % 3; x = (j * 9 + c) * 16; y = (s * 3 + (c & 1 ? 2 - r : r)) * 16; }
    else { const q = k + (j & 1 ? 3 : 0), c = Math.floor(q / 6), r = c & 1 ? 5 - q % 6 : q % 6, C = [0, 4, 9, 13, 18][j] + c; x = C * 32; if (C < 22) y = (s * 6 + r) * 8; else { square = 1; y = (s * 6 + r * 2) * 8; } }
    o[at++] = x | (y << 16); o[at++] = square;
  }
  return o;
}

// ---------- The recorder on the graphics card ----------
import { text } from './gpu.js';
const SLOT = 34240, KNOTS = 101376; // words of tape for a frame, and where in the tables the tape's lift is put
export class Dv {
  /** `frames`: how long the tape is. */
  static async open(g, frames) {
    const m = new Dv(), d = g.device, most = Math.floor(Math.min(d.limits.maxStorageBufferBindingSize, d.limits.maxBufferSize) / (SLOT * 4)); Object.assign(m, { g, frames: Math.min(frames, most), pass: 0, at: 0, count: 0, fields: 0, knots: new Float32Array(512), recorded: false, showing: 0 });
    const tab = new Uint32Array(KNOTS + 512), f = new Float32Array(tab.buffer); m.tab = tab; tab.set(writing(), 0); tab.set(reading(), 32256); f.set([...weights(false), ...weights(true)], 101032); tab.set(ZIGZAG.flat(), 101160); tab.set(SHIFT.flat(), 101288);
    const buf = (size, usage) => d.createBuffer({ size, usage: usage | 8 }); m.b = { u: buf(192, 0x40), tab: buf(tab.byteLength, 0x80), F: buf(3924480 * 4, 0x84), S: buf(675720 * 4, 0x84), tape: buf(m.frames * SLOT * 4, 0x84) }; m.u = new Float32Array(48);
    const code = await text('wgsl/dv.wgsl'), mod = async (label, c) => { const s = d.createShaderModule({ label, code: c }), bad = (await s.getCompilationInfo()).messages.filter((e) => e.type === 'error'); if (bad.length) throw new Error(bad.slice(0, 5).map((e) => `${label}:${e.lineNum}:${e.linePos} ${e.message}\n ${c.split('\n')[e.lineNum - 1].slice(Math.max(0, e.linePos - 60), e.linePos + 60)}`).join('\n')); return s; };
    const s = await mod('dv', code), rw = { buffer: { type: 'storage' } }, ro = { buffer: { type: 'read-only-storage' } }, out = { storageTexture: { format: 'rgba16float', access: 'write-only' } }; m.layout = d.createBindGroupLayout({ entries: [{ buffer: { type: 'uniform' } }, ro, rw, rw, rw, { texture: {} }, { sampler: {} }, { texture: {} }, out, out].map((e, binding) => ({ binding, visibility: 4, ...e })) });
    const layout = d.createPipelineLayout({ bindGroupLayouts: [m.layout] }); m.pipes = Object.fromEntries(await Promise.all([...code.matchAll(/@compute @workgroup_size\([\d, ]+\) fn (\w+)/g)].map(async ([, e]) => [e, await d.createComputePipelineAsync({ label: e, layout, compute: { module: s, entryPoint: e } })])));
    const q = await mod('screen', SCREEN); m.sl = d.createBindGroupLayout({ entries: [ro, { buffer: { type: 'uniform' } }].map((e, binding) => ({ binding, visibility: 2, ...e })) }); m.screen = await d.createRenderPipelineAsync({ layout: d.createPipelineLayout({ bindGroupLayouts: [m.sl] }), vertex: { module: q, entryPoint: 'vs' }, fragment: { module: q, entryPoint: 'fs', targets: [{ format: g.format }] } }); m.sg = d.createBindGroup({ layout: m.sl, entries: [m.b.F, m.b.u].map((buffer, binding) => ({ binding, resource: { buffer } })) });
    m.card = new OffscreenCanvas(720, 480); m.osd = d.createTexture({ size: [720, 480], format: 'rgba8unorm', usage: 0x16 }); return m;
  }
  /** `rows`: 480 or 576. `cam`: the camera's picture. */
  shape(rows, cam) {
    const d = this.g.device; if (this.rows !== rows) { this.rows = rows; this.tv?.destroy(); this.both?.destroy(); [this.tv, this.both] = [0, 1].map(() => d.createTexture({ size: [720, rows], format: 'rgba16float', usage: 0x1d })); this.tab.set(places(rows === 576), 97792); d.queue.writeBuffer(this.b.tab, 0, this.tab); this.count = this.at = 0; }
    const { u, tab, F, S, tape } = this.b; this.group = d.createBindGroup({ layout: this.layout, entries: [...[u, tab, F, S, tape].map((buffer) => ({ buffer })), cam.createView(), this.g.linear, this.osd.createView(), this.tv.createView(), this.both.createView()].map((resource, binding) => ({ binding, resource })) });
  }
  get tracks() { return this.rows === 576 ? 12 : 10; }
  /** One field. `o`: `camera`: a new field is coming off the chip; `lift`: how far the tape stood off its drum (256 values, um); `record`; `play`: a frame on the tape to show, or -1; and the settings. */
  field(o) {
    const { u, pipes } = this, d = this.g.device, v = o.set, fl = o.fl ?? (this.fields & 1), T = this.tracks, last = fl === 0; /* the lower field comes first */ this.fields++; const go = []; const add = (e, ...n) => go.push([e, n]);
    if (o.camera) { add('grab', 90, Math.ceil(this.rows / 16)); this.knots.set(o.lift, last ? 256 : 0); }
    let play = o.play ?? -1; if (o.camera && last && o.record) { this.at = this.count++ % this.frames; add('dct', Math.ceil(T * 810 / 64)); add('pack', T * 27); add('lay', 3, T); if (o.watch) play = this.at; } if (play >= 0) { add('readout', 3, T); add('mend', T); add('unpack', T * 27); add('idct', Math.ceil(T * 810 / 64)); this.pass++; }
    add('present', 90, Math.ceil(this.rows / 8)); if (o.screen) add('dots', Math.ceil(v.lcd_w / 8), Math.ceil(v.lcd_h / 8));
    const db = 10 ** (v.dv_snr / 20), lag = v.lcd_lag > 0 ? 1 - Math.exp(-1000 / (this.rows === 576 ? 50 : 59.94) / v.lcd_lag) : 1;
    u.set([this.rows, fl, this.at, Math.max(play, 0), this.rows === 576 ? 1 : 0, v.dv_lp, this.pass % 1e6, o.source, 1 / (o.zoom ?? 1), o.shift?.[0] ?? 0, o.shift?.[1] ?? 0, o.label ? 1 : 0, v.fx_pic, v.fx_dig, v.fx_amt / 100, o.take ? 1 : 0, o.fade ? v.fx_fade + 1 : 0, o.fade ?? 0, this.fields % 65536, Math.random(), db, v.dv_track, v.dv_clog_a, v.dv_clog_b, v.dv_dust, v.dv_dust_h, v.dv_dust_r, v.dv_fix, v.dv_hide, 0, 0, 0, v.lcd_w, v.lcd_h, lag, v.lcd_light / 100, v.lcd_leak / 100, 0, o.dead ? 0 : 1, o.source === 2 ? 1 : 0]); d.queue.writeBuffer(this.b.u, 0, u); if (last) d.queue.writeBuffer(this.b.tab, KNOTS * 4, this.knots);
    const c = d.createCommandEncoder(), q = c.beginComputePass(); q.setBindGroup(0, this.group); for (const [e, n] of go) { q.setPipeline(pipes[e]); q.dispatchWorkgroups(...n); } q.end(); d.queue.submit([c.finish()]);
  }
  /** Writes on the glass: `draw` is given a 2D canvas of 720 by 480. */
  write(draw) { const x = this.card.getContext('2d'); x.clearRect(0, 0, 720, 480); draw(x); this.g.device.queue.copyExternalImageToTexture({ source: this.card }, { texture: this.osd }, [720, 480]); }
  /** The screen on the camera's side, dot by dot. */
  draw(view) { const c = this.g.device.createCommandEncoder(), r = c.beginRenderPass({ colorAttachments: [{ view, loadOp: 'clear', storeOp: 'store' }] }); r.setPipeline(this.screen); r.setBindGroup(0, this.sg); r.draw(3); r.end(); this.g.device.queue.submit([c.finish()]); }
  /** A frame of the tape as it lies there: five by 77 bytes for each of its rows of blocks. */
  async bytes(frame) { const n = this.tracks * 135 * 20, w = await grabBuffer(this.g.device, this.b.tape, frame * SLOT * 4, n * 4), o = new Uint8Array(this.tracks * 135 * 77); for (let b = 0; b < this.tracks * 135; b++) for (let i = 0; i < 77; i++) o[b * 77 + i] = w[b * 20 + (i >> 2)] >>> (24 - 8 * (i & 3)); return o; }
  /** How many of the 149 sync blocks of each track were read badly last time. */
  async faults() { return [...(await grabBuffer(this.g.device, this.b.S, 665988 * 4, 48))].slice(0, this.tracks); }
}
async function grabBuffer(d, from, at, size) { const b = d.createBuffer({ size, usage: 9 }), c = d.createCommandEncoder(); c.copyBufferToBuffer(from, at, b, 0, size); d.queue.submit([c.finish()]); await b.mapAsync(1); const o = new Uint32Array(b.getMappedRange().slice(0)); b.destroy(); return o; }
/** Each dot is a colored window over a white lamp. The eye, an arm's length away, sees them run together a little. */
const SCREEN = `
@group(0) @binding(0) var<storage, read> F: array<f32>; @group(0) @binding(1) var<uniform> u: array<vec4f, 12>;
struct V { @builtin(position) p: vec4f, @location(0) uv: vec2f } @vertex fn vs(@builtin(vertex_index) i: u32) -> V { let q = vec2f(f32((i << 1u) & 2u), f32(i & 2u)); return V(vec4f(q * 2.0 - 1.0, 0.0, 1.0), vec2f(q.x, 1.0 - q.y)); }
@fragment fn fs(v: V) -> @location(0) vec4f {
  let w = i32(u[8].x); let h = i32(u[8].y); let p = vec2f(v.uv.x * u[8].x, v.uv.y * u[8].y); let r0 = i32(floor(p.y)); var c = vec3f(0); var n = vec3f(0);
  for (var r = r0 - 1; r <= r0 + 1; r++) { let half = 1.5 * f32(r & 1); let c0 = i32(floor(p.x - half)); for (var k = c0 - 2; k <= c0 + 2; k++) { let d = (p - vec2f(f32(k) + 0.5 + half, f32(r) + 0.5)) * vec2f(0.95, 1.5); let g = exp(-dot(d, d)); let q = ((k % 3) + 3) % 3; n[q] += g; if (r >= 0 && r < h && k >= 0 && k < w) { c[q] += g * pow(F[3732480 + r * w + k], 2.2); } } }
  // The dots cover nine tenths of the glass. Between them it is dark.
  let gap = 0.80 + 0.2 * smoothstep(0.0, 0.16, min(fract(p.y), 1.0 - fract(p.y))); let l = (c / (0.35 + 0.65 * n) * gap * vec3f(0.97, 1.0, 1.04) + u[9].x) * u[8].w; return vec4f(pow(clamp(l, vec3f(0), vec3f(1)), vec3f(1.0 / 2.2)), 1.0);
}`;
