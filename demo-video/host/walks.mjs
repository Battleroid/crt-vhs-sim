// The camcorder shots: node walks.mjs mall|dream [shot ...]
process.env.ASK = '?all&tape=' + (process.env.TAPE ?? 12) + '&settle=' + (process.env.SETTLE ?? 30) + '&detail=' + (process.env.DETAIL ?? 2240); globalThis.firstDub = async () => {}; const { Take, H, ease, clamp, STRIDE } = await import('./take.mjs');
await import('./light.mjs'); const [place, ...only] = process.argv.slice(2), t = await Take.make(place, null); const { a } = t; H.size.w = 1440; H.size.h = 1142; const does = (n) => !only.length || only.includes(n);
/** Somewhere in the place, looking some way: 0 looks toward -z, 90 toward +x. */
const put = (x, z, deg) => a.walk().happen([9, x, z, deg * Math.PI / 180]);
/** Turns by so many degrees over the frames of a run. */
const turner = (list) => { let was = 0; return (i) => { const w = a.walk(), at = list.reduce((s, [from, to, deg]) => s + deg * ease(clamp((i - from) / (to - from))), 0), d = at - was; was = at; w.look[0] += d * Math.PI / 180; }; };
const hold = (...k) => { const h = a.walk().held; h.clear(); for (const q of k) h.add(q); };
const begin = async (o, shown, ready = 60) => { if (!a.walk()?.up) { const T = H.clock(); ear0(); await a.goOut(o); H.ear.mic(); console.log('out', ((H.clock() - T) / 1000).toFixed(0), 's', a.g.faults); } else a.wear(o); a.walk().show(shown); if (shown > 1) for (let i = 0; i < 300 && !!a.walk().tape !== /DV|Digital/.test(o.camera); i++) await new Promise((r) => setTimeout(r, 100)); if (shown > 1) t.lite(); else t.lite(false); a.put('mall_odd', 0, true); await t.skip(STRIDE > 1 ? 12 : ready); };
const ear0 = () => {};

const { Walk } = await import('/home/claude/video/sim/walk.js'); Walk.prototype.ahead = Walk.prototype.hear = async () => {}; const SPP = +(process.env.SPP ?? 6), begun = Walk.prototype.start; Walk.prototype.start = async function (...q) { this.spp = 1; await begun.apply(this, q); this.spp = SPP; }; Walk.prototype.hands = function (dt) { this.wheel *= Math.exp(-dt * 9); if (Math.abs(this.wheel) < .15) this.wheel = 0; }; // the other place is not built while walking in this one
if (place === 'probe') { await begin({ scene: 'After closing', camera: 'VHS-C' }, 0, 10); t.start('probe'); await t.run(10); await t.cut(); process.exit(); }
export { t, a, put, turner, hold, begin, does, H, STRIDE, clamp, ease };
if (place === 'mall') {
  if (does('walk')) { await begin({ scene: 'After closing', camera: 'VHS-C' }, 0); hold('f'); await t.skip(STRIDE > 1 ? 4 : 50); t.start('walk'); const go = turner([[110, 170, 24], [190, 250, -30]]); await t.run(330, (_, i) => { go(i); if (i === 250) hold('f', 'run'); }); hold(); await t.cut(); }
  if (does('digital')) { await begin({ scene: 'After closing', camera: 'MiniDV, three chips' }, 4); put(0, 12, 0); hold('f'); await t.skip(STRIDE > 1 ? 6 : 60); t.start('digital'); await t.run(210, (_, i) => { if (i === 50) hold('f', 'in'); if (i === 110) hold('f'); }); hold(); await t.cut(); }
  if (does('night')) { await begin({ scene: 'Night vision', camera: 'MiniDV' }, 2); put(1.3, 30, 180); a.walk().happen([1, 9]); hold('f'); await t.skip(STRIDE > 1 ? 6 : 60); t.start('night'); await t.run(210); hold(); await t.cut(); }
}
if (place === 'dream') { await begin({ scene: 'A dream of a hotel', camera: 'VHS-C' }, 0);
  for (const [n, x, z, d, len] of [['hotel', 0, 0, 0, 130], ['water', 70, -10, 90, 140], ['street', 200, 0, 90, 150]]) if (does(n)) { put(x, z, d); hold(); await t.skip(STRIDE > 1 ? 6 : n === 'water' ? 130 : 20); hold('f'); await t.skip(STRIDE > 1 ? 6 : 50); t.start(n); await t.run(len); await t.cut(); } }
if (place !== 'none') process.exit();
