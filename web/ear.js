// What hears the bench: one copy of the Blood sound module. The audio thread has one, and so does a video while it is being saved.
export class Ear {
  constructor(x, rate, tracks, np) { this.x = x; x.__wasm_call_ctors?.(); const al = (n) => x.blood_alloc(n, 16) >>> 0; this.h = x.cv_ear_open(rate, tracks); this.np = np; this.p = { v: al(np * 8), st: al(18 * 8), lum: al(262 * 4), near: al(64), i: al(1024 * 8), o: al(1024 * 8) }; }
  /** Sound for the tape, a copy of the tape, or how things stand on the picture's side. */
  take(d) {
    const { x, p, np } = this; if (d.dub) { x.cv_ear_dub(this.h, ...d.dub); return; } if (d.copy) { x.cv_ear_copy(this.h, d.copy); return; }
    if (d.put) { const N = 16384, a = this.pcm ??= x.blood_alloc(N * 4, 16) >>> 0; for (let i = 0; i < d.put.length; i += N) { const s = d.put.subarray(i, i + N); new Float32Array(x.memory.buffer, a, N).set(s); x.cv_ear_put(this.h, i / 2 * 59.94 / 48000 + 1e-6, a, s.length); } return; }
    const m = x.memory.buffer; new Float64Array(m, p.v, np).set(d.v); new Float64Array(m, p.st, 18).set(d.st); if (d.lum) new Float32Array(m, p.lum, 262).set(d.lum); new Float64Array(m, p.near, 8).fill(0).set(d.near); x.cv_ear_tell(this.h, p.v, np, p.st, 18, p.lum, 262, p.near, 8); this.told = true;
  }
  /** How loud the deck's left and right are. */
  level() { const { x, p } = this; x.cv_ear_level(this.h, p.st, 2); return [...new Float64Array(x.memory.buffer, p.st, 2)]; }
  /** Hears `n` moments, 1024 at most. `fill` gets the place for what goes in; what comes out is left and right by turns, good until the next call. */
  run(n, fill) { const { x, p } = this; fill(new Float32Array(x.memory.buffer, p.i, n * 2)); x.cv_ear_run(this.h, p.i, n * 2, p.o, n * 2); return new Float32Array(x.memory.buffer, p.o, n * 2); }
}
