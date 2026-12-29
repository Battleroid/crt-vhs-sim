// Records a walk as what the hands did, not as pictures, and renders it afterwards: the same walk again, one field at a time, into a video.
import { Capsule, load } from './capsule.js'; import { Movie } from './movie.js'; import { Ear } from './ear.js';
const pick = (o, keys) => Object.fromEntries(keys.map((k) => [k, structuredClone(o[k])])), WALK = ['n', 'where', 'sec', 'clock', 'now', 'L'], DIGITAL = ['level', 'fadeTo', 'takes', 'was', 'dig', 'zoomed', 'lost'], TAPE = ['count', 'at', 'fields'];
const FEWEST = 30, LATE = 3; // fields: the shortest recording, and how far the picture is behind the camera

export class Film {
  constructor(w) {
    this.w = w; const { $, el } = w.b, button = (t, key, f) => { const e = el('button', { type: 'button' }, t, el('kbd', { textContent: key })); e.onclick = () => { f(); $('#view').focus({ preventScroll: true }); }; w.acts[key.toLowerCase()] = f; return e; };
    this.take = button('Record the walk', 'K', () => (this.on ? this.stop() : this.start())); this.out = button('Render it', 'O', () => this.render()); $('#does').before(el('div', { id: 'film' }, this.take, this.out)); w.shows.push(() => this.show()); this.show();
    addEventListener('keydown', (e) => { if (!this.busy || e.ctrlKey || e.metaKey || e.altKey || e.target === this.out && (e.key === 'Enter' || e.key === ' ')) return; e.stopImmediatePropagation(); if (e.key.toLowerCase() === 'o' && !e.repeat) this.render(); }, true);
  }
  show() { const { reel: r, on, busy } = this, s = on ? Math.floor(r.fields.length / this.w.b.rate()) : 0; this.take.firstChild.data = on ? `Stop recording ${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}` : 'Record the walk'; this.take.setAttribute('aria-pressed', !!on); this.out.hidden = !r || on; this.out.firstChild.data = busy ? 'Stop rendering' : 'Render it'; }

  /** How the digital recorder stands, and a way to put it back. */
  digital() { const d = this.w.digital; if (!d) return () => {}; const a = pick(d, DIGITAL), b = pick(d.dv, TAPE), rows = d.dv.rows; return () => { Object.assign(d, structuredClone(a)); if (d.dv.rows === rows) Object.assign(d.dv, b); d.tag = ''; }; }
  /** Starts a recording: a copy of the world as it is, then for each field what went into it, and between fields what was changed. */
  start() {
    const { w } = this, { b, g } = w; if (this.busy || !w.up) return; const proto = Object.getPrototypeOf(w), last = [...g.sim.v], fields = [], notes = []; let k = 0;
    const r = this.reel = { fields, notes, memory: w.mem.slice(0), h: w.h, p: w.p, state: pick(w, WALK), values: [...b.values], bench: [...last], u: w.mall.u.slice(), track: g.look()[0], digital: this.digital(), dv: !!w.tape, mic: null }; this.on = true;
    if (w.mic && w.micSr === 48000) { w.mic.port.onmessage = (e) => { r.mic = e.data; }; w.mic.port.postMessage('save'); }
    const watch = (name, args = (...a) => a) => { w[name] = (...a) => { a = args(...a); if (a[0]?.[0] !== 'go') notes.push([k, name, a]); return proto[name].apply(w, a); }; }; watch('set'); watch('mend'); watch('happen'); watch('enter', (n) => [n, w.seed()]);
    g.before = () => {
      g.sim.v.forEach((v, i) => { if (v !== last[i]) { last[i] = v; notes.push([k, 'put', [g.sim.params[i].key, v]]); } }); const { fadeTo = 0, takes = 0, level = 0 } = w.tape ?? {}; k++; w.field(); fields.push(Float64Array.of(...new Float64Array(w.mem, w.p.i, 24), fadeTo, takes, level));
    }; this.show();
  }
  stop() { const { w, reel: r } = this; if (!this.on) return; this.on = false; for (const k of ['set', 'mend', 'happen', 'enter']) delete w[k]; w.b.g.before = () => w.field(); if (r.fields.length < FEWEST) this.reel = null; this.show(); }

  /** Every adjustment at once. The tube goes first, because it brings others with it. */
  dress(bench, values) { const { b } = this.w, { params, at } = b.g.sim; values.forEach((v, i) => { b.values[i] = v; }); for (const k of ['tube', ...params.map((p) => p.key)]) if (b.get(k) !== bench[at[k]]) b.put(k, bench[at[k]], true); }
  /** Joins a walk to its place, its recorder and the TV. */
  join(w) { const { b, g } = w; w.mall.shape(b.get('std') ? 576 : 482); if (w.tape) { w.lines(); g.deck(0); } else { g.setPic(w.mall.tex); w.direct.see(w.mall.tex); w.live = null; w.show(w.shown); } }
  /** Puts the tape back at a track, by whole turns of the drum, so that each head keeps to its own tracks. */
  wind(track) { const { g } = this.w.b, x = g.look()[0]; g.sim.x.cv_seek(g.h, x - 2 * Math.floor((x - track) / 2)); }

  /** Walks the recording again and keeps what is being watched as a video. Pressed again, it gives up. */
  async render(save = true) {
    if (this.busy) { this.busy.stop = true; return null; } this.stop(); const { w, reel: r } = this, { b, g } = w, { $, say } = b; if (!r) return null; if (w.going || w.fitting) { say('Try again in a moment.'); return null; }
    const me = this.busy = w.rendering = {}, N = r.fields.length, kept = { bench: [...g.sim.v], values: [...b.values], track: g.look()[0], digital: this.digital() }, rest = [...$('#field').children].filter((e) => e.id !== 'film').concat($('#sheet'), this.take), done = () => g.device.queue.onSubmittedWorkDone(); if (w.bench) w.onBench(false); document.exitPointerLock?.(); for (const e of rest) e.inert = true; this.show(); let movie = null, out = null, trouble = null;
    try {
      say('Rendering the walk: getting ready.'); const [cam, sim] = await Promise.all(['cam', 'sim'].map(async (n) => WebAssembly.compile(await (await fetch(`${n}.wasm`)).arrayBuffer()))), open = (m) => new WebAssembly.Instance(m, {}).exports, world = open(cam); load(world, r.memory);
      const mic = new Capsule(open(cam), 48000, b.params.length, r.mic), ear = new Ear(open(sim), 48000, g.tracks, g.sim.params.length), snd = Object.assign(Object.create(b.snd), { tell(...a) { ear.take(this.state(...a)); this.peek(); } });
      // The walk again: a second one that starts out as the first and keeps its changes to itself. Nothing strange happens but what is in the recording.
      this.dress(r.bench, r.values); const v = Object.create(w, { strange: { get: () => ({ step() {} }), set() {} } }); Object.assign(v, structuredClone(r.state), { b: { ...b, snd }, x: world, h: r.h, p: r.p, mall: w.places[r.state.where], tape: r.dv ? w.digital : null, mic: { port: { postMessage: (d) => mic.tell(d) } } }); if (w.digital) w.digital.b.stampText = () => v.dateText(); this.join(v); r.digital(); this.wind(r.track);
      let left = v.tape ? 62 : 142, k = 0, j = 0; const none = new Float32Array(512), from = v.tape?.dv.count;
      /** The moment before it starts, held still while the tape and the TV run in. */
      const still = () => { left--; const u = v.mall.u; u.set(r.u); u[3] = (r.u[3] + left) & 1; u[5] += left; u[78] = left % Math.max(1, u[77]) ? 0 : 1; v.mall.field(); g.shaken = v.tape ? null : none; if (v.tape) { v.tape.field(u, none, v.L, v.shown); v.tape.dv.count = from; } };
      const next = () => {
        if (left > 0) return still(); if (!k) { r.digital(); this.wind(r.track); } if (k >= N) return v.field(); for (; j < r.notes.length && r.notes[j][0] <= k; j++) { const [, name, a] = r.notes[j]; if (name === 'put') b.put(...a, true); else { if (name === 'set') b.values[a[0]] = a[1]; v[name](...a); } }
        const f = v.force = r.fields[k++].slice(); f[20] = 12; if (v.tape) [v.tape.fadeTo, v.tape.takes, v.tape.level] = f.slice(24); v.field();
      };
      g.before = next; for (let i = left - 12; i > 0; i--) { g.block(); if (i % 16 === 0) await done(); } g.pos = (g.ready - 64) >>> 0;
      movie = await Movie.open(1440, 1080, b.get('std') ? [50, 1] : [60000, 1001]); const cv = new OffscreenCanvas(1440, 1080), cx = cv.getContext('webgpu'), sx = $('#view').getContext('webgpu'), draw = (c) => { const t = c.getCurrentTexture().createView(); if (!v.draw(t)) g.flat(t); }; cx.configure({ device: g.device, format: g.format, alphaMode: 'opaque' });
      const look = () => { b.places(); g.expo = null; g.frame(0, 1); v.after(g.look(), 0); }, hear = (n, keep) => { while (n > 0) { const c = Math.min(n, 1024), s = ear.run(c, (i) => { if (!k) return i.fill(0); const s = mic.hear(c); i.set(v.tape ? mic.tape(c) : s); }); if (keep) movie.sound(s); n -= c; } };
      while (k < LATE && !me.stop) { look(); hear(800, false); await done(); }
      while (k < N && !me.stop) { look(); draw(cx); const p = movie.picture(cv); hear(movie.owed, true); if (movie.n % 8 === 0) { draw(sx); say(`Rendering the walk: ${Math.round(k / N * 100)}%`); await done(); } await p; }
      if (!me.stop) out = await movie.finish();
    } catch (e) { trouble = e; console.error(e); } finally { if (!out) movie?.close(); if (w.digital) w.digital.b.stampText = () => w.dateText(); this.dress(kept.bench, kept.values); kept.digital(); this.join(w); this.wind(kept.track); g.before = () => w.field(); g.pos = (g.ready - 64) >>> 0; w.held.clear(); w.once = {}; w.look = [0, 0]; for (const e of rest) e.inert = false; this.busy = w.rendering = null; this.show(); }
    if (!out) { say(trouble ? `The walk could not be rendered: ${trouble.message}` : 'Stopped. Nothing was saved.'); return null; }
    if (save) { const a = b.el('a', { href: URL.createObjectURL(out), download: 'walk.mp4' }); a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 60000); say('Your walk is saved as walk.mp4.'); } return out;
  }
}
