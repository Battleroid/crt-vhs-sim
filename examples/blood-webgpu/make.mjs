// Builds the game: node examples/blood-webgpu/make.mjs
import { execFileSync } from 'node:child_process';
const BLOOD = process.env.BLOOD ?? 'blood';
for (const a of [['check'], ['build', 'game.api', '--target', 'wasm32-unknown-unknown', '--emit', 'cdylib', '-o', 'game.wasm']]) try { execFileSync(BLOOD, a, { cwd: import.meta.dirname, stdio: 'inherit' }); } catch (e) { if (e.code === 'ENOENT') console.error('Blood 0.0.29 was not found. Set BLOOD to its program.'); process.exit(1); }
