// Sends sound through the audio thread's copy of the simulation, and tells it what the picture's side is doing.
export class Sound {
  constructor(g) { this.g = g; this.near = g.sim.alloc(64); this.scan = g.sim.alloc(64); this.lum = null; this.beam = 0; this.dubs = []; }
  async start() {
    if (this.ctx) return this.ctx.resume(); const c = this.ctx = new AudioContext({ latencyHint: 'interactive', sampleRate: 48000 }); await c.audioWorklet.addModule('worklet.js'); const module = await WebAssembly.compileStreaming(fetch('sim.wasm')).catch(async () => WebAssembly.compile(await (await fetch('sim.wasm')).arrayBuffer()));
    this.node = new AudioWorkletNode(c, 'ear', { numberOfInputs: 1, numberOfOutputs: 1, outputChannelCount: [2], processorOptions: { module, tracks: this.g.tracks, np: this.g.sim.params.length } }); this.node.connect(c.destination); this.node.port.onmessage = ({ data }) => { this.level = data; this.heard = performance.now(); }; this.node.onprocessorerror = () => { this.failed = true; }; this.tell(this.g.look(), 1, 9); for (const d of this.dubs) this.node.port.postMessage(d); this.dubs = []; return c.resume();
  }
  dub(from, n, pattern, sound = true) { if (!from && n > 500) this.dubs = []; this.tell(this.g.look(), 1, 9); this.post({ dub: [from, n, pattern, sound ? 1 : 0] }); }
  /** Sound laid on the tape from its start, left and right by turns at 48 kHz; and the tape copied, up to a track. */
  put(pcm) { this.dubs = []; this.post({ put: pcm }); }
  copy(tracks) { this.post({ copy: tracks }); }
  post(d) { this.node ? this.node.port.postMessage(d) : this.dubs.push(d); }
  /** The terminal's bell, as part of the program's sound. */
  beep() { if (!this.ctx) return; const c = this.ctx, o = new OscillatorNode(c, { type: 'square', frequency: 980 }), a = new GainNode(c, { gain: .12 }); o.connect(a).connect(this.node); o.start(); o.stop(c.currentTime + .14); }
  /** A media element or a stream becomes the program's sound. */
  from(src) { this.src?.disconnect(); this.src = null; if (!src || !this.ctx) return; this.src = src instanceof MediaStream ? (src.getAudioTracks().length ? this.ctx.createMediaStreamSource(src) : null) : (src._node ??= this.ctx.createMediaElementSource(src)); this.src?.connect(this.node); }
  tell(L, slow, kind) { if (!this.node || !this.g.S) return; this.node.port.postMessage(this.state(L, slow, kind)); this.peek(); }
  /** How things stand, for whoever hears them. */
  state(L, slow, kind) {
    const { x } = this.g.sim, g = this.g; x.cv_near(g.h, this.near, 8); x.cv_scan(g.h, this.scan, 8); const m = x.memory.buffer, q = new Float64Array(m, this.scan, 8);
    return { v: Float64Array.from(g.sim.v), near: new Float64Array(m, this.near, 8).slice(0, 7), lum: this.lum, st: Float64Array.of(L[0], L[1], L[3], L[9], kind, L[6], L[7], this.beam, q[0], q[1], q[2], q[3], q[4], q[5], q[6], L[2], slow, this.wire ? 1 : 0) };
  }
  /** The beam's current line by line, for what leaks from picture to sound. */
  async peek() { if (this.busy) return; this.busy = true; try { const L = await this.g.read('L', 32768, 16640), u = new Uint32Array(L.buffer), o = new Float32Array(262); let s = 0; for (let i = 0; i < 262; i++) { const a = 256 + ((u[5] - 300 + i) & 1023) * 16, k = Math.min(261, Math.max(0, L[a + 3] | 0)); o[k] = L[a + 13]; s += L[a + 13]; } this.lum = o; this.beam = s / 262; } catch { /* the device went */ } this.busy = false; }
}
