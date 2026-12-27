// Saves a video as the TV shows it, and looks into the file: node tests/save.mjs   Needs ffmpeg.
import { execFileSync } from 'node:child_process'; import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'; import { browser } from './lib.mjs';
mkdirSync('build', { recursive: true }); const ff = (a, bin = 'ffmpeg') => execFileSync(bin, a, { maxBuffer: 1 << 29, stdio: ['ignore', 'pipe', 'ignore'] }); let bad = 0; const ok = (n, c, s = '') => { console.log(c ? 'ok  ' : 'FAIL', n, s); if (!c) bad++; };
// It flashes white and beeps at the start of every second.
const clip = (secs) => { const f = `build/flash${secs}.mp4`; ff(['-y', '-f', 'lavfi', '-i', `color=c=0x303030:s=640x480:r=30:d=${secs},drawbox=w=640:h=480:color=white:t=fill:enable='lt(mod(t,1),0.1)'`, '-f', 'lavfi', '-i', `aevalsrc='0.5*sin(2*PI*1000*t)*lt(mod(t,1),0.1)':s=48000:d=${secs}`, '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-c:a', 'aac', f]); return readFileSync(f).toString('base64'); };
const look = (f) => {
  const [v, a] = JSON.parse(ff(['-v', 'error', '-show_entries', 'stream=codec_name,width,height,r_frame_rate,nb_frames', '-of', 'json', f], 'ffprobe')).streams, fps = v.r_frame_rate.split('/').reduce((x, y) => x / y), p = ff(['-i', f, '-vf', 'scale=16:12,format=gray', '-f', 'rawvideo', '-']), l = []; for (let i = 0; i + 192 <= p.length; i += 192) l.push(p.subarray(i, i + 192).reduce((s, x) => s + x) / 192);
  const s = ff(['-i', f, '-ac', '1', '-ar', '48000', '-f', 'f32le', '-']), w = new Float32Array(s.buffer.slice(s.byteOffset, s.byteOffset + (s.length & ~3))), e = []; for (let i = 0; i + 480 <= w.length; i += 480) { let c = 0, d = 0; for (let k = 0; k < 480; k++) { const t = 2 * Math.PI * k / 48; c += w[i + k] * Math.cos(t); d += w[i + k] * Math.sin(t); } e.push(Math.hypot(c, d)); }
  const starts = (y, per) => { const m = (Math.max(...y) + Math.min(...y)) / 2; return y.map((x, i) => (x > m && !(y[i - 1] > m) ? i / per : -1)).filter((x) => x >= 0); }; return { v, a, fps, n: l.length, flashes: starts(l, fps), beeps: starts(e, 100) };
};
const one = async (query, secs, before, then) => {
  const b = await browser(`index.html?all${query}`); try {
    await b.ev(`(async()=>{const u=Uint8Array.from(atob('${clip(secs)}'),c=>c.charCodeAt(0));await app.openFile(new File([u],'clip.mp4',{type:'video/mp4'}));${before}})()`); await then(b, async (name) => {
      const size = await b.ev("(async()=>{globalThis.out=await app.saveVideo(false);return out?.size??document.querySelector('#say').textContent})()"); if (typeof size !== 'number') throw new Error(size); const parts = []; for (let i = 0; i < size; i += 3e6) parts.push(Buffer.from(await b.ev(`(async()=>{const a=new Uint8Array(await out.slice(${i},${i + 3e6}).arrayBuffer());let s='';for(let i=0;i<a.length;i+=30000)s+=String.fromCharCode(...a.subarray(i,i+30000));return btoa(s)})()`), 'base64')); writeFileSync(`build/${name}.mp4`, Buffer.concat(parts)); return look(`build/${name}.mp4`);
    }); ok('no faults', !(await b.ev('app.g.faults.length')) && !b.log.length, b.log.slice(0, 2).join(' '));
  } catch (e) { ok(`${query} ${secs}`, false, e.message); } finally { await b.close(); }
};
const sound = (what, r, secs, fps) => { ok(`${what}: every field is there`, Math.abs(r.n - secs * fps) < 2 && Math.abs(r.fps - fps) < .01, `${r.n} at ${r.fps.toFixed(2)}`); const near = (a) => a.length === secs && a.every((t, i) => Math.abs(t - i) < .08); ok(`${what}: picture and sound stay in step`, near(r.flashes) && near(r.beeps), `${r.flashes.map((x) => x.toFixed(2))} | ${r.beeps.map((x) => x.toFixed(2))}`); };
const jobs = [
  () => one('&tape=6', 8, 'await app.copyTape(1)', async (b, save) => { sound('a copied tape shorter than the video', await save('saved_long'), 8, 59.94); ok('the deck plays its tape again', (await b.ev('app.g.deckMode')) === 1 && (await b.ev('app.copies()')) === 1); }),
  () => one('', 4, "await app.setup('PAL tape and set')", async (b, save) => {
    sound('PAL', await save('saved_pal'), 4, 50); await b.ev("app.setup('New tape, good cable')"); await b.ev('app.g.deck(0)'); sound('no tape', await save('saved_straight'), 4, 59.94);
    const r = await b.ev("(async()=>{const p=app.saveVideo(false);await new Promise(r=>setTimeout(r,2500));app.saveVideo();return [await p,document.querySelector('#say').textContent]})()"); ok('it stops when told to', r[0] === null && /Stopped/.test(r[1]), r[1]); ok('and the button is back', await b.ev("[...document.querySelectorAll('.framing button')].some(b=>b.textContent==='Save it as a new video')"));
  }),
  () => one('', 3, "await app.setup('New tape, good cable');app.put('a_volume',0)", async (b, save) => { // with the volume at nothing, what is left is the room: the deck, and the TV's own whine above 15 kHz
    const low = (n) => { const s = ff(['-i', `build/${n}.mp4`, '-af', 'lowpass=f=4000,lowpass=f=4000', '-ac', '1', '-f', 'f32le', '-']), w = new Float32Array(s.buffer.slice(s.byteOffset, s.byteOffset + (s.length & ~3))); return Math.sqrt(w.reduce((q, v) => q + v * v, 0) / w.length); }; await save('saved_loud'); const on = low('saved_loud'); await b.ev("app.put('a_deck',0)"); await save('saved_hush'); const off = low('saved_hush'); ok('with the deck noise off, a saved video has none', on > 1e-3 && off < on * .2, `${on.toExponential(1)} and ${off.toExponential(1)}`);
  }),
]; await Promise.all(jobs.slice(0, 2).map((f) => f())); await jobs[2](); process.exit(bad ? 1 : 0);
