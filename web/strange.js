// Reads strange.txt and makes it happen. It decides when; how it looks and sounds follows from the simulation, by way of `act`.
const GROUPS = { mall: { north: 0, south: 1, court: 2, shops: 3, food: 4, back: 5, sky: 6 }, dream: { corridor: 0, water: 2, windows: 3, street: 4, rooms: 5, sky: 6 } }, SOUNDS = ['clang', 'slam', 'phone', 'shutter', 'horse', 'hum', 'whisper', 'drip', 'knock', 'chime'], WHERE = { far: 0, near: 1, behind: 2 };
const span = (t, why) => { const m = /^(\d+(?:\.\d+)?)(?:-(\d+(?:\.\d+)?))?$/.exec(t ?? ''); if (!m) throw new Error(why); return [+m[1], +(m[2] ?? m[1])]; }, num = (t, why) => { const v = parseFloat(t); if (t === undefined || Number.isNaN(v)) throw new Error(why); return v; };
/** What each "when" asks for: how many numbers, and whether it is so. `s` is how things stand. */
const WHEN = { still: [1, (s, a) => s.still >= a], floor: [1, (s, a) => s.floor >= a], seen: [1, (s, a) => s.on && s.seen >= a], unseen: [1, (s, a) => s.unseen >= a], closer: [1, (s, a) => s.on && s.far <= a], gone: [0, (s) => !s.on], near: [3, (s, x, z, r) => Math.hypot(s.x - x, s.z - z) <= r], after: [1, (s, a) => s.loops >= a], running: [0, (s) => s.speed > 2.6], wet: [0, (s) => s.wet], dark: [0, (s) => s.dark], light: [0, (s) => !s.dark], night: [0, (s) => s.night], lamp: [0, (s) => s.lamp], strange: [1, (s, a) => s.odd >= a] };

/** The rules for each place, and what could not be read. */
export function read(text) {
  const places = { mall: [], dream: [] }, wrong = []; let place = null;
  text.split(/\r?\n/).forEach((raw, i) => {
    const line = raw.replace(/#.*/, '').trim(); if (!line) return; try {
      const head = /^\[(\w+)\]$/.exec(line); if (head) { if (!places[head[1]]) throw new Error(`there is no place called ${head[1]}`); place = head[1]; return; } if (!place) throw new Error('a line before the first [place]'); const [left, right, more] = line.split('->'); if (!right || more !== undefined) throw new Error('it needs one ->');
      const rule = { line: i + 1, tests: [], chance: 1, rest: 6, once: false, acts: [], place }; let w = left.trim(); const f = / for (\S+)$/.exec(w); if (f) { rule.rest = num(f[1], `"for" what?`); w = w.slice(0, f.index); }
      if (/ once$/.test(w)) { rule.once = true; w = w.slice(0, -5); }
      for (const part of w.split(/\s+and\s+/)) { const [k, ...a] = part.trim().split(/\s+/); if (k === 'every') rule.every = span(a[0], 'every how many seconds?'); else if (k === 'at') { rule.at = num(a[0], 'at how many seconds?'); rule.once = true; } else if (k === 'chance') rule.chance = num(a[0], 'what chance?') / 100; else if (k === 'once') rule.once = true; else { const t = WHEN[k]; if (!t) throw new Error(`"${k}" is not a when`); if (a.length !== t[0]) throw new Error(`"${k}" takes ${t[0]} number${t[0] === 1 ? '' : 's'}`); const v = a.map((q) => num(q, `"${q}" is not a number`)); rule.tests.push((s) => t[1](s, ...v)); } }
      for (const part of right.split(',')) rule.acts.push(what(part.trim().split(/\s+/), place)); places[place].push(rule);
    } catch (e) { wrong.push(`Line ${i + 1} of strange.txt: ${e.message}.`); }
  }); return { places, wrong };
}
/** One "what": a function from a die to a command, [kind, ...numbers]. Kinds up to 8 are the simulation's; the others are the page's. */
function what([k, ...a], place) {
  const pick = ([lo, hi], r) => lo + (hi - lo) * r(); switch (k) {
    case 'dark': case 'bright': { const g = { here: 98, all: 99, ...GROUPS[place] }[a[0]]; if (g === undefined) throw new Error(`there are no lights called ${a[0]} in the ${place}`); const t = span(a[1], `${k} for how long?`); return (r) => [1, g, k === 'dark' ? .015 : 2, pick(t, r)]; }
    case 'stand': { if (a[0] === 'behind') { const d = num(a[1] ?? '3', 'behind by how much?'); return () => [2, 1, d]; } const x = num(a[0], 'stand where?'); if (a[1] !== undefined) { const z = num(a[1], 'stand where?'); return () => [2, 2, x, z]; } return () => [2, 3, x]; }
    case 'leave': return () => [2, 0]; case 'steps': { const t = span(a[0], 'steps for how long?'); return (r) => [3, pick(t, r), a[1] === 'loud' ? 1.1 : .4]; } case 'take': return () => [4];
    case 'sound': { const n = SOUNDS.indexOf(a[0]); if (n < 0) throw new Error(`there is no sound called ${a[0]}`); const q = a[1] ?? 'far'; if (q in WHERE) return () => [5, n, WHERE[q]]; const x = num(q, 'a sound from where?'), z = num(a[2], 'a sound from where?'); return () => [5, n, 3, x, z]; }
    case 'music': { const v = a[0] === 'stop' ? .03 : a[0] === 'slow' ? .62 : num(a[0], 'the music how?') / 100, t = span(a[1], 'the music for how long?'); return (r) => [6, v, pick(t, r)]; } case 'come': { const v = num(a[0], 'come how fast?'), t = span(a[1], 'come for how long?'); return (r) => [7, v, pick(t, r)]; } case 'stare': { const t = span(a[0], 'stare for how long?'); return (r) => [8, pick(t, r)]; }
    case 'move': { const x = num(a[0], 'move to where?'), z = num(a[1], 'move to where?'), y = (parseFloat(a[2] ?? '0') || 0) * Math.PI / 180; return () => [9, x, z, y]; }
    case 'clock': { if (a[0] !== 'stop' && a[0] !== 'back') throw new Error('the clock can stop or go back'); const t = span(a[1], 'the clock for how long?'); return (r) => ['clock', a[0] === 'stop' ? 0 : -1, pick(t, r)]; } case 'go': if (!GROUPS[a[0]]) throw new Error(`there is no place called ${a[0]}`); return () => ['go', a[0]]; case 'wait': { const t = span(a[0], 'wait how long?'); return (r) => ['wait', pick(t, r)]; }
    default: throw new Error(`"${k}" is not a what`);
  }
}
/** Keeps the time for one walk in one place. `act` does a command and says whether it could be done. */
export class Strange {
  constructor(rules, act, seed = Math.random() * 2 ** 31) { this.r = seed >>> 0 || 1; this.act = act; this.t = 0; this.later = []; this.rules = rules.map((q) => ({ ...q, next: q.every ? this.gap(q) : 0, done: false, was: false })); }
  die = () => { this.r = (Math.imul(this.r ^ (this.r >>> 15), 0x2c1b3c6d) + 0x9e3779b9) >>> 0; let v = this.r; v ^= v >>> 12; v = Math.imul(v, 0x297a2d39); return ((v ^ (v >>> 15)) >>> 0) / 2 ** 32; };
  gap(q) { return q.every[0] + (q.every[1] - q.every[0]) * this.die(); }
  /** `dt` seconds on. `s`: how things stand. */
  step(dt, s) {
    this.t += dt; this.s = s; const due = this.later.filter((q) => q.t <= this.t); if (due.length) { this.later = this.later.filter((q) => q.t > this.t); for (const q of due) this.run(q.acts); }
    for (const q of this.rules) {
      if (q.done) continue; const go = q.go ??= q.acts.some((a) => ['go', 9].includes(a(this.die)[0])); if (s.odd <= 0 && !go) continue; if (q.every) { q.next -= dt * (.6 + s.odd * .009); if (q.next > 0) continue; } else { if ((q.next -= dt) > 0) continue; if (q.at !== undefined && this.t < q.at) continue; }
      if (!q.tests.every((t) => t(s))) { if (q.every) q.next = 1; continue; } q.next = q.every ? this.gap(q) : q.rest; if (this.die() >= q.chance) continue; if (q.once) q.done = true; this.run(q.acts.map((a) => a(this.die)), q);
    }
  }
  run(acts) { for (let i = 0; i < acts.length; i++) { const a = acts[i]; if (a[0] === 'wait') { this.later.push({ t: this.t + a[1], acts: acts.slice(i + 1) }); return; } const ok = this.act(a); if (ok && a[0] === 2) this.s.unseen = 0; this.last = [...(this.last ?? []).slice(-19), [this.t.toFixed(1), ...a, !!ok]]; } }
}
/** How things stand, from the simulation's own account of them. */
export const stands = (L, o) => ({ x: L[0], z: L[2], still: L[23], floor: L[24], loops: L[25], on: L[14] > 0, seen: L[27], unseen: L[18], far: L[28], speed: L[19], wet: L[30] > 0, dark: L[21] > 0, ...o });
