// Builds everything: node make.mjs [check|test|look]  (look: the crt-look program, into build/)
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { homedir } from 'node:os';
process.chdir(import.meta.dirname);
const HERE = 'A:/tmp/blood-0.0.23/bin/blood.exe', BLOOD = process.env.BLOOD ?? (existsSync(HERE) ? HERE : 'blood');
try { execFileSync(BLOOD, ['--version'], { stdio: 'ignore' }); } catch (e) { if (e.code === 'ENOENT') { console.error('Blood 0.0.23 was not found. Set BLOOD to its program.'); process.exit(1); } }
const env = { ...process.env, BLOOD_CC: process.env.BLOOD_CC ?? 'C:/Program Files/LLVM/bin/clang.exe', BLOOD_WASM_LD: process.env.BLOOD_WASM_LD ?? `${homedir().replaceAll('\\', '/')}/emsdk/upstream/bin/wasm-ld.exe` };
const run = (...a) => { try { execFileSync(BLOOD, a, { env, stdio: 'inherit' }); } catch (e) { process.exit(e.status || 1); } };
mkdirSync('build', { recursive: true });

// Each parameter table is one text file. Blood gets names for the places in it, the page gets the labels and ranges.
const f = (v) => (Number.isInteger(v) ? `${v}.0` : `${v}`);
const put = (p, s) => { if (!existsSync(p) || readFileSync(p, 'utf8') !== s) writeFileSync(p, s); };
for (const [dir, ns, page] of [['sim', 'sim.p', 'params'], ['cam', 'cam.p', 'cam']]) {
  const list = readFileSync(`${dir}/params.txt`, 'utf8').split(/\r?\n/).filter((l) => l && !l.startsWith('#')).map((l) => { const [key, group, label, unit, lo, hi, def, choices] = l.split('|'); return { key, group, label, unit, lo: +lo, hi: +hi, def: +def, choices: choices?.split(',') }; });
  put(`${dir}/params_gen.blood`, `namespace ${ns}\n// Written by make.mjs from params.txt.\n${list.map((p, i) => `pub const ${p.key.toUpperCase()}: u64 = ${i}`).join('\n')}\npub const COUNT: u64 = ${list.length}\npub fn defaults() -> Vec<f64> {\n    [${list.map((p) => f(p.def)).join(', ')}]\n}\n`);
  put(`web/${page}.json`, JSON.stringify(list));
  if (dir === 'sim') put('look/keys_gen.blood', `namespace look.keys\n// Written by make.mjs from params.txt: the names a look gives the bench's settings, in sim.p's order.\npub const KEYS: [str; ${list.length}] = [${list.map((p) => `"${p.key}"`).join(', ')}]\n`);
}

const what = process.argv[2];
if (what === 'test') run('test');
else if (what === 'look') run('build', 'look.main', '--release', '-o', `build/crt-look${process.platform === 'win32' ? '.exe' : ''}`);
else { run('check'); if (what !== 'check') for (const n of ['sim', 'term', 'cam']) run('build', `${n}.api`, '--target', 'wasm32-unknown-unknown', '--emit', 'cdylib', '-o', `web/${n}.wasm`); }
