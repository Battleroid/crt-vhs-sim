// Measures the model against what the real things do. node tests/measure.mjs
import { browser } from './lib.mjs'; const b = await browser(); let bad = 0; const say = (ok, what, got) => { if (!ok) bad++; console.log(ok ? 'ok  ' : 'FAIL', what, '|', got); };
const run = (s) => b.ev(`(async()=>{${s}})()`);
try {
  if (b.up !== 'ok') throw new Error(b.up);
  const bars = await run(`await go(40); const o=[]; const c=[await line(54,100),await line(55,100),await line(56,100)]; for(let i=0;i<7;i++) o.push(c.map(a=>stat(part(a,(i+.5)/7))[0])); return o`);
  const want = [[1, 1, 1], [1, 1, 0], [0, 1, 1], [0, 1, 0], [1, 0, 1], [1, 0, 0], [0, 0, 1]].map((r) => r.map((v) => v * .75)); const err = Math.max(...bars.flatMap((r, i) => r.map((v, j) => Math.abs(v - want[i][j])))); say(err < .05, 'color bars through NTSC, no deck: worst channel error under 5%', err.toFixed(3));
  const mb = async (ch) => run(`const a=await ${ch===39?"pline":"line"}(${ch},100),o=[]; for(let k=0;k<6;k++){const u=.12+.88*(k+.45)/6; o.push(+(stat(part(a,u,.045))[1]*1.41421/.231).toFixed(3))} return o`);
  await run(`g.set('pattern',1); await go(20)`); console.log('     multiburst at line in  ', (await mb(15)).join(' '), '(0.5 1 2 3 3.58 4.2 MHz)');
  await run(`await rec(260); await play(60)`); const sp = await mb(39); say(sp[1] > .8 && sp[2] > .55 && sp[3] < .75 && sp[5] < .3, 'VHS SP multiburst: flat to 1 MHz, going by 3, gone by 4.2', sp.join(' '));
  const snr = `const s=[]; for(let l=60;l<220;l+=8){const a=part(await pline(39,l),.5,.35); s.push(stat(a)[1])} return dB(.714/(s.reduce((x,y)=>x+y)/s.length))`;
  await run(`g.set('pattern',4); await rec(260); await play(60)`); const s1 = await run(snr); say(s1 > 36 && s1 < 50, 'VHS SP luma signal to noise, unweighted, 36 to 50 dB', s1);
  const e0 = await run('return env()'); await run(`g.set('tracking',58); await go(12)`); const e1 = await run('return env()'); const azl = 20 * Math.log10(e1 / e0); say(azl < -15, 'one track off: azimuth kills the carrier by 15 dB or more', azl.toFixed(1) + ' dB'); await run(`g.set('tracking',0); await go(20)`);
  for (const d of [.1, .3]) { await run(`g.set('head_wear',${.02 + d}); await go(8)`); const e = await run('return env()'), got = 20 * Math.log10(e / e0), wa = -54.6 * d / (5.8 / 4.4); say(Math.abs(got - wa) < 1.5, `Wallace spacing loss at ${d} um`, `${got.toFixed(1)} dB, theory ${wa.toFixed(1)}`); } await run(`g.set('head_wear',.02)`);
  await run(`g.set('head_gap',1.318); await go(8)`); const en = await run('return env()'); say(en / e0 < .2, 'a gap as long as the wave reads nothing (gap null at white)', (20 * Math.log10(en / e0)).toFixed(1) + ' dB'); await run(`g.set('head_gap',.3)`);
  await run(`await rec(260,{rec_speed:2}); await play(60)`); const s2 = await run(snr); say(s2 < s1, 'EP is noisier than SP', `${s2} against ${s1}`);
  await run(`g.deck(0);set({rec_speed:0,pattern:4}); await go(30)`); const kv = async () => run(`const l=await g.read('L',32768,64); return [l[21],l[22]]`); const w = await kv(); await run(`g.set('pattern',5); await go(60)`); const k = await kv(); say(k[0] > w[0] + .5, 'the anode sags under a white screen', `${w[0].toFixed(2)} kV at ${w[1].toFixed(2)} mA, ${k[0].toFixed(2)} kV at ${k[1].toFixed(3)} mA`);
  console.log('faults', await run('return g.faults'), 'ms', JSON.stringify(await run('return g.ms')));
} catch (e) { console.log(e.message, b.log.slice(-4)); bad++; } finally { await b.close(); } process.exit(bad ? 1 : 0);
