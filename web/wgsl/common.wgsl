// Shared by every signal pass. One big ring buffer holds all signals: channel c, sample n (4fsc counts from switch-on; 8fsc ones take two
// channels). A pass writes [start, start + count) of its output from inputs that are ready a little further.
struct Pass { start: u32, count: u32, a: u32, b: u32, c: u32, d: u32, e: u32, f: u32 }
@group(0) @binding(0) var<storage, read> P: Sim;
@group(0) @binding(1) var<storage, read_write> R: array<f32>;
@group(0) @binding(2) var<storage, read> T: array<f32>;
@group(0) @binding(3) var<storage, read_write> L: array<f32>;
@group(0) @binding(4) var<storage, read_write> tape: array<u32>;
@group(0) @binding(5) var<uniform> W: Pass;
@group(0) @binding(6) var pic: texture_2d<f32>;
@group(0) @binding(7) var smp: sampler;

const M = 1048576u; const TAU = 6.283185307;
const PY = 0u; const PU = 1u; const PV = 2u; const SY = 3u; const SC = 4u;
const RF = 5u; // instance a: + 5a: I, Q sent; I, Q received; volts
const IY = 15u; const IC = 16u; const FI = 17u; const RI = 18u; const RQ = 19u; const FP = 20u; const YS = 21u;
const REC8 = 22u; const MAG8 = 68u; // four layers, each at whole and at half samples: hysteresis makes harmonics that need the room
 const PK8 = 32u; const PB8 = 34u;
const DF = 36u; const EN = 37u; const YD = 38u; const YV = 39u; const CI = 40u; const CQ = 41u; const OY = 42u; const OC = 43u;
const TY = 44u; const TC = 45u; const LN = 46u; const SP = 49u; const CC = 52u; const YY = 53u;
const PQ8 = 84u; // the other head of each pair
const BR = 54u; const BG = 55u; const BB = 56u; const IR = 57u; const IG = 58u; const IB = 59u;
const FIR = 128u; const KN = 6144u; const SN = 10240u; const NZ = 10304u;
// Line tables: slot s. A head of 256 numbers, then 1024 lines of 16, then 2048 chunks of 4.
const LS = 32768u; const LH = 256u; const LCH = 16640u;

fn rd(c: u32, n: u32) -> f32 { return R[c * M + (n & (M - 1u))]; }
fn wr(c: u32, n: u32, v: f32) { R[c * M + (n & (M - 1u))] = v; }
fn rd8(c: u32, n: u32) -> f32 { return R[c * M + (n & (2u * M - 1u))]; }
fn wr8(c: u32, n: u32, v: f32) { R[c * M + (n & (2u * M - 1u))] = v; }
fn rel(n: u32) -> i32 { return bitcast<i32>(n - P.n0); }
fn pcg(v: u32) -> u32 { let s = v * 747796405u + 2891336453u; let w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u; return (w >> 22u) ^ w; }
fn u01(h: u32) -> f32 { return f32(h >> 8u) * (1.0 / 16777216.0); }
fn gauss(h: u32) -> vec2f { let a = pcg(h); let b = pcg(a ^ 0x9e3779b9u); let r = sqrt(-2.0 * log(max(u01(a), 1e-7))); let t = TAU * u01(b); return r * vec2f(cos(t), sin(t)); }
/// Whether the deck listens to the second head of the pair now, by the louder of the two over the 36 us before.
fn other(n8: u32) -> bool { return P.trick == 1u && L[6u * LS + LCH + (((n8 >> 10u) - 1u) & 2047u) * 4u + 2u] > 0.5; }
fn us(x: f32) -> f32 { return x * P.fs; }
/// The subcarrier's phase, in radians, kept exact over a field.
fn scph(n: u32) -> f32 { let r = rel(n); return TAU * fract(P.sc0 + f32(r & 3) * 0.25 + f32(r) * P.dsc); }
/// Where in the frame a sample is: line, and sample in it.
fn raster(n: u32) -> vec2u { let k = u32(rel(n) + i32(P.frame_at) + i32(P.frame_n)) % P.frame_n; return vec2u(k / P.line_n, k % P.line_n); }
fn cmul(a: vec2f, b: vec2f) -> vec2f { return vec2f(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x); }
fn cis(a: f32) -> vec2f { return vec2f(cos(a), sin(a)); }
fn wrapa(a: f32) -> f32 { return a - TAU * round(a / TAU); }
fn fir(c: u32, f: u32, n: u32) -> f32 { var s = 0.0; for (var k = 0u; k < 64u; k++) { s += T[f * FIR + k] * rd(c, n + 32u - k); } return s; }
/// The same with 6.7 us of memory: the emphasis takes 1.3 us to settle, and cut short it leaves an echo of every edge.
fn firl(c: u32, f: u32, n: u32) -> f32 { var s = 0.0; for (var k = 0u; k < 128u; k++) { s += T[f * FIR + k] * rd(c, n + 32u - k); } return s; }
fn cfir(ci: u32, cq: u32, f: u32, n: u32) -> vec2f { var s = vec2f(0); for (var k = 0u; k < 64u; k++) { let m = n + 32u - k; s += cmul(vec2f(T[f * FIR + 2u * k], T[f * FIR + 2u * k + 1u]), vec2f(rd(ci, m), rd(cq, m))); } return s; }

/// Whether the phone is sending at sample n: a slot of each frame that has a burst in it.
fn sending(n: u32) -> bool { let o = NZ + (10u + 4u) * 4u; let t = T[o + 2u] + f32(rel(n)) * T[o + 3u]; let b = i32(floor(t)) - i32(floor(T[o + 2u])) + 1; return fract(t) < 0.118 && b >= 0 && ((u32(T[o]) >> (4u + u32(b))) & 1u) == 1u; }
/// What every nearby source adds at victim q, in volts (x), and how far a carrier is turned (y, for radio).
fn stray(q: u32, n: u32) -> vec2f {
  let r = f32(rel(n)); var s = vec2f(0);
  for (var i = 0u; i < 10u; i++) {
    let o = NZ + (q * 10u + i) * 4u; let a = T[o + 1u]; if (a < 1e-7) { continue; }
    let t = T[o + 2u] + r * T[o + 3u]; let f = fract(t); let cyc = u32(i32(floor(t)));
    let kind = u32(T[o]);
    switch (kind & 15u) {
      case 0u: { s += a * vec2f(cos(TAU * f), sin(TAU * f)); }                                              // a carrier
      case 1u: { let u = f / T[o + 3u] / P.fs; s.x += a * exp(-u / 9.0) * sin(u * 5.1) + 0.05 * a * sin(TAU * t * 0.5); } // triac edge, ringing in the wires
      case 2u: { let h = pcg(cyc * 7919u + i); let at = u01(h) * 0.8; let u = (f - at) / T[o + 3u] / P.fs; if (u > 0.0) { let g = gauss(h ^ 77u); s += a * g * exp(-u / (0.25 + 2.0 * u01(pcg(h)))) * vec2f(cos(u * 14.0), sin(u * 14.0)); } } // brushes
      case 3u: { let on = select(f, f - 0.37, f > 0.37); let u = on / T[o + 3u] / P.fs; s += a * exp(-u / 0.35) * vec2f(cos(u * 38.0), sin(u * 38.0)); } // switching edges
      case 4u: { let m = 0.6 + 0.4 * sin(TAU * f); if (q == 2u) { s += a * m * cis(TAU * fract(t)); } else { s.x += a * m * m * 0.6; } } // CB: rectified in a cable, a beat in the air
      case 5u: { let b = i32(floor(t)) - i32(floor(T[o + 2u])) + 1; if (f < 0.118 && b >= 0 && ((kind >> (4u + u32(b))) & 1u) == 1u) { s.x += a * (0.8 + 0.2 * gauss(n * 31u).x); } }                              // GSM bursts
      case 6u: { s += a * max(sin(TAU * f), 0.0) * gauss(n * 17u + 5u); }                                     // magnetron, on for half of each mains cycle
      case 7u: { if (t > 0.0) { let w = t * 1e3; s += a * (exp(-w / 0.12) + 0.6 * exp(-abs(w - 40.0) / 0.5) + 0.3 * exp(-abs(w - 95.0) / 0.8)) * gauss(n * 13u + 3u) * 4.0; } } // a stroke and its returns
      case 8u: { s.x += a * (sin(TAU * f) + 0.3 * sin(3.0 * TAU * f) + 0.12 * sin(5.0 * TAU * f)); }           // mains
      default: {}
    }
  }
  return s;
}
/// Which line of slot s a sample is on, as its record's place in L; needs the line map.
fn lineat(s: u32, n: u32) -> u32 { return s * LS + LH + (bitcast<u32>(rd(LN + s, n)) & 1023u) * 16u; }
fn sums(s: u32, a: u32, b: u32) -> f32 { // sync seen in [a, b), up to 512 samples
  let ca = a >> 9u; let cb = b >> 9u; let pa = rd(SP + s, a); let pb = rd(SP + s, b);
  return select(L[s * LS + LCH + (ca & 2047u) * 4u + 2u] - pa + pb, pb - pa, ca == cb);
}
