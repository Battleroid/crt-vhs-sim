// The camcorder's microphone and its digital recorder's sound: one copy of the Blood module. The audio thread has one, and so does a walk while it is rendered.
/** Fills a copy of the module with the memory of another. */
export function load(x, bytes) { const more = bytes.byteLength - x.memory.buffer.byteLength; if (more > 0) x.memory.grow(more / 65536); new Uint8Array(x.memory.buffer).set(new Uint8Array(bytes)); }
export class Capsule {
  /** `from`: what `save` gave, to go on from there. */
  constructor(x, rate, np, from) {
    this.x = x; x.__wasm_call_ctors?.(); if (from) { load(x, from.bytes); this.p = from.p; return; }
    const al = (n) => x.blood_alloc(n, 16) >>> 0; this.p = { np, v: al(np * 8), say: al(320 * 4), o: al(2048 * 8), h: x.cam_mic_open(rate), d: x.cam_dv_open(rate), q: al(14 * 8), f: al(2048 * 8) };
  }
  save() { return { bytes: this.x.memory.buffer.slice(0), p: this.p }; }
  /** What the picture's side says, once a field. `dv`: how the digital recorder keeps sound. `v` and `say`: where the camera is and what happened. */
  tell({ v, say, dv }) {
    const { x, p } = this; if (dv) { new Float64Array(x.memory.buffer, p.q, 14).set(dv); x.cam_dv_tell(p.d, p.q, 14); } if (!v) return;
    const m = x.memory.buffer; new Float64Array(m, p.v, p.np).set(v); new Float32Array(m, p.say, 320).set(say); x.cam_mic_tell(p.h, p.v, p.np, p.say, 320);
  }
  /** The next `n` moments off the microphone, 1024 at most, left and right by turns. */
  hear(n) { const { x, p } = this; x.cam_mic_run(p.h, p.o, n * 2); return new Float32Array(x.memory.buffer, p.o, n * 2); }
  /** Sound as it comes back off the digital tape: what `hear` just gave, or `i`. */
  tape(n, i) { const { x, p } = this; if (i) new Float32Array(x.memory.buffer, p.o, n * 2).set(i); x.cam_dv_run(p.d, p.o, n * 2, p.f, n * 2); return new Float32Array(x.memory.buffer, p.f, n * 2); }
}
