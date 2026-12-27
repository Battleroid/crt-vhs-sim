// The toy computer (term/, in Blood): keys go in, a picture of its screen comes out for the encoder to send to the tube.
export const W = 704, H = 482, COLS = 64, ROWS = 24; const KEYS = { Enter: 13, Backspace: 8, Tab: 9, Escape: 27, ArrowUp: 128, ArrowDown: 129, ArrowLeft: 130, ArrowRight: 131 };
export class Toy {
  static async open() { const t = new Toy(), { instance } = await WebAssembly.instantiate(await (await fetch('term.wasm', { cache: 'no-cache' })).arrayBuffer(), {}); const x = t.x = instance.exports; x.__wasm_call_ctors?.(); t.h = x.tm_open(Math.random() * 1e6 >>> 0); t.p = x.blood_alloc(W * H * 4, 16) >>> 0; t.q = x.blood_alloc(COLS * ROWS, 16) >>> 0; t.age = 0; return t; }
  /** A key from the keyboard; true when the computer took it. */
  key(e) { if (e.ctrlKey && !e.altKey && !e.metaKey) { const c = { c: 3, u: 21, l: 12 }[e.key.toLowerCase()]; if (!c || (c === 3 && String(getSelection()))) return false; this.x.tm_key(this.h, c); return true; } if (e.metaKey || e.altKey || !(e.key in KEYS)) return false; this.x.tm_key(this.h, KEYS[e.key]); return true; }
  type(s) { for (const c of s) { const k = c === '\n' ? 13 : c.charCodeAt(0); if (k === 13 || (k > 31 && k < 127)) this.x.tm_key(this.h, k); } }
  /** Goes on by `dt` seconds. Gives what it wants of the terminal: 1 to 5 a phosphor, 10 degauss, 11 a beep. */
  step(dt, here) { this.age += dt; const now = new Date(), w = this.x.tm_step(this.h, dt, now / 1000 - now.getTimezoneOffset() * 60); this.x.tm_draw(this.h, here ? +(this.age % .53 < .3) : 1, this.p, W * H * 4); return w; }
  get pixels() { return new Uint8Array(this.x.memory.buffer, this.p, W * H * 4); }
  text() { this.x.tm_text(this.h, this.q, COLS * ROWS); const s = new TextDecoder().decode(new Uint8Array(this.x.memory.buffer, this.q, COLS * ROWS).slice()); return Array.from({ length: ROWS }, (_, i) => s.slice(i * COLS, (i + 1) * COLS).trimEnd()).join('\n').trimEnd(); }
}
