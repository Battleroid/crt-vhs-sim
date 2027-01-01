// Puts the recordings in order: joins them into build/screen.mp4 and build/sound.wav, and writes build/film.txt, which says what stands over the picture and when.
// node edit.mjs [folder with the recordings]   FAST=1: only what is there, at the small size of a first look
import { readFileSync, writeFileSync, existsSync } from 'node:fs'; import { execFileSync, spawnSync } from 'node:child_process'; import { SHOTS, SIGNS } from './shots.mjs';
const V = 'A:/Projects/crt-video/', T = process.argv[2] ?? V + 'takes/', FPS = 60, PAUSE = 800;
const ff = (...a) => execFileSync('ffmpeg', ['-v', 'error', '-y', ...a], { maxBuffer: 4e9 }), out = [], parts = [], inputs = [], filters = []; let at = 0; const cues = [], start = {};
const pcm = (f) => { const b = ff('-i', f, '-ac', '2', '-ar', '48000', '-f', 'f32le', '-'); return new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + b.length)); };
for (const s of SHOTS) {
  const file = T + (s.take ?? s.name); if (!existsSync(file + '.json')) { console.error('missing', s.name); continue; } const j = JSON.parse(readFileSync(file + '.json')), from = s.from ?? 0, n = Math.min(s.n ?? 1e9, j.n - from), wide = j.w / j.h > 1.5; start[s.name] = at; if (at) out.push(['cut', at]);
  const i = inputs.length; inputs.push('-i', file + '.mp4'); filters.push(`[${i / 2}:v]trim=start_frame=${from}:end_frame=${from + n},setpts=PTS-STARTPTS,${wide ? 'scale=1920:1080' : 'scale=1440:1080,pad=1920:1080:480:0:color=0x0c0d0f'},setsar=1,fps=60[v${i / 2}]`);
  // Sound: this recording's own, or another's.
  const S = s.sound === null ? null : pcm(s.sound ? (existsSync(s.sound) ? s.sound : T + s.sound + '.wav') : file + '.wav'), off = (s.sound ? s.soundFrom ?? 0 : from) * PAUSE, p = new Float32Array(n * PAUSE * 2); if (S) p.set(S.subarray(off * 2, Math.min(S.length, (off + n * PAUSE) * 2))); parts.push({ name: s.name, p, gain: s.gain ?? 0 });
  // Words.
  const say = s.say ?? []; say.forEach(([f, text], k) => { const to = at + Math.min(n, say[k + 1]?.[0] ?? n); text.split('|').forEach((q, r, all) => { if (q) out.push(['line', at + f, to, all.length - 1 - r, q]); }); });
  const notes = j.notes.map(([f, k, t]) => [f - from, k, t]).filter(([f]) => f >= 0 && f < n);
  for (const [f, k, t] of notes) { if (k === 'key') { out.push(['key', at + f, t]); cues.push([at + f, 'key']); } if (k === 'type') cues.push([at + f, t === 'enter' ? 'enter' : 'type']); if (k === 'down') cues.push([at + f, 'down']); }
  if (s.names !== undefined) { const q = notes.filter(([, k]) => k === 'say'); q.forEach(([f, , t], k) => out.push(['line', at + f, at + (q[k + 1]?.[0] ?? n), s.names, t])); }
  if (s.hand) { const downs = notes.filter(([, k]) => k === 'down').map(([f]) => f); for (let f = 0; f < Math.min(n, s.hand); f++) { const [x, y, h] = j.track[f + from], d = downs.filter((q) => q <= f).at(-1); out.push(['hand', at + f, +(x / 2).toFixed(2), +(y / 2).toFixed(2), h, d === undefined ? 1 : Math.min(1, (f - d) / 24)]); } }
  if (s.dial) for (let f = 0; f < n; f++) { const d = s.dial(f, notes); if (d) out.push(['dial', at + f, ...d]); }
  console.log(s.name.padEnd(9), (at / FPS).toFixed(2), 'to', ((at + n) / FPS).toFixed(2)); at += n;
}
for (const [shot, f, n, x, y, pt, text] of SIGNS) if (start[shot] !== undefined) out.push(['sign', start[shot] + f, Math.min(at, start[shot] + f + n), x, y, pt, text]); for (const [f, k] of cues) out.push(['cue', f, k]);
out.push(['end', at]); writeFileSync(V + 'build/film.txt', out.map((r) => r.join('\t')).join('\n') + '\n'); console.log('film', (at / FPS).toFixed(2), 's');
// The sound is the song and the few things the TV does by itself: film/song.py makes it from where the shots start.
writeFileSync(V + 'build/starts.json', JSON.stringify({ end: at, start })); execFileSync('python', [V + 'film/song.py'], { stdio: 'inherit' });
if (!process.env.NO_VIDEO) ff(...inputs, '-filter_complex', `${filters.join(';')};${filters.map((_, i) => `[v${i}]`).join('')}concat=n=${filters.length}:v=1[o]`, '-map', '[o]', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '12', '-g', '12', '-bf', '0', '-r', '60', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv', V + 'build/screen.mp4');
