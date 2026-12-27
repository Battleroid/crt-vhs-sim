// A walk with the camcorder: hands in, one field of light and sound out, and the bench's own recorder, tape and tube after it.
import { Mall } from './mall.js';
const KEYS = { w: 'f', arrowup: 'f', s: 'b', arrowdown: 'b', a: 'l', arrowleft: 'l', d: 'r', arrowright: 'r', shift: 'run', c: 'low', q: 'out', e: 'in', x: 'shake', ' ': 'jump' };

export class Walk {
  static async open(b, tell) {
    const w = new Walk(); Object.assign(w, { b, g: b.g, up: false, bench: false, held: new Set(), look: [0, 0], once: {}, wheel: 0, meter: null, fresh: false, live: false, n: 0, spp: 10, since: 0 });
    const { instance } = await WebAssembly.instantiate(await (await fetch('cam.wasm', { cache: 'no-cache' })).arrayBuffer(), {}), x = w.x = instance.exports; x.__wasm_call_ctors?.(); const al = (n) => x.blood_alloc(n, 16) >>> 0; w.p = { i: al(24 * 8), u: al(1024), k: al(8192), say: al(320 * 4), o: al(23 * 8), v: al(b.params.length * 8) };
    w.mall = await Mall.open(w.g, x); tell(.35, 'Letting the light settle'); await w.mall.settle(+(new URLSearchParams(location.search).get('settle') ?? 24), (v) => tell(.35 + .65 * v)); w.at = Object.fromEntries(b.params.map((p, i) => [p.key, i])); w.build(); return w;
  }
  get mem() { return this.x.memory.buffer; }
  set(i, v) { if (this.h) this.x.cam_set(this.h, i, v); }
  mend() { if (this.h) this.x.cam_mend(this.h); }
  build() {
    const { $, el, put, get } = this.b, does = $('#does'); this.shows = []; const act = (t, key, f, on) => { const e = el('button', { type: 'button' }, t, el('kbd', { textContent: key })); e.onclick = () => { f(); $('#view').focus({ preventScroll: true }); }; if (on) this.shows.push(() => { const v = on(); e.setAttribute('aria-pressed', !!v); if (typeof v === 'string') e.firstChild.data = v; else e.firstChild.data = t; }); does.append(e); return f; };
    this.acts = { t: act('Throw it', 'T', () => { if (this.L?.[3] === 0) this.once.pick = 1; else this.once.throw = 1; }, () => (this.L?.[3] === 0 ? 'Pick it up' : false)), g: act('Drop it', 'G', () => { this.once.throw = .08; }), f: act('Lamp', 'F', () => put('lamp', get('lamp') ? 0 : 1), () => !!get('lamp')), v: act('Skip the tape', 'V', () => this.straight(!this.live), () => this.live), b: act('See it on the bench', 'B', () => this.onBench(!this.bench), () => this.bench), n: act('Fresh battery', 'N', () => { this.once.battery = 1; }), r: act('Repair', 'R', () => this.mend()), tab: act('Settings', 'Tab', () => { document.body.classList.toggle('free'); if (!document.body.classList.contains('free')) document.exitPointerLock?.(); }, () => !document.body.classList.contains('free')), m: act('Sound', 'M', () => this.b.sound().then(() => this.hear())) };
    $('#back').onclick = () => this.b.home(); const view = $('#view');
    addEventListener('keydown', (e) => { if (!this.up || e.ctrlKey || e.metaKey || e.altKey || /INPUT|SELECT|TEXTAREA/.test(e.target.tagName) && e.key !== 'Escape') return; const k = e.key.toLowerCase(); if (k === 'tab' && e.target !== view && e.target !== document.body) return; if (e.target.tagName === 'BUTTON' && (k === ' ' || k === 'enter')) return; if (KEYS[k]) { this.held.add(KEYS[k]); e.preventDefault(); } else if (this.acts[k] && !e.repeat) { this.acts[k](); e.preventDefault(); } });
    addEventListener('keyup', (e) => { this.held.delete(KEYS[e.key.toLowerCase()]); }); addEventListener('blur', () => this.held.clear());
    addEventListener('mousemove', (e) => { if (!this.up || this.bench) return; if (document.pointerLockElement === view || this.drag) this.turn(e.movementX, e.movementY); }); addEventListener('pointerup', () => { this.drag = false; });
    view.addEventListener('wheel', (e) => { if (this.up && !this.bench) this.wheel = Math.max(-1, Math.min(1, -e.deltaY / 60)) * 9; }, { passive: true });
  }
  turn(dx, dy) { const k = .0021 * Math.min(1, 5 / (this.L?.[4] ?? 5)); this.look[0] += dx * k; this.look[1] -= dy * k; }
  /** The mouse belongs to the camera from a click until Escape. Where that is not allowed, dragging turns it. */
  grab(e) { this.drag = true; const v = this.b.$('#view'); v.focus({ preventScroll: true }); if (e.pointerType === 'mouse') v.requestPointerLock?.()?.catch?.(() => {}); }
  onBench(on) { this.bench = on; document.exitPointerLock?.(); this.b.$('#view').style.cssText = ''; }
  /** Without the tape: the camera's own picture, while it goes on recording. */
  straight(on) { this.live = on; const g = this.g, x = g.look()[0]; g.sim.x.cv_seek(g.h, x); g.deck(on ? 2 : 6); }
  async start() {
    const { g, x, b } = this; this.h = x.cam_open((performance.now() * 1000) >>> 0); b.values.forEach((v, i) => x.cam_set(this.h, i, v)); this.keep = ['vcr_in', 'play_speed', 'i_storm'].map((k) => [k, b.get(k)]); for (const [k, v] of [['src', 1], ['vcr_in', 0], ['play_speed', 1], ['i_storm', 0]]) b.put(k, v, true); this.up = true; this.live = false; this.bench = false; this.once = {}; this.held.clear(); this.meters = null; this.wraps = 0; this.far = 0; this.n = 0; this.L = null; document.body.classList.add('free');
    this.mall.shape(b.get('std') ? 576 : 482); g.setPic(this.mall.tex); g.before = () => this.field(); g.sim.x.cv_seek(g.h, 0); g.deck(6); b.sc.tapeTo = 1; for (let i = 0; i < 130; i++) { g.block(); if (i % 16 === 15) await g.device.queue.onSubmittedWorkDone(); } g.pos = (g.ready - 64) >>> 0; await this.hear(); b.$('#view').focus({ preventScroll: true }); b.say('Click the picture to look around. W, A, S, D to walk, Shift to run, X to shake, wheel to zoom.');
  }
  /** The microphone goes into the recorder, when there is sound at all. */
  async hear() { const { snd, params } = this.b, c = snd.ctx; if (!this.up) return; if (!c) { try { await snd.start(); } catch { return; } } if (this.mic) return; const q = snd.ctx; if (!this.module) { await q.audioWorklet.addModule('mic.js'); this.module = await WebAssembly.compile(await (await fetch('cam.wasm')).arrayBuffer()); } this.mic = new AudioWorkletNode(q, 'mic', { numberOfInputs: 0, numberOfOutputs: 1, outputChannelCount: [2], processorOptions: { module: this.module, np: params.length } }); this.mic.onprocessorerror = () => { this.deaf = true; }; snd.from(null); this.mic.connect(snd.node); }
  /** Ends the walk. Gives how much of the tape it filled. */
  stop() { const { g, b } = this; document.exitPointerLock?.(); const x = g.look()[0], end = this.wraps ? g.tracks - 12 : Math.max(60, Math.floor(x) - 2); this.up = false; g.before = null; g.shaken = null; b.snd.wire = false; this.mic?.port.postMessage('off'); this.mic?.disconnect(); this.mic = null; for (const [k, v] of this.keep) b.put(k, v, true); this.h = 0; document.body.classList.remove('free'); return end; }
  /** What the hands do from here to the next frame. */
  hands(dt) { /* a slower graphics card gets fewer rays a cell: more grain, the same light */ const ms = dt * 1000; this.pace = (this.pace ?? 24) + ((ms < 60 ? ms : 12) - (this.pace ?? 12)) * .03; if (++this.since > 60) { this.since = 0; this.spp = this.pace > 21 ? Math.max(4, this.spp - 2) : this.pace < 17.5 ? Math.min(12, this.spp + 1) : this.spp; } this.wheel *= Math.exp(-dt * 9); if (Math.abs(this.wheel) < .15) this.wheel = 0; }
  /** One field of the world, just before the recorder needs it. */
  field() {
    const { x, p, g, mall, held } = this, on = (k) => (held.has(k) ? 1 : 0), i = new Float64Array(24), o = this.once, [a, c] = this.look, soft = .45; this.look = [a * (1 - soft), c * (1 - soft)]; i.set([on('f') - on('b'), on('r') - on('l'), on('run'), on('low'), a * soft, c * soft, on('in') - on('out') || Math.max(-1, Math.min(1, this.wheel)), o.throw ?? 0, o.pick ?? 0, on('jump'), on('shake')]); if (this.meters) { i.set(this.meters.slice(0, 6), 11); i[17] = 1; } i[18] = this.b.get('std') ? 50 : 59.94; i[19] = mall.rows; i[20] = this.spp; i[21] = o.battery ? 1 : 0; this.once = {};
    Object.assign(i, this.force ?? {}); new Float64Array(this.mem, p.i, 24).set(i); x.cam_field(this.h, p.i, 24, p.u, 256, p.k, 2048, p.say, 320); mall.u.set(new Float32Array(this.mem, p.u, 256)); const slot = this.n % 4; g.shaken = new Float32Array(this.mem, p.k + slot * 2048, 512).slice(); if (this.n % 30 === 0) this.stamp(); mall.field(this.n > 130 && mall.pass < 200 ? 12000 : 0); if (!this.asking) { this.asking = true; mall.meter().then((m) => { this.meters = m; this.asking = false; }, () => {}); }
    if (this.mic) { x.cam_get(this.h, p.v, this.b.params.length); this.mic.port.postMessage({ v: new Float64Array(this.mem, p.v, this.b.params.length).slice(), say: new Float32Array(this.mem, p.say, 320).slice() }); } this.n++;
  }
  /** The camera's clock writes the date into the picture. When the lights are out it does not seem to get any later. */
  stamp() { const L = this.L; if (!L || L[21] < .5) this.sec = (this.sec ?? 0) + .5; const t = 42 * 60 + 23 * 3600 + this.sec, h = Math.floor(t / 3600) % 24, m = Math.floor(t / 60) % 60; this.mall.title(this.b.get('cam_date') ? [[`${h % 12 || 12}:${String(m).padStart(2, '0')} ${h < 12 ? 'AM' : 'PM'}`, 34, 192], [t < 86400 ? 'NOV. 14 1991' : 'NOV. 15 1991', 34, 214]] : []); }
  after(L, t) {
    const { x, p, b, g } = this; x.cam_look(this.h, p.o, 23); this.L = [...new Float64Array(this.mem, p.o, 23)]; if (L[0] < this.far - 40) this.wraps++; this.far = L[0]; b.snd.wire = b.get('mic_out') < .5; this.k = (this.k ?? 0) + 1; if (this.k % 2 === 0) b.snd.tell(L, 1, this.live ? 9 : b.get('rec_speed')); if (this.live && L[0] > g.tracks - 10) { this.wraps++; g.sim.x.cv_seek(g.h, 0); }
    if (this.k % 10) return; const v = this.L; for (const k of ['lens_mm', 'bat_charge']) { const i = this.at[k]; b.values[i] = v[k === 'lens_mm' ? 4 : 9]; b.show?.(k); } for (const f of this.shows) f(); const s = this.n / b.rate(); b.$('#finder').textContent = `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}   ${v[11] > 0 ? 'No power' : `Battery ${Math.round(v[9])}%${v[10] ? ', low' : ''}`}   Zoom ${(v[4] / 4).toFixed(1)}x   f/${v[5].toFixed(1)}   ${v[6].toFixed(0)} dB`; if (g.faults.length && !this.told) { this.told = true; b.say(`The graphics card reported a problem: ${g.faults[0].slice(0, 160)}`); }
  }
}
