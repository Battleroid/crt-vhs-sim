// The audio thread: its own copy of the Blood module, fed with what the picture's side knows.
import { Ear } from './ear.js';
class Hears extends AudioWorkletProcessor {
  constructor({ processorOptions: o }) { super(); this.ear = new Ear(new WebAssembly.Instance(o.module, {}).exports, sampleRate, o.tracks, o.np); this.n = 0; this.port.onmessage = ({ data }) => this.ear.take(data); }
  process([inp], [out]) {
    if (!this.ear.told) return true; const n = out[0].length, l = inp?.[0], r = inp?.[1] ?? l; const o = this.ear.run(n, (i) => { for (let k = 0; k < n; k++) { i[2 * k] = l ? l[k] : 0; i[2 * k + 1] = r ? r[k] : 0; } });
    for (let k = 0; k < n; k++) { out[0][k] = o[2 * k]; if (out[1]) out[1][k] = o[2 * k + 1]; } if (++this.n % 8 === 0) this.port.postMessage(this.ear.level()); return true;
  }
}
registerProcessor('ear', Hears);
