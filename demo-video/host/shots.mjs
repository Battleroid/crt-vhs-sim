// The shots of the bench: node shots.mjs name
process.env.ASK = '?all&tape=10&detail=' + (process.env.DETAIL ?? { open: 3840, display: 960, drum: 960 }[process.argv[2]] ?? 2240);
const { Take, H, ease, clamp, mix, STRIDE } = await import('./take.mjs');
const BAR = 100.7, bars = (n) => Math.round(n * BAR);
/** Winds the tape so that the next frame kept is at the start of a bar of its tune. */
const wind = async (t, b, lead = 12) => { const { g } = t.a, n = STRIDE > 1 ? 3 : lead, x = g.look()[0]; g.sim.x.cv_seek(g.h, x + 2 * Math.round((Math.max(1, b * BAR - n) - x) / 2)); await t.skip(n); };
const part = (t, a, b) => ease(clamp((t - a) / (b - a))), TV = [-.27, .3, 0];
/** The view at a time, from a list of [time, view]. */
const path = (keys, u) => { let i = 0; while (i < keys.length - 2 && u > keys[i + 1][0]) i++; const [a, p] = keys[i], [b, q] = keys[i + 1], k = ease(clamp((u - a) / (b - a))); return [mix(p[0], q[0], k), mix(p[1], q[1], k), mix(p[2], q[2], k), Math.exp(mix(Math.log(p[3]), Math.log(q[3]), k))]; };
const close = (d = .78, yaw = 0, pitch = 0, dx = 0, dy = 0) => [[TV[0] + dx, TV[1] + dy, 0], yaw, pitch, d];
export const S = {
  /** The bench, and in to the phosphor. */
  async open(t) { const { a } = t; const K = [[0, [[.02, .2, 0], .42, .2, 2.0]], [.44, [[-.05, .2, 0], .2, .15, 1.72]], [.72, close(.74)], [1, close(.045, .03, .02, .03, .03)]]; t.look(K[0][1]); await wind(t, 0, 4); t.start(process.env.AS); await t.run(bars(4), (u) => t.look(path(K, u))); },
  /** Wear, then tracking. */
  async wear(t) {
    const { a } = t, V = close(.74), W = { tape_noise: -36, debris: 34, debris_h: 2.2, tape_heat: 18, head_wear: .07, crease: 1.4, crease_pos: 8, stretch: 260, reel_drag: 30, drum_err: .5 }, C = Object.fromEntries(Object.keys(W).map((k) => [k, a.get(k)])); t.look(V); await wind(t, 1); t.start();
    await t.run(bars(4), (u, i) => { t.look(close(.74 - .03 * u)); const w = clamp((i - 40) / 130), r = clamp((i - 205) / 25), k = Math.max(0, w - r); for (const q in W) a.put(q, mix(q === 'tape_noise' && i >= 205 ? -42 : C[q], W[q], k), true); /* an ordinary tape: on the best one, tracking hardly shows */ const s = i < 245 ? 0 : i < 330 ? ease((i - 245) / 85) : i < 375 ? 1 : 1 - ease(clamp((i - 375) / 35)); a.put('tracking', 50 * s, true); t.note('v', `${a.get('tape_noise').toFixed(0)} ${a.get('tracking').toFixed(0)}`); });
  },
  /** A magnet on the glass, and the coil that cures it. */
  async magnet(t) {
    const { a } = t, { sc } = a, V = [[-.24, .215, 0], .1, .08, 1.02]; a.put('magnet', 2.5); sc.place.magnet_bar = [-.45, 0, .2, .2]; t.look(V); await wind(t, 1); let p = t.at(sc.place.magnet_bar); [t.x, t.y] = [p[0] + 240, p[1] + 50]; t.start(); await t.to(p[0], p[1] - 4, 26); t.down(); await t.run(3);
    const on = (x, y) => t.at([TV[0] + x, TV[1] + y, .03]); await t.to(...on(.02, .03), 46); await t.to(...on(.1, .05), 40); await t.to(...on(.09, -.05), 34); await t.run(18); const q = t.at([-.47, 0, .22]); await t.to(...q, 40); t.up(); await t.run(34); t.note('key', 'D'); a.g.sim.x.cv_degauss(a.g.h); await t.run(111);
  },
  /** A call comes in by the set. */
  async phone(t) { const { a } = t, { sc } = a; const K = [[0, [[-.16, .2, .05], .2, .17, .95]], [1, [[-.18, .2, .05], .1, .15, .88]]]; sc.place.phone_gsm = [TV[0] + .14, 0, .1, .1]; t.look(K[0][1]); await wind(t, 1); t.start(); await t.run(bars(2.5), (u, i) => { t.look(path(K, u)); if (i === 20 || (STRIDE > 1 && i === 24)) { a.phone(); t.note('call'); } }); },
  /** All seven tubes, one after the other. */
  async tubes(t) {
    const { a } = t, { sc } = a, each = bars(.5); t.start(process.env.AS); for (const [i, k] of [0, 1, 2, 3, 4, 5, 6].entries()) { a.put('tube', k); if (k === 6) a.put('phosphor', 2); await sc.setTube(k); for (const [q, v] of Object.entries({ vcr_link: 1, tv_comb: 2 })) a.put(q, v, true); const on = t.on; t.on = false; t.look([[sc.tvPos[0], sc.tvPos[1], 0], 0, 0, sc.tubeInfo.screen[1] * 2.5]); await wind(t, 4 + (i % 2) * .5 - (i > 1 && i < 4 ? 3 : i > 3 ? 2 : 0), 24); t.on = on; t.note('say', H.win.document.querySelector ? a.g.sim.params[a.g.sim.at.tube].choices[k] : ''); await t.run(k === 6 ? bars(4) - 6 * each : each, (u) => t.look([[sc.tvPos[0], sc.tvPos[1], 0], .1 - .2 * u, .03, sc.tubeInfo.screen[1] * 2.5])); }
  },
  /** Cases off, and everything apart. */
  async apart(t) { const { a } = t; const K = [[0, [[.0, .2, 0], .3, .2, 1.7]], [.35, [[.0, .22, 0], .05, .2, 1.7]], [1, [[-.06, .25, -.1], -.88, .26, 1.9]]]; for (const [k, v] of [['room', 150], ['exposure', 1]]) a.put(k, v, true); t.look(K[0][1]); await wind(t, 1); t.start(); await t.run(bars(4), (u, i) => { t.look(path(K, u)); if (i === 24) { a.cases(true); t.note('key', 'O'); } if (i >= 96 && !a.sc.apart) { a.sc.apart = 1; t.note('key', 'X'); } }); },
  /** The tape's way round the drum. */
  async drum(t) { const { a } = t; a.sc.open = a.sc.openTo = 1; a.put('room', 150, true); const K = [[0, [[.3, .05, 0], .5, .8, .62]], [1, [[.29, .05, 0], -.1, .95, .45]]]; t.look(K[0][1]); await wind(t, 1); t.lite(); t.start(); await t.run(bars(1.5), (u) => t.look(path(K, u))); },
  /** Time slowed down until the beam shows. */
  async beam(t) { const { a } = t; t.look(close(.74)); await wind(t, 1); t.start(); await t.run(40); t.note('slow'); a.setSlow(.006); await t.run(bars(2) - 40, (u) => t.look(path([[0, close(.74)], [1, close(.55, .12, .05)]], u))); },
  /** The deck's display. */
  async display(t) { const { a } = t; a.put('vfd_clock', 1, true); const K = [[0, [[.42, .061, .19], .25, .12, .34]], [1, [[.44, .061, .19], -.1, .06, .22]]]; t.look(K[0][1]); await wind(t, 2); t.lite(); t.start(); await t.run(bars(2), (u) => t.look(path(K, u))); },
  /** The toy computer. */
  async toy(t) {
    const { a } = t; await a.setup('Computer terminal'); H.win.document.querySelector('#keys').focus(); const toy = a.toy(); for (let i = 0; i < 110; i++) toy.step(1 / 30, true); toy.type('clear'); toy.key({ key: 'Enter' }); for (let i = 0; i < 60; i++) toy.step(1 / 30, true);
    const d = a.sc.tubeInfo.screen[1] * 2.05, c = [a.sc.tvPos[0], a.sc.tvPos[1], 0]; t.look([c, .16, .04, d]); await t.skip(STRIDE > 1 ? 8 : 40); t.start(); const words = 'color amber\n\0\0\0\0\0cowsay it is 1983 in here\n'; let k = 0;
    await t.run(bars(3), (u, i) => { t.look([mix(c, [c[0] - .03, c[1] + .025, 0], ease(u)), .16 - .26 * u, .04, d * (1 - .22 * ease(u))]); while (k < words.length && i >= 16 + k * 3.6) { const q = words[k++]; if (q === '\0') continue; q === '\n' ? toy.key({ key: 'Enter' }) : toy.type(q); t.note('type', q === '\n' ? 'enter' : ''); } });
  },
  /** A video of one's own, off the tape, on the set of 1965. Then a copy of a copy of it. */
  async own(t) {
    const { a } = t, P = H.win.document, W = async () => { a.put('tube', 3); await a.sc.setTube(3); for (const [q, v] of Object.entries({ vcr_link: 1, tv_comb: 2 })) a.put(q, v, true); a.put('vcr_link', 0, true); }; if (!H.has('own')) { a.crop.fill = true; await a.openFile(new File([H.video.bytes], 'television.mp4', { type: 'video/mp4' })); console.log('taped', P.querySelector('#say').textContent, a.media()?.end, H.clock() - t.t0 | 0); a.crop.fill = true; await H.save('own'); await a.copyTape(3); console.log('copied', H.clock() - t.t0 | 0); await H.save('copy'); process.exit(); }
    for (const n of ['own', 'copy']) { await H.load(n); H.own(n); await W(); a.g.deck(1); const c = () => [a.sc.tvPos[0], a.sc.tvPos[1], 0], d = a.sc.tubeInfo.screen[1] * 2.3; t.look([c(), 0, 0, d]); const x = a.g.look()[0], from = 8; a.g.sim.x.cv_seek(a.g.h, x + 2 * Math.round((from - x) / 2)); await t.skip(STRIDE > 1 ? 4 : 30); t.start(n === 'own' ? 'own' : 'copy'); const L = bars(2); await t.run(L, (u) => t.look([c(), .12 - .2 * u, .03, d * (1 - .06 * u)])); await t.cut(); } process.exit();
  },
  /** The set is switched off. */
  async off(t) { const { a } = t; const K = [[0, close(.86, .05, .03)], [1, [[-.08, .22, 0], .24, .16, 1.75]]]; t.look(K[0][1]); await wind(t, 2); t.start(); await t.run(bars(3), (u, i) => { t.look(path(K, u)); if (i >= bars(1.5) && a.get('power')) { a.put('power', 0); t.note('power'); } }); },
};
const [name] = process.argv.slice(2); if (name) { const t = await Take.make(name); await S[name](t); await t.end(); }
