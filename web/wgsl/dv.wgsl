// A digital camcorder's recorder: the picture as numbers, its effects, DV compression, sync blocks on tape and off it again, and the screen on its side.
// The compression is SMPTE 314M's, bit for bit. Every fault in the picture is a sync block that the heads could not read.
@group(0) @binding(0) var<uniform> u: array<vec4f, 12>;
@group(0) @binding(1) var<storage, read> tab: array<u32>;
@group(0) @binding(2) var<storage, read_write> F: array<f32>;
@group(0) @binding(3) var<storage, read_write> S: array<u32>;
@group(0) @binding(4) var<storage, read_write> tape: array<u32>;
@group(0) @binding(5) var cam: texture_2d<f32>;
@group(0) @binding(6) var smp: sampler;
@group(0) @binding(7) var osd: texture_2d<f32>;
@group(0) @binding(8) var tv: texture_storage_2d<rgba16float, write>;
@group(0) @binding(9) var both: texture_storage_2d<rgba16float, write>;
// Where the tables start.
const WR = 0u; const RD = 32256u; const PL = 97792u; const WT = 101032u; const ZZ = 101160u; const SH = 101288u; const KN = 101376u;
// Where the pictures start in F: what the camera hands on (Y, Cb, Cr by turns), its memory for effects, the player's picture (Y, then Cr, then Cb), the numbers of each block, the dots of the screen.
const EE = 0u; const MEM = 1244160u; const DEC = 2488320u; const CR = 414720u; const CB = 518400u; const NUM = 3110400u; const DOT = 3732480u;
// And in S: each block's numbers before they are written, its kind, the frame's sync blocks as they go to tape, how each was read, and each track's count.
const CO = 0u; const KIND = 622080u; const OUT = 631800u; const READ = 664200u; const TRK = 665988u; const BK = 666000u;
const SLOT = 34240u; const AMP = 32400u; // words of tape for a frame; its sync blocks' strengths come after its 1620 macroblocks of 20 words
const PI = 3.14159265;

fn rows() -> u32 { return u32(u[0].x); }
fn pal() -> bool { return u[1].x > 0.5; }
fn tracks() -> u32 { return select(10u, 12u, pal()); }
fn pcg(v: u32) -> u32 { let s = v * 747796405u + 2891336453u; let w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u; return (w >> 22u) ^ w; }
fn u01(h: u32) -> f32 { return f32(h >> 8u) * (1.0 / 16777216.0); }

// ---------- The camera's own picture, as numbers ----------
fn ycc(c: vec3f) -> vec3f { let y = dot(c, vec3f(0.299, 0.587, 0.114)); return vec3f(16.0 + 219.0 * y, 128.0 + 126.4 * (c.b - y), 128.0 + 159.8 * (c.r - y)); }
fn rgb(v: vec3f) -> vec3f { let y = (v.x - 16.0) / 219.0; let b = (v.y - 128.0) / 126.4; let r = (v.z - 128.0) / 159.8; return vec3f(y + r, y - (0.114 * b + 0.299 * r) / 0.587, y + b); }
/// The camera at a place in the picture, from the lines of the field it is on. Four neighbors across, two lines down.
fn look(p: vec2f) -> vec3f {
  let W = i32(textureDimensions(cam).x); let H = i32(textureDimensions(cam).y) / 2; let fl = u[0].y; let x = p.x * f32(W) - 0.5; let y = (p.y * f32(H) * 2.0 - 0.5 - fl) * 0.5; let i = i32(floor(x)); let j = i32(floor(y)); let f = x - floor(x); let g = y - floor(y);
  let w = vec4f(f * (-0.5 + f * (1.0 - 0.5 * f)), 1.0 + f * f * (1.5 * f - 2.5), f * (0.5 + f * (2.0 - 1.5 * f)), f * f * (0.5 * f - 0.5)); var c = vec3f(0);
  for (var b = 0; b < 2; b++) { let h = select(1.0 - g, g, b == 1); if (h < 0.001) { continue; } for (var a = 0; a < 4; a++) { c += w[a] * h * textureLoad(cam, vec2i(clamp(i + a - 1, 0, W - 1), clamp(j + b, 0, H - 1) * 2), 0).rgb; } }
  return c;
}
@compute @workgroup_size(8, 8) fn grab(@builtin(global_invocation_id) id: vec3u) {
  let H = rows(); let fl = u32(u[0].y); let y = id.y * 2u + fl; if (id.x >= 720u || y >= H) { return; } var p = (vec2f(f32(id.x), f32(y)) + 0.5) / vec2f(720.0, f32(H));
  let fx = u32(u[3].x); let dg = u32(u[3].y); let am = u[3].z; let take = u[3].w > 0.5; let fade = u32(u[4].x); let lv = u[4].y; let old = dg == 5u;
  // Effects that move the picture about.
  if (fx == 5u) { p.y = 0.5 + (p.y - 0.5) * 0.75; } if (fx == 6u) { p.x = 0.5 + (p.x - 0.5) * 0.75; } var cell = select(0.0, 16.0, fx == 8u); if (fade == 2u && lv > 0.0) { cell = 2.0 + 62.0 * lv; } if (old) { p.y += (u[4].w - 0.5) * 0.008; }
  // Digital zoom and the electronic steady shot take a part of the picture and spread it.
  let part = 0.5 + (p - 0.5) * u[2].x + u[2].yz; var c = vec3f(0);
  if (cell > 0.0) { let q = cell / vec2f(720.0, f32(H)); let o = floor(p / q) * q; for (var i = 0u; i < 9u; i++) { c += look(clamp(0.5 + (o + q * (vec2f(f32(i % 3u), f32(i / 3u)) + 0.5) / 3.0 - 0.5) * u[2].x + u[2].yz, vec2f(0), vec2f(1))) / 9.0; } } else { c = look(part); }
  var v = ycc(c);
  // Effects that change its colors.
  if (fx == 1u) { v = vec3f(251.0 - v.x, 256.0 - v.yz); } if (fx == 2u || old) { v = vec3f(v.x, 112.0, 140.0); } if (fx == 3u) { v = vec3f(v.x, 128.0, 128.0); }
  if (fx == 4u) { v.x = 16.0 + floor(clamp((v.x - 16.0) / 219.0, 0.0, 0.999) * 4.0) / 3.0 * 219.0; } if (fx == 7u) { v = vec3f(clamp(125.0 + (floor((v.x - 16.0) / 28.0) * 28.0 + 30.0 - 125.0) * 1.35, 16.0, 240.0), 128.0 + (v.yz - 128.0) * 1.9); }
  // Effects made with its memory of an earlier picture.
  let m = MEM + (y * 720u + id.x) * 3u; let had = vec3f(F[m], F[m + 1u], F[m + 2u]); var keep = had;
  if (dg == 1u) { if (take) { keep = v; } v = mix(v, keep, am); } if (dg == 2u || old) { if (take) { keep = v; } v = keep; } if (dg == 3u) { if (take) { keep = v; } if (keep.x < 16.0 + 219.0 * (1.0 - am)) { v = keep; } } if (dg == 4u) { keep = mix(v, had, am * 0.97); v = keep; }
  F[m] = keep.x; F[m + 1u] = keep.y; F[m + 2u] = keep.z;
  if (old) { v.x = 16.0 + (v.x - 16.0) * (0.86 + 0.14 * u[4].w); let s = pcg(u32(u[4].z) / 6u); if (abs(f32(id.x) - 720.0 * u01(s)) < 1.0 && (s & 3u) == 0u) { v.x += 40.0; } if (abs(p.y - 0.5) > 0.375) { v = vec3f(16.0, 128.0, 128.0); } }
  if (fade == 1u || fade == 2u) { v = mix(v, vec3f(16.0, 128.0, 128.0), clamp(select(lv, lv * 2.0 - 1.0, fade == 2u), 0.0, 1.0)); } if (fade == 3u) { v = vec3f(v.x, mix(v.yz, vec2f(128.0), lv)); } if (fade == 4u) { let q = vec2u(id.x / 12u, y / 12u); let r = u01(pcg(q.y * 64u + q.x)); if (r < lv * 1.001) { v = vec3f(16.0, 128.0, 128.0); } }
  let o = EE + (y * 720u + id.x) * 3u; v = clamp(floor(v + 0.5), vec3f(1), vec3f(254)); F[o] = v.x; F[o + 1u] = v.y; F[o + 2u] = v.z;
}

// ---------- Into blocks ----------
struct Block { x: u32, y: u32, j: u32, square: bool }
fn block(b: u32) -> Block { let i = PL + (b / 6u) * 2u; let v = tab[i]; return Block(v & 65535u, v >> 16u, b % 6u, tab[i + 1u] == 1u); }
/// Where number a of a block lies: across and down in the brightness, or in the smaller pictures of the colors.
fn spot(q: Block, a: u32) -> vec2u {
  let i = a & 7u; let k = a >> 3u; if (q.j < 4u) { if (pal() || q.square) { return vec2u(q.x + (q.j & 1u) * 8u + i, q.y + (q.j >> 1u) * 8u + k); } return vec2u(q.x + q.j * 8u + i, q.y + k); }
  if (pal()) { return vec2u(q.x / 2u + i, q.y / 2u + k); } if (q.square) { return vec2u(q.x / 4u + (i & 3u), q.y + k + (i >> 2u) * 8u); } return vec2u(q.x / 4u + i, q.y + k);
}
fn ee(x: u32, y: u32, c: u32) -> f32 { return F[EE + (y * 720u + x) * 3u + c]; }
/// Color is kept for every fourth place across (NTSC), or for every second across and down, each field by itself (PAL).
fn tint(p: vec2u, c: u32) -> f32 {
  if (pal()) { let y = (p.y >> 1u) * 4u + (p.y & 1u); return 0.25 * (ee(p.x * 2u, y, c) + ee(p.x * 2u + 1u, y, c) + ee(p.x * 2u, y + 2u, c) + ee(p.x * 2u + 1u, y + 2u, c)); }
  let x = p.x * 4u; return 0.25 * (ee(x, p.y, c) + ee(x + 1u, p.y, c) + ee(x + 2u, p.y, c) + ee(x + 3u, p.y, c));
}
fn cs(k: u32, x: u32) -> f32 { return cos(PI * f32(k * (2u * x + 1u)) / 16.0) * select(0.5, 0.35355339, k == 0u); }
fn cs4(k: u32, z: u32) -> f32 { return cos(PI * f32(k * (2u * z + 1u)) / 8.0) * select(0.5, 0.35355339, k == 0u); }
var<private> bx: array<f32, 64>; var<private> by: array<f32, 64>;
@compute @workgroup_size(64) fn dct(@builtin(global_invocation_id) id: vec3u) {
  let b = id.x; if (b >= tracks() * 810u) { return; } let q = block(b); for (var a = 0u; a < 64u; a++) { let p = spot(q, a); var v = 0.0; if (q.j < 4u) { v = ee(p.x, p.y, 0u); } else { v = floor(tint(p, select(1u, 2u, q.j == 4u)) + 0.5); } bx[a] = v - 128.0; }
  // Where the two fields differ more than neighbors in one field do, something moved: then the block is taken as two.
  var d1 = 0.0; var d2 = 0.0; for (var a = 0u; a < 56u; a++) { d1 += abs(bx[a] - bx[a + 8u]); if (a < 48u) { d2 += abs(bx[a] - bx[a + 16u]); } } let two = d1 > d2 * 1.4 + 96.0;
  for (var x = 0u; x < 8u; x++) { for (var v = 0u; v < 8u; v++) { var s = 0.0; if (two) { let k = v & 3u; for (var z = 0u; z < 4u; z++) { let e = bx[z * 16u + x]; let o = bx[z * 16u + 8u + x]; s += select(e + o, e - o, v > 3u) * cs4(k, z); } } else { for (var y = 0u; y < 8u; y++) { s += bx[y * 8u + x] * cs(v, y); } } by[v * 8u + x] = s; } }
  let w = WT + select(0u, 64u, two); let zz = ZZ + select(0u, 64u, two); var most = 0;
  for (var i = 0u; i < 64u; i++) { let at = tab[zz + i]; var s = 0.0; for (var x = 0u; x < 8u; x++) { s += by[(at & 56u) + x] * cs(at & 7u, x); } var n = i32(round(s * bitcast<f32>(tab[w + at]))); if (i == 0u) { n = clamp(n, -255, 255); } else { n = clamp(n, -510, 510); most = max(most, abs(n)); } S[CO + b * 64u + i] = bitcast<u32>(n); }
  // How busy a block is decides how coarsely its numbers may be rounded. Color starts higher.
  let t = most / 12; var cl = u32(min(t, 3)); if (q.j == 4u) { cl = u32(min(t + 1, 3)); } if (q.j == 5u) { cl = u32(min(t + 2, 3)); } if (most > 255) { cl = 3u; }
  S[KIND + b] = select(0u, 1u, two) | (cl << 1u);
}

// ---------- Five macroblocks into five sync blocks ----------
var<workgroup> bits: array<u32, 1080>; var<workgroup> len: array<u32, 30>; var<workgroup> gone: array<u32, 30>; var<workgroup> at: array<u32, 30>; var<workgroup> end: array<u32, 30>; var<workgroup> o: array<u32, 101>;
var<workgroup> nz: array<i32, 1920>; var<workgroup> nn: array<u32, 30>; var<workgroup> kd: array<u32, 30>;
fn area(i: u32) -> u32 { return select(select(select(3u, 2u, i < 43u), 1u, i < 21u), 0u, i < 6u); }
fn shift(i: u32, q: u32, cl: u32) -> u32 { let add = array<u32, 4>(6u, 3u, 0u, 1u); return tab[SH + (q + add[cl]) * 4u + area(i)] + select(0u, 1u, cl == 3u); }
fn coarse(n: i32, i: u32, q: u32, cl: u32) -> u32 { let s = shift(i, q, cl); return min((u32(abs(n)) * 8u + (3u << s)) >> (3u + s), 255u); }
fn cost(m: u32, q: u32) -> u32 { var c = 0u; for (var b = m * 6u; b < m * 6u + 6u; b++) { var last = 0u; let cl = kd[b] >> 1u; for (var k = 0u; k < nn[b]; k++) { let e = nz[b * 64u + k]; let i = u32(e & 63); let a = coarse(e >> 6u, i, q, cl); if (a > 0u) { c += tab[WR + ((i - last - 1u) * 256u + a) * 2u + 1u]; last = i; } } c += 4u; } return c; }
fn putb(w0: u32, p: u32, v: u32, n: u32) { let k = p & 31u; let w = w0 + (p >> 5u); let l = v << (32u - n); bits[w] |= l >> k; if (k + n > 32u) { bits[w + 1u] |= l << (32u - k); } }
fn puto(p: u32, v: u32, n: u32) { let k = p & 31u; let w = p >> 5u; let l = v << (32u - n); o[w] |= l >> k; if (k + n > 32u) { o[w + 1u] |= l << (32u - k); } }
fn getb(w0: u32, p: u32, n: u32) -> u32 { let k = p & 31u; let w = w0 + (p >> 5u); var v = bits[w] << k; if (k + n > 32u) { v |= bits[w + 1u] >> (32u - k); } return v >> (32u - n); }
fn flow(b: u32, room: u32) { let n = min(len[b] - gone[b], end[room] - at[room]); var i = 0u; while (i < n) { let k = min(32u, n - i); puto(at[room] + i, getb(b * 36u, gone[b] + i, k), k); i += k; } gone[b] += n; at[room] += n; }
/// What did not fit in a block's own room goes where others left some.
fn spill(a: u32, b: u32) { var f = a; for (var k = a; k < b; k++) { while (gone[k] < len[k]) { while (f < b && at[f] >= end[f]) { f++; } if (f >= b) { return; } flow(k, f); } } }
fn rooms(s: u32) { var p = 0u; for (var m = 0u; m < 5u; m++) { p = m * 640u + 8u; for (var j = 0u; j < 6u; j++) { let b = m * 6u + j; let n = select(112u, 80u, j > 3u); at[b] = p + 12u * s; end[b] = p + n; p += n; } } }
@compute @workgroup_size(1) fn pack(@builtin(global_invocation_id) id: vec3u) {
  let g = id.x; if (g >= tracks() * 27u) { return; } for (var b = 0u; b < 30u; b++) { kd[b] = S[KIND + g * 30u + b]; var n = 0u; for (var i = 1u; i < 64u; i++) { let v = bitcast<i32>(S[CO + (g * 30u + b) * 64u + i]); if (v != 0) { nz[b * 64u + n] = v * 64 + i32(i); n++; } } nn[b] = n; }
  // The finest rounding that fits: the same for all five first, then finer for as many as there is room for.
  const ROOM = 2680u; var q = 15u; var sum = 0u; loop { sum = 0u; for (var m = 0u; m < 5u; m++) { sum += cost(m, q); } if (sum <= ROOM || q == 0u) { break; } q--; } var qs = array<u32, 5>(q, q, q, q, q);
  if (q < 15u && sum <= ROOM) { for (var m = 0u; m < 5u; m++) { let d = cost(m, q + 1u) - cost(m, q); if (sum + d <= ROOM) { sum += d; qs[m] = q + 1u; } } }
  rooms(0u); for (var b = 0u; b < 30u; b++) { let m = b / 6u; let cl = kd[b] >> 1u; let dc = S[CO + (g * 30u + b) * 64u] & 511u; if (b % 6u == 0u) { puto(m * 640u, qs[m], 8u); } puto(at[b], (dc << 3u) | ((kd[b] & 1u) << 2u) | cl, 12u); at[b] += 12u;
    var p = 0u; var last = 0u; for (var k = 0u; k < nn[b]; k++) { let e = nz[b * 64u + k]; let i = u32(e & 63); let a = coarse(e >> 6u, i, qs[m], cl); if (a > 0u) { let t = WR + ((i - last - 1u) * 256u + a) * 2u; let n = tab[t + 1u]; putb(b * 36u, p, tab[t] | select(0u, 1u, e < 0), n); p += n; last = i; } } putb(b * 36u, p, 6u, 4u); len[b] = p + 4u; flow(b, b); }
  for (var m = 0u; m < 5u; m++) { spill(m * 6u, m * 6u + 6u); } spill(0u, 30u);
  for (var i = 0u; i < 100u; i++) { S[OUT + g * 100u + i] = o[i]; }
}

// ---------- On the tape ----------
const WAVE = 0.97; // um: the wavelength most of the signal is at, four bits of 0.243 um
/// Where in its track a sync block lies, in bits. 134,975 of them make a track.
fn along(s: u32) -> f32 { return 16875.0 + 750.0 * f32(s + 2u); }
fn slot(f: f32) -> u32 { return u32(f) * SLOT; }
@compute @workgroup_size(64) fn lay(@builtin(global_invocation_id) id: vec3u) {
  let s = id.x; let t = id.y; if (s >= 149u || t >= tracks()) { return; } let k = clamp((f32(t) + along(s) / 134975.0 * 0.9675) / f32(tracks()) * 512.0, 0.0, 510.99); let i = u32(k);
  let up = mix(bitcast<f32>(tab[KN + i]), bitcast<f32>(tab[KN + i + 1u]), fract(k)) + select(u[5].z, u[5].w, (t & 1u) == 1u); if (up > 0.6) { return; } // the field does not reach the tape, and what was on it stays
  let to = slot(u[0].z); tape[to + AMP + t * 149u + s] = bitcast<u32>(exp(-2.0 * PI * up / WAVE)); if (s >= 2u && s < 137u) { let b = t * 135u + s - 2u; for (var j = 0u; j < 20u; j++) { tape[to + b * 20u + j] = S[OUT + b * 20u + j]; } }
}
/// Dirt on the tape holds the head off it, um.
fn dust(al: f32, ac: f32) -> f32 {
  let r = u[6].z * 1000.0; if (u[6].x <= 0.0 || r <= 0.0) { return 0.0; } let cell = r * 5.0; let g = vec2f(al, ac) / cell; let g0 = floor(g); let p = u[6].x * cell * cell * 1e-8; var d = 0.0;
  for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) { let c = g0 + vec2f(f32(x), f32(y)); let h = pcg((u32(i32(c.x)) * 92821u) ^ pcg(u32(i32(c.y)) + 17u)); if (u01(h) < p) { let h2 = pcg(h); let h3 = pcg(h2); let e = (vec2f(al, ac) - (c + vec2f(u01(h2), u01(h3))) * cell) / (r * (0.3 + 1.2 * u01(pcg(h3)))); d = max(d, u[6].y * exp(-dot(e, e))); } } } return d;
}
/// How likely each byte of a sync block is to be read wrong.
fn risk(t: u32, s: u32) -> f32 {
  let a0 = bitcast<f32>(tape[slot(u[0].w) + AMP + t * 149u + s]); if (a0 <= 0.0) { return 1.0; } let w = select(10.0, 6.7, u[1].y > 0.5); let up = select(u[5].z, u[5].w, (t & 1u) == 1u) + dust(along(s) * 0.2433, (u[0].w * f32(tracks()) + f32(t)) * w);
  let a = u[5].x * a0 * exp(-2.0 * PI * up / WAVE) * sqrt(w / 10.0) * max(1.0 - abs(u[5].y) / w, 0.0) * 0.5; return min(8.0 * 0.5 * exp(-0.717 * a - 0.416 * a * a), 0.996);
}
fn lot(t: u32, s: u32) -> u32 { return pcg((t * 149u + s) ^ pcg(u32(u[0].w) * 31u + u32(u[1].z) * 7919u)); }
@compute @workgroup_size(64) fn readout(@builtin(global_invocation_id) id: vec3u) { // 0 as it was written, 1 known to be bad, 2 wrong and not known, 3 nothing there
  let s = id.x; let t = id.y; if (s >= 149u || t >= tracks()) { return; } let p = risk(t, s); let i = READ + t * 149u + s; if (p >= 1.0) { S[i] = 3u; return; } if (p < 1e-7) { S[i] = 0u; return; }
  var h = lot(t, s); var n = 0u; for (var b = 0u; b < 85u; b++) { h = pcg(h); if (u01(h) < p) { n++; } } if (u[6].w < 0.5) { S[i] = select(0u, 2u, n > 0u); return; }
  // With no more signal than noise there is no clock to read by. Eight bytes in 85 are there to mend the rest: up to four wrong ones. With more, about one in 2,150 is mended into something else.
  if (p >= 0.996) { S[i] = 3u; return; } S[i] = select(select(1u, 2u, u01(pcg(h ^ 77u)) < 4.64e-4), 0u, n <= 4u);
}
/// Eleven of a track's 149 sync blocks are there to mend the others: up to eleven that are known to be bad, or half as many that are not.
@compute @workgroup_size(1) fn mend(@builtin(global_invocation_id) id: vec3u) {
  let t = id.x; if (t >= tracks()) { return; } var e = 0u; var w = 0u; for (var s = 0u; s < 149u; s++) { let v = S[READ + t * 149u + s]; if (v == 2u) { w++; } else if (v > 0u) { e++; } } S[TRK + t] = e + w;
  if (u[6].w > 0.5 && e + 2u * w <= 11u) { for (var s = 0u; s < 149u; s++) { S[READ + t * 149u + s] = 0u; } }
}

// ---------- Off the tape ----------
var<workgroup> hold: array<u32, 30>; var<workgroup> held: array<u32, 30>; var<workgroup> since: array<u32, 30>; var<workgroup> done: array<bool, 30>; var<workgroup> pos: array<u32, 30>; var<workgroup> num: array<i32, 1920>;
fn geto(p: u32, n: u32) -> u32 { let k = p & 31u; let w = p >> 5u; var v = o[w] << k; if (k + n > 32u) { v |= o[w + 1u] >> (32u - k); } return v >> (32u - n); }
/// Reads block k on, from the rooms a up to b.
fn readon(k: u32, a: u32, b: u32) {
  var v = hold[k]; var n = held[k]; var f = a; since[f] = at[f];
  loop {
    while (n < 16u) { while (f < b && at[f] >= end[f]) { f++; if (f < b) { since[f] = at[f]; } } if (f >= b) { break; } let t = min(32u - n, end[f] - at[f]); v |= geto(at[f], t) << (32u - n - t); at[f] += t; n += t; }
    let e = tab[RD + (v >> 16u)]; let l = e & 31u; if (l == 0u && n >= 16u) { done[k] = true; break; } if (l == 0u || l > n) { hold[k] = v; held[k] = n; return; }
    v <<= l; n -= l; if ((e & 0x100000u) != 0u) { done[k] = true; break; } pos[k] += ((e >> 13u) & 63u) + 1u; let m = i32((e >> 5u) & 255u); if (pos[k] > 63u) { done[k] = true; break; } if (m > 0) { num[k * 64u + pos[k]] = select(m, -m, (e & 0x80000u) != 0u); }
  }
  /* what was read ahead goes back */ f = min(f, b - 1u); while (n > 0u) { let t = min(n, at[f] - since[f]); at[f] -= t; n -= t; if (n == 0u || f == a) { break; } f--; } held[k] = 0u;
}
@compute @workgroup_size(1) fn unpack(@builtin(global_invocation_id) id: vec3u) {
  let g = id.x; if (g >= tracks() * 27u) { return; } let t = g / 27u; var lost = 0u; let show = u[7].x < 0.5; let base = slot(u[0].w) + g * 100u;
  for (var m = 0u; m < 5u; m++) { let s = (g % 27u) * 5u + m + 2u; let st = S[READ + t * 149u + s]; for (var j = 0u; j < 20u; j++) { o[m * 20u + j] = tape[base + m * 20u + j]; }
    if (st != 0u && st != 2u && (!show || risk(t, s) >= 1.0)) { lost |= 1u << m; } else if (st > 0u) { let p = risk(t, s); var h = lot(t, s); for (var b = 0u; b < 77u; b++) { h = pcg(h); if (u01(h) < p) { o[m * 20u + (b >> 2u)] ^= (pcg(h) & 255u) << (24u - 8u * (b & 3u)); } } } }
  if (lost == 31u) { for (var b = 0u; b < 30u; b++) { S[BK + g * 30u + b] = 0u; } return; }
  rooms(1u); for (var b = 0u; b < 30u; b++) { pos[b] = 0u; done[b] = ((lost >> (b / 6u)) & 1u) == 1u; if (done[b]) { at[b] = end[b]; } else { readon(b, b, b + 1u); } }
  for (var b = 0u; b < 30u; b++) { if (!done[b]) { let a = b / 6u * 6u; readon(b, a, a + 6u); } }
  if (lost == 0u) { for (var b = 0u; b < 30u; b++) { if (!done[b]) { readon(b, 0u, 30u); } } } // with one of the five missing, nobody knows whose the last pieces are
  for (var b = 0u; b < 30u; b++) { let m = b / 6u; let i = g * 30u + b; if (((lost >> m) & 1u) == 1u) { S[BK + i] = 0u; continue; } let hd = end[b] - select(112u, 80u, b % 6u > 3u); let w = geto(hd, 12u); let cl = w & 3u; let two = (w >> 2u) & 1u; let q = geto(m * 640u + 4u, 4u); var dc = i32(w >> 3u); if (dc > 255) { dc -= 512; }
    for (var k = 0u; k < 64u; k++) { F[NUM + i * 64u + k] = 0.0; } let zz = ZZ + two * 64u; let wt = WT + two * 64u; F[NUM + i * 64u] = f32(dc) * 4.0;
    for (var k = 1u; k < 64u; k++) { let v = num[b * 64u + k]; if (v != 0) { let to = tab[zz + k]; F[NUM + i * 64u + to] = f32(v << shift(k, q, cl)) / bitcast<f32>(tab[wt + to]); } } S[BK + i] = 1u | (two << 1u); }
}
@compute @workgroup_size(64) fn idct(@builtin(global_invocation_id) id: vec3u) { // a block that could not be read leaves the last picture where it was
  let b = id.x; if (b >= tracks() * 810u) { return; } let k = S[BK + b]; if ((k & 1u) == 0u) { return; } let two = (k & 2u) != 0u; let n = NUM + b * 64u; let q = block(b);
  for (var v = 0u; v < 8u; v++) { for (var x = 0u; x < 8u; x++) { var s = 0.0; for (var h = 0u; h < 8u; h++) { s += F[n + v * 8u + h] * cs(h, x); } bx[v * 8u + x] = s; } }
  for (var a = 0u; a < 64u; a++) { let x = a & 7u; let y = a >> 3u; var s = 0.0; if (two) { let sg = select(1.0, -1.0, (y & 1u) == 1u); for (var v = 0u; v < 4u; v++) { s += (bx[v * 8u + x] + sg * bx[(v + 4u) * 8u + x]) * cs4(v, y >> 1u); } } else { for (var v = 0u; v < 8u; v++) { s += bx[v * 8u + x] * cs(v, y); } }
    let p = spot(q, a); let e = clamp(round(s + 128.0), 1.0, 254.0); if (q.j < 4u) { F[DEC + p.y * 720u + p.x] = e; } else { F[DEC + select(CB, CR, q.j == 4u) + p.y * select(180u, 360u, pal()) + p.x] = e; } }
}

// ---------- To whoever watches ----------
fn hue(c: u32, x: u32, y: u32) -> f32 { let w = select(180u, 360u, pal()); let d = select(4.0, 2.0, pal()); let p = clamp((f32(x) + 0.5) / d - 0.5, 0.0, f32(w) - 1.001); let i = u32(p); let l = select(y, (y >> 2u) * 2u + (y & 1u), pal()); let o = DEC + c + l * w + i; return mix(F[o], F[o + 1u], fract(p)); }
fn shown(x: u32, y: u32) -> vec3f { let k = u32(u[1].w); if (k == 1u) { return rgb(vec3f(ee(x, y, 0u), ee(x, y, 1u), ee(x, y, 2u))); } if (k == 2u) { return rgb(vec3f(F[DEC + y * 720u + x], hue(CB, x, y), hue(CR, x, y))); } return vec3f(0); }
fn over(c: vec3f, x: u32, y: u32) -> vec3f { if (u[2].w < 0.5) { return c; } let t = textureLoad(osd, vec2u(x, y) * textureDimensions(osd) / vec2u(720u, rows()), 0); return mix(c, t.rgb * 0.95, t.a); }
@compute @workgroup_size(8, 8) fn present(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= 720u || id.y >= rows()) { return; } textureStore(tv, id.xy, vec4f(over(shown(id.x, (id.y >> 1u) * 2u + u32(u[0].y)), id.x, id.y & ~1u), 1.0)); textureStore(both, id.xy, vec4f(over(shown(id.x, id.y), id.x, id.y), 1.0));
}
/// The dots of the screen on the camera's side: one color each, every other row half a group over. Liquid crystal takes its time.
@compute @workgroup_size(8, 8) fn dots(@builtin(global_invocation_id) id: vec3u) {
  let w = u32(u[8].x); let h = u32(u[8].y); if (id.x >= w || id.y >= h) { return; } let p = vec2f((f32(id.x) + 0.5 + 1.5 * f32(id.y & 1u)) / u[8].x, (f32(id.y) + 0.5) / u[8].y); let x = min(u32(p.x * 720.0), 719u); let y = min(u32(p.y * f32(rows() / 2u)) * 2u + u32(u[0].y), rows() - 1u); let k = id.x % 3u;
  var c = rgb(vec3f(ee(x, y, 0u), ee(x, y, 1u), ee(x, y, 2u))); if (u[1].w == 2.0 && u[9].w > 0.5) { c = shown(x, y); } if (u[9].z < 0.5) { c = vec3f(0); } let t = textureSampleLevel(osd, smp, p, 0.0); c = mix(c, t.rgb, t.a); let i = DOT + id.y * w + id.x; F[i] += (clamp(c[k], 0.0, 1.0) - F[i]) * u[8].z;
}
