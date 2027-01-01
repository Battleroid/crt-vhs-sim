// Records the simulator's page: every frame of one sixtieth of a second, its sound, and where the pointer is.
import * as H from './host.mjs'; import { spawn } from 'node:child_process'; import { writeFileSync, mkdirSync } from 'node:fs'; export { H };
export const OUT = process.env.OUT ?? '/home/claude/video/takes/', FAST = +(process.env.FAST ?? 0), STRIDE = +(process.env.STRIDE ?? 1); // FAST=n keeps one frame in n, to look at a shot quickly
export const ease = (t) => t * t * t * (t * (t * 6 - 15) + 10), clamp = (v) => Math.max(0, Math.min(1, v)), mix = (a, b, t) => Array.isArray(a) ? a.map((v, i) => v + (b[i] - v) * t) : a + (b - a) * t;
export class Take {
  static async make(name, snap = 'clean') { const t = new Take(); t.name = name; if (snap && H.has(snap)) globalThis.firstDub = async () => {}; t.t0 = H.clock(); t.a = await H.start(); if (snap && H.has(snap)) await H.load(snap); t.notes = []; t.track = []; t.pcm = []; t.x = 960; t.y = 540; t.held = 0; t.n = 0; console.log(name, 'open', ((H.clock() - t.t0) / 1000).toFixed(1)); mkdirSync(OUT, { recursive: true }); return t; }
  /** Frames that nobody sees. */
  async skip(n) { for (let i = 0; i < n; i++) { await H.frame(); H.hear(800); } }
  start(name) { if (name) this.name = name; Object.assign(this, { notes: [], track: [], pcm: [], n: 0 }); this.on = true; const { width: w, height: h } = H.view; this.w = w; this.h = h; this.ff = spawn('ffmpeg', ['-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgra', '-s', `${w}x${h}`, '-r', FAST ? '10' : '60', '-i', '-', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '11', '-g', '12', '-bf', '0', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv', `${OUT}${this.name}.mp4`], { stdio: ['pipe', 'inherit', 'inherit'] }); this.t1 = H.clock(); }
  async step() { await H.frame(); const s = H.hear(800); if (!this.on) return; this.pcm.push(s); this.track.push([this.x, this.y, this.held]); if (!FAST || this.n % FAST === 0) { const b = await H.grab(); if (!this.ff.stdin.write(b)) await new Promise((r) => this.ff.stdin.once('drain', r)); } this.n++; if (this.n % 30 === 0) console.log(this.name, this.n, ((H.clock() - this.t1) / this.n).toFixed(0), 'ms a frame'); }
  /** `n` frames, with `f(0 to 1, frame)` before each. */
  async run(n, f) { for (let i = 0; i < n; i = STRIDE > 1 && i < n - 1 ? Math.min(n - 1, i + STRIDE) : i + STRIDE) { f?.(n > 1 ? i / (n - 1) : 1, i); if (STRIDE > 1 && this.a.walk()?.up && i) { const w = this.a.walk(), m = w.mall; m.field = () => {}; for (let k = 1; k < STRIDE; k++) { f?.(Math.min(1, (i - STRIDE + k) / n), i - STRIDE + k); w.field(); } delete m.field; } if (STRIDE > 1 && !this.a.walk()?.up) for (let k = 1; k < STRIDE; k++) this.a.sc.frame(1 / 60, 1, this.a.g.look()); await this.step(); } }
  /** For pictures without the TV's glass in them: the deck, the tape and the sound go on, and the tube is not drawn. */
  lite(on = true) { const { g } = this.a; if (!on) { delete g.frame; return; } g.frame = () => { g.before?.(); const { x, sp, tp } = g.sim; x.cv_block(g.h, sp, 1, tp, 10528); g.up(); if (g.before) g.shake(); const S = g.S; g.plan(); g.ready = S[0] + S[1] - g.endLag; g.pos = (g.ready - 64) >>> 0; g.run++; }; }
  note(kind, text = '') { this.notes.push([this.n, kind, text]); }
  /** The bench's view, moved by hand. */
  look([aim, yaw, pitch, dist]) { const { sc } = this.a; Object.assign(sc, { aim: [...aim], yaw, pitch, dist }); }
  ev(type, o = {}) { const e = { pointerId: 1, button: 0, clientX: this.x, clientY: this.y, shiftKey: false, pointerType: 'mouse', preventDefault() {}, target: H.view, ...o }; H.view['on' + type]?.(e); }
  async to(x, y, n) { const x0 = this.x, y0 = this.y, far = Math.hypot(x - x0, y - y0), bow = this.held ? 0 : Math.min(40, far * .06); await this.run(n, (u) => { const k = ease(u), b = Math.sin(Math.PI * k) * bow; this.x = x0 + (x - x0) * k + (y0 - y) / (far || 1) * b; this.y = y0 + (y - y0) * k + (x - x0) / (far || 1) * b; this.ev('pointermove'); }); }
  down() { this.held = 1; this.note('down'); this.ev('pointerdown'); } up() { this.held = 0; this.note('up'); this.ev('pointerup'); }
  /** Where a place on the bench is in the picture. */
  at(p) { const v = this.a.sc.view(), c = [0, 1, 3].map((r) => v[r] * p[0] + v[4 + r] * p[1] + v[8 + r] * p[2] + v[12 + r]); return [(c[0] / c[2] + 1) / 2 * H.size.w, (1 - c[1] / c[2]) / 2 * H.size.h]; }
  async end() { await this.cut(); process.exit(); }
  /** Puts what was recorded into its files; another shot can follow. */
  async cut() {
    this.on = false; const faults = this.a.g.faults; if (faults.length) { console.error('FAULTS', faults.slice(0, 3)); process.exitCode = 1; } this.ff.stdin.end(); await new Promise((r) => this.ff.on('close', r)); const n = this.pcm.reduce((s, p) => s + p.length, 0), b = Buffer.alloc(44 + n * 4); b.write('RIFF', 0); b.writeUInt32LE(36 + n * 4, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(3, 20); b.writeUInt16LE(2, 22); b.writeUInt32LE(48000, 24); b.writeUInt32LE(384000, 28); b.writeUInt16LE(8, 32); b.writeUInt16LE(32, 34); b.write('data', 36); b.writeUInt32LE(n * 4, 40); let at = 44; for (const p of this.pcm) for (const v of p) { b.writeFloatLE(v, at); at += 4; } writeFileSync(`${OUT}${this.name}.wav`, b);
    writeFileSync(`${OUT}${this.name}.json`, JSON.stringify({ n: this.n, w: this.w, h: this.h, track: this.track.map((q) => q.map((v) => +v.toFixed(1))), notes: this.notes })); console.log(this.name, 'done', this.n, 'frames', ((H.clock() - this.t0) / 1000).toFixed(0), 's');
  }
}
