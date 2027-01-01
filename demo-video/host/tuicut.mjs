// Cuts the recording of crt-look's screen into the shots `tui` and `out`: node tuicut.mjs
import { execFileSync as sh } from 'node:child_process'; import { readFileSync, writeFileSync } from 'node:fs';
const V = 'A:/Projects/crt-video/', R = V + 'tuirec/', T = V + 'takes/', ff = (...a) => sh('ffmpeg', ['-v', 'error', '-y', ...a], { maxBuffer: 2e9 });
const small = ff('-i', R + 'raw.mp4', '-t', '4', '-vf', 'crop=960:240:0:0,scale=240:60:flags=area,format=gray', '-f', 'rawvideo', '-'), S = 14400, keys = readFileSync(R + 'keys.txt', 'utf8').trim().split('\n').map((l) => l.split(' ')).map(([t, k]) => [+t, k]);
let first = 1; while (first < small.length / S - 1) { let d = 0; for (let i = 0; i < S; i++) d += Math.abs(small[first * S + i] - small[(first - 1) * S + i]); if (d > 200) break; first++; } // the first letter shows up
const zero = first - 1, f = (ms) => zero + Math.round(ms * .06), render = f(keys.at(-1)[0]), A = [zero - 12, render + 14], B = [render + 120, render + 165], n1 = A[1] - A[0];
const enc = ['-r', '60', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '8', '-g', '12', '-bf', '0', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv'];
ff('-i', R + 'raw.mp4', '-vf', `select='between(n,${A[0]},${A[1] - 1})+between(n,${B[0]},${B[1] - 1})',setpts=N/60/TB,scale=out_color_matrix=bt709:out_range=tv`, ...enc, T + 'tui.mp4'); const n = n1 + B[1] - B[0];
writeFileSync(T + 'tui.json', JSON.stringify({ n, w: 1920, h: 1080, track: [], notes: keys.map(([t, k]) => [f(t) - A[0], 'type', k === 'Return' ? 'enter' : '']) }));
const O = +(process.env.LEN ?? 112), from = 1.2; ff('-ss', String(from), '-i', '/videos/television-crt.mp4', '-frames:v', String(O), '-vf', 'fps=60,scale=out_color_matrix=bt709:out_range=tv', '-an', ...enc, T + 'out.mp4'); ff('-ss', String(from), '-i', '/videos/television-crt.mp4', '-t', String(O / 60), '-ac', '2', '-ar', '48000', '-c:a', 'pcm_f32le', T + 'out.wav'); writeFileSync(T + 'out.json', JSON.stringify({ n: O, w: 1440, h: 1080, track: [], notes: [] }));
console.log('zero', zero, 'tui', n, 'out', O);
