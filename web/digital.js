// The digital camcorder in the hand: what its recorder is told each field, what it writes on its screen, and its tape played back afterwards.
import { Dv } from './dv.js';
const SETTINGS = ['dv_lp', 'dv_snr', 'dv_track', 'dv_clog_a', 'dv_clog_b', 'dv_dust', 'dv_dust_h', 'dv_dust_r', 'dv_fix', 'dv_hide', 'fx_pic', 'fx_dig', 'fx_amt', 'fx_fade', 'lcd_w', 'lcd_h', 'lcd_lag', 'lcd_light', 'lcd_leak'];
const PICTURE = ['', 'NEG', 'SEPIA', 'B&W', 'SOLARIZE', 'SLIM', 'STRETCH', 'PASTEL', 'MOSAIC'], EFFECT = ['', 'STILL', 'FLASH', 'LUMI', 'TRAIL', 'OLD MOVIE'], SLOW = ['', '1/30', '1/15', '1/8'];
const two = (n) => String(Math.floor(n)).padStart(2, '0');
/** NTSC counts 30 to a second where there are 29.97, and leaves out two numbers a minute, but not in the tenth, to stay with the clock. */
export function timecode(n, pal) { let f = 25; if (!pal) { f = 30; const d = Math.floor(n / 17982), m = n % 17982; n += 18 * d + (m > 1 ? 2 * Math.floor((m - 2) / 1798) : 0); } return [n / f / 3600, (n / f / 60) % 60, (n / f) % 60, n % f].map(two).join(':').replace(/^0/, ''); }

/** How likely a byte is to be read wrong, `up` um off the tape. The same as in wgsl/dv.wgsl. */
export function risk(up, s) { const w = s.dv_lp ? 6.7 : 10, a = 10 ** (s.dv_snr / 20) * Math.exp(-2 * Math.PI * up / .97) * Math.sqrt(w / 10) * Math.max(1 - Math.abs(s.dv_track) / w, 0) * .5; return Math.min(4 * Math.exp(-.717 * a - .416 * a * a), .996); }
/** Which of a frame's tracks lose their sound. Its part of a track is 14 sync blocks, and five of them can be mended. `lift` is 512 values over the frame. */
export function silent(lift, s, tracks) {
  return Array.from({ length: 12 }, (_, t) => { if (t >= tracks) return 0; let lost = 0; for (let b = 0; b < 14; b++) { const at = (t + (4625 + 750 * (b + 2)) / 134975 * .9675) / tracks * 512, up = lift[Math.min(511, at | 0)] + 2 * (t & 1 ? s.dv_clog_b : s.dv_clog_a), p = risk(up, s); let q = 0, c = (1 - p) ** 85; for (let k = 0; k < 5; k++) { q += c; c *= (85 - k) / (k + 1) * p / (1 - p); } if (Math.random() > (s.dv_fix ? q : (1 - p) ** 85)) lost++; } return lost > (s.dv_fix ? 5 : 0) ? 1 : 0; });
}

export class Digital {
  static async open(b) { const d = new Digital(); Object.assign(d, { b, zoomed: 0, dig: 1, level: 0, fadeTo: 0, takes: 0, was: -1, lift: new Float32Array(512), tag: '' }); d.dv = await Dv.open(b.g, Math.round(b.g.tracks / 2)); return d; }
  get set() { return Object.fromEntries(SETTINGS.map((k) => [k, this.b.get(k)])); }
  shape(pal, cam) { this.pal = pal; this.dv.shape(pal ? 576 : 480, cam); }
  fade() { this.fadeTo = this.fadeTo ? 0 : 1; }
  take() { this.takes = 2; }
  /** One field out on a walk. `u`: the camera's numbers. `shown`: as in walk.js. */
  field(u, knots, L, shown) {
    const { b, dv } = this, s = this.set, dead = L?.[11] > 0, lift = new Float32Array(256), hz = this.pal ? 50 : 59.94, fl = u[3]; for (let i = 0; i < 256; i++) lift[i] = knots[2 * i + 1]; this.lift.set(lift, fl ? 0 : 256);
    if (s.fx_dig !== this.was) { this.was = s.fx_dig; this.takes = 2; } const n = dv.fields; let take = false; if (s.fx_dig === 2 || s.fx_dig === 5) { const every = s.fx_dig === 5 ? 4 : 2 * Math.round(2 + s.fx_amt * .28); take = n % every < 2; } else if (this.takes > 0) { take = true; this.takes--; }
    this.level += Math.max(-1, Math.min(1, (this.fadeTo - this.level) * 1e6)) / hz / b.get('fx_time'); this.level = Math.max(0, Math.min(1, this.level)); if (L && Math.abs((L[32] ?? 0) + (L[31] ?? 1) - this.dig) > 1e-4) { this.dig = (L[32] ?? 0) + (L[31] ?? 1); this.zoomed = n; }
    if (n % 6 === 0) this.signs(L, shown, dead); const tape = shown === 0 || shown === 2;
    dv.field({ camera: true, fl, lift, set: s, zoom: u[224], shift: [u[225], u[226]], take, fade: this.level, record: !dead, watch: tape, source: dead || (tape && !dv.count) ? 0 : tape ? 2 : 1, label: shown !== 4 && !!b.get('cam_date'), screen: shown === 4, dead });
    if (!fl) this.lost = tape ? silent(this.lift, s, dv.tracks) : Array(12).fill(0); return this.pic;
  }
  /** One field of the tape, played back at the bench. */
  play(L) {
    const { dv } = this, n = Math.min(dv.count, dv.frames), s = { ...this.set, fx_pic: 0, fx_dig: 0 }; if (!n) return; const first = dv.count > dv.frames ? dv.at + 1 : 0; this.head = (this.head ?? 0) + 1; if (this.head >= 2 * n - 2) this.head = 0; const frame = (first + (this.head >> 1)) % dv.frames;
    if (this.head % 6 === 0) this.signs(null, 0, false, dv.count - n + (this.head >> 1)); dv.field({ set: s, play: this.head % 2 === 0 ? frame : -1, source: 2, label: !!this.b.get('cam_date') }); if (this.head % 2 === 0) this.lost = silent(new Float32Array(512), s, dv.tracks);
  }
  /** Writes on the picture: all its signs on the camera's own screen, or the date and time code that a player can show over a tape. */
  signs(L, shown, dead, at = this.dv.count) {
    const { b, dv } = this, own = shown === 4, g = (k) => b.get(k), tc = timecode(at, this.pal), date = b.stampText(), out = []; const put = (t, x, y, al = 'left', c = '#f4f4f4') => out.push([t, x, y, al, c]);
    if (!own) { if (g('cam_date')) { put(tc, 672, 46, 'right'); put(date[0], 48, 408); put(date[1], 48, 438); } }
    else if (!dead && g('lcd_info')) {
      const watts = g('cam_watts') + 1, min = Math.max(0, g('bat_charge') / 100 * 1.4 * (L?.[8] ?? 6) / watts * 60), blink = dv.fields % 60 < 34, used = dv.count / (this.pal ? 25 : 29.97) / 60, clean = Math.max(risk(2 * g('dv_clog_a'), this.set), risk(2 * g('dv_clog_b'), this.set)) > .02;
      if (min > 5 || blink) put(`${Math.round(min)}min`, 78, 46); put(g('dv_lp') ? 'LP' : 'SP', 344, 46); put('REC', 440, 46, 'right', '#ff5a48'); put(tc.slice(0, -3), 672, 46, 'right'); put(`${Math.max(0, Math.round((g('dv_lp') ? 90 : 60) - used))}min`, 672, 78, 'right'); put(g('dv_sound') ? '12bit' : '16bit', 672, 438, 'right');
      const left = [g('night') ? (g('night_slow') ? 'SUPER NIGHT' : 'NIGHT') : '', PICTURE[g('fx_pic')], EFFECT[g('fx_dig')], SLOW[g('ccd_slow')], g('af_mode') ? 'MF' : '', g('steady') ? '((•))' : '', this.fadeTo || this.level > 0 ? 'FADER' : ''].filter(Boolean); left.forEach((t, i) => put(t, 48, 408 - i * 32)); if (g('cam_date')) { put(date[1], 48, 438); } if (clean && blink) put('CLEAN THE HEADS', 360, 240, 'center', '#ffd23f');
    }
    const bar = own && !!L && !dead && g('lcd_info') && dv.fields - this.zoomed < 120, tag = JSON.stringify([out, bar && L?.slice(31), own && L?.[9] | 0]); if (tag === this.tag) return; this.tag = tag;
    dv.write((x) => {
      x.font = '700 26px "Consolas", "DejaVu Sans Mono", monospace'; x.lineJoin = 'round'; x.lineWidth = 5; x.strokeStyle = '#101010'; for (const [t, px, py, al, c] of out) { x.textAlign = al; x.strokeText(t, px, py); x.fillStyle = c; x.fillText(t, px, py); }
      if (own && out.length) { x.lineWidth = 2; x.strokeStyle = '#f4f4f4'; x.strokeRect(48, 29, 22, 14); x.fillStyle = '#f4f4f4'; x.fillRect(70, 33, 3, 6); x.fillRect(50, 31, 18 * Math.min(1, (L?.[9] ?? 100) / 100), 10); }
      if (bar) { const d = L[31] ?? 1, w = Math.max(0, Math.min(1, L[32] ?? 0)), most = g('dig_zoom'); x.fillStyle = '#f4f4f4'; x.textAlign = 'center'; x.strokeStyle = '#f4f4f4'; x.lineWidth = 2; const X = 230, W = most > 1 ? 150 : 260; x.fillText('W', X - 18, 86); x.fillText('T', X + 278, 86); x.strokeRect(X, 68, W, 14); if (most > 1) x.strokeRect(X + W, 68, 110, 14); const at = d > 1 ? X + W + 110 * Math.log(d) / Math.log(most) : X + W * w; x.fillRect(at - 3, 64, 6, 22); }
    });
  }
}
