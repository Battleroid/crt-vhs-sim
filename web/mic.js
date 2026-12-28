// The microphone's thread: told once a field where the camcorder is and what happened.
import { Capsule } from './capsule.js';
const put = (o, s) => { for (let k = 0; k < o[0].length; k++) { o[0][k] = s[2 * k]; o[1][k] = s[2 * k + 1]; } };
class Mic extends AudioWorkletProcessor {
  constructor({ processorOptions: o }) {
    super(); this.c = new Capsule(new WebAssembly.Instance(o.module, {}).exports, sampleRate, o.np); this.reel = null; this.end = 0; this.at = 0; this.i = new Float32Array(2048);
    this.port.onmessage = ({ data: d }) => {
      if (d === 'off') { this.on = false; this.back = false; return; } if (d === 'keep') { this.on = false; this.back = true; return; } if (d === 'save') { this.port.postMessage(this.c.save()); return; } this.c.tell(d); this.dv = !!d.dv; this.idle = 0;
      if (d.play !== undefined) { /* the end of a reel that has gone round is where it was left */ const n = Math.min(this.end, Math.round(d.long * sampleRate)), to = this.end - n + d.play * sampleRate; if (Math.abs(to - this.at) > sampleRate * .06) this.at = to; return; } this.on = true;
    };
  }
  process(_, [out]) {
    if (this.back) return this.again(out); if (!this.on) return true; const n = out[0].length; /* with nothing heard for a while the picture has stopped, and so does time */ if ((this.idle += n) > sampleRate * .4) return true; const o = this.c.hear(n); if (!this.dv) { put(out, o); return true; }
    /* three minutes of tape, as whole numbers */ this.reel ??= new Int16Array(sampleRate * 360); const R = this.reel; for (let k = 0; k < 2 * n; k++) R[(this.end * 2 + k) % R.length] = Math.max(-32767, Math.min(32767, Math.round(o[k] * 32767))); this.end += n; put(out, this.c.tape(n)); return true;
  }
  /** The tape again, from where the picture is. */
  again(out) { const n = out[0].length, R = this.reel; if (!R || (this.idle += n) > sampleRate * .4) return true; const i = this.i.subarray(0, n * 2), a = Math.max(0, Math.floor(this.at)); for (let k = 0; k < n * 2; k++) i[k] = a * 2 + k < this.end * 2 ? R[(a * 2 + k) % R.length] / 32767 : 0; this.at += n; put(out, this.c.tape(n, i)); return true; }
}
registerProcessor('mic', Mic);
