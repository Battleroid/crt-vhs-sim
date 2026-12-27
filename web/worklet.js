// The audio thread: its own copy of the Blood module, fed with what the picture's side knows.
class Ear extends AudioWorkletProcessor {
  constructor({ processorOptions: o }) {
    super(); const x = this.x = new WebAssembly.Instance(o.module, {}).exports; x.__wasm_call_ctors?.(); const al = (n) => x.blood_alloc(n, 16) >>> 0; this.h = x.cv_ear_open(sampleRate, o.tracks); this.np = o.np; this.p = { v: al(o.np * 8), st: al(17 * 8), lum: al(262 * 4), near: al(64), i: al(1024 * 8), o: al(1024 * 8) }; this.late = 0;
    this.port.onmessage = ({ data: d }) => { if (d.dub) { x.cv_ear_dub(this.h, d.dub[0], d.dub[1], d.dub[2], d.dub[3]); return; } if (d.copy) { x.cv_ear_copy(this.h, d.copy); return; } if (d.put) { const N = 16384, a = this.pcm ??= x.blood_alloc(N * 4, 16) >>> 0; for (let i = 0; i < d.put.length; i += N) { const s = d.put.subarray(i, i + N); new Float32Array(x.memory.buffer, a, N).set(s); x.cv_ear_put(this.h, i / 2 * 59.94 / 48000 + 1e-6, a, s.length); } return; } const m = x.memory.buffer, p = this.p; new Float64Array(m, p.v, o.np).set(d.v); new Float64Array(m, p.st, 17).set(d.st); if (d.lum) new Float32Array(m, p.lum, 262).set(d.lum); new Float64Array(m, p.near, 8).fill(0).set(d.near); x.cv_ear_tell(this.h, p.v, o.np, p.st, 17, p.lum, 262, p.near, 8); this.told = true; };
  }
  process([inp], [out]) {
    if (!this.told) return true; const n = out[0].length, m = () => this.x.memory.buffer, i = new Float32Array(m(), this.p.i, n * 2), l = inp?.[0], r = inp?.[1] ?? l; for (let k = 0; k < n; k++) { i[2 * k] = l ? l[k] : 0; i[2 * k + 1] = r ? r[k] : 0; }
    this.x.cv_ear_run(this.h, this.p.i, n * 2, this.p.o, n * 2); const o = new Float32Array(m(), this.p.o, n * 2); for (let k = 0; k < n; k++) { out[0][k] = o[2 * k]; if (out[1]) out[1][k] = o[2 * k + 1]; } return true;
  }
}
registerProcessor('ear', Ear);
