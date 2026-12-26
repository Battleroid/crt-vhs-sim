// The beam on the screen. Every two samples of each gun make a streak whose charge is exactly the current that flowed; it adds to what is there.
@group(0) @binding(0) var<storage, read> P: Sim;
@group(0) @binding(1) var<storage, read> R: array<f32>;
@group(0) @binding(2) var<storage, read> L: array<f32>;
@group(0) @binding(3) var<storage, read> G: array<f32>;
@group(0) @binding(4) var<storage, read> T: array<f32>;
const M = 1048576u; const LN = 46u; const IR = 57u; const SPAN = 1.3;
const NX = 65u; const NY = 49u; const NOMS = 152880u; const MSK = 171990u;
fn rd(c: u32, n: u32) -> f32 { return R[c * M + (n & (M - 1u))]; }
fn brho(kv: f32) -> f32 { let g = 1.0 + max(kv, 0.05) / 510.999; return 1.70451e-3 * sqrt(g * g - 1.0); }
struct Land { p: vec2f, s: vec2f, c: vec3f, ok: bool }
fn land(c: u32, i: vec2f) -> Land { let u = (i * vec2f(1.0, -1.0) / SPAN * 0.5 + 0.5) * vec2f(64.0, 48.0); let t = clamp(u, vec2f(0), vec2f(63.999, 47.999)); let k = vec2u(t); let f = t - vec2f(k); let a = ((c * NY + k.y) * NX + k.x) * 8u; let b = a + NX * 8u; var o: array<f32, 7>; for (var q = 0u; q < 7u; q++) { o[q] = mix(mix(G[a + q], G[a + q + 8u], f.x), mix(G[b + q], G[b + q + 8u], f.x), f.y); } return Land(vec2f(o[0], o[1]), vec2f(o[2], o[3]), vec3f(o[4], o[5], o[6]), all(abs(u - t) < vec2f(3.0))); }
/// The yoke's two currents at a sample: ramps, flyback and all, as shares of what reaches the picture's edge.
struct Scan { i: vec2f, kv: f32 }
fn scan(n: u32) -> Scan {
  let o = 32768u + 256u + (bitcast<u32>(rd(LN + 1u, n)) & 1023u) * 16u; let a = bitcast<u32>(L[o]); let ph = (f32(n - a) - L[o + 1u]) / L[o + 2u]; let vr = L[o + 4u]; let vp = select(L[o + 3u] + ph, ph - vr, ph >= vr);
  let hw = f32(P.line_n) / P.fs; let act0 = 9.4 / hw; let mid = 0.5 * (act0 + 1.0 - 1.5 / hw); let half = 0.5 * (1.0 - 1.5 / hw - act0); let r0 = -0.012; let r1 = 0.14; // flyback, as a share of the line
  let e0 = (1.0 + r0 - mid) / half; let e1 = (r1 - mid) / half; var x = (ph - mid) / half; if (ph < r1) { x = mix(e0, e1, 0.5 - 0.5 * cos(3.14159265 * clamp((ph - r0) / (r1 - r0), 0.0, 1.0))); } else if (ph > 1.0 + r0) { x = mix(e0, e1, 0.5 - 0.5 * cos(3.14159265 * (ph - 1.0 - r0) / (r1 - r0))); }
  let vh = f32(P.lines) * 0.25 - 10.5; let vm = 17.5 + vh; let ve = (P.v_free * 0.0 + f32(P.lines) * 0.5 - vm) / vh; let v1 = (9.0 - vm) / vh; var y = (vp - vm) / vh; if (vp < 9.0) { y = mix(ve, v1, 0.5 - 0.5 * cos(3.14159265 * vp / 9.0)); }
  let rip = L[o + 15u]; x = (x * P.width * rip + P.hpos * 2.0) * P.hdrive * P.scan_on; y = (y * P.height * rip + P.vpos * 2.0) * P.vdrive * P.scan_on;
  // The S-capacitor and the pincushion circuit bend the ramps so that a flat face is scanned evenly.
  let t = vec2f(x * P.w, y * P.h) * 0.5; let d = sqrt(P.reach * P.reach + t.x * t.x + t.y * t.y * (1.0 + 3.0 * P.pin)); let dv = sqrt(P.reach * P.reach + t.x * t.x + t.y * t.y); let x2 = min(x * x, 2.0); let y2 = min(y * y, 2.0); let fx = vec2f(T[10512u] + T[10513u] * x2 + T[10514u] * y2, T[10515u] + T[10516u] * y2 + T[10517u] * x2); let s = vec2f(sin(atan(P.w * 0.5 / P.reach)), sin(atan(P.h * 0.5 / P.reach)));
  let kv = L[o + 14u]; return Scan(fx * vec2f(t.x / d, t.y / dv) / s * (brho(P.hv_nom) / brho(kv)), kv);
}
struct V { @builtin(position) at: vec4f, @location(0) p: vec2f, @location(1) @interpolate(flat) mid: vec4f, @location(2) @interpolate(flat) cov: vec4f, @location(3) @interpolate(flat) sl: vec4f, @location(4) @interpolate(flat) cur: vec4f, @location(5) @interpolate(flat) gun: u32 }
@vertex fn vs(@builtin(vertex_index) vi: u32, @builtin(instance_index) ii: u32) -> V {
  var o: V; o.at = vec4f(2.0, 2.0, 2.0, 1.0); let mono = P.mask == 3u; let gn = select(ii % 3u, 1u, mono); let n = P.beam_a + select(ii / 3u, ii, mono) * 2u; let c0 = rd(IR + gn, n); let c1 = rd(IR + gn, n + 1u); let c2 = rd(IR + gn, n + 2u); let i0 = 0.5 * (c0 + c1); let i1 = 0.5 * (c1 + c2); if (i0 + i1 < P.peak * 2e-5) { return o; }
  let sa = scan(n); let sb = scan(n + 2u); if (sa.kv < 0.3) { return o; } let a = land(gn, sa.i); let b = land(gn, sb.i); if (!a.ok || !b.ok) { return o; } let jump = length(b.p - a.p);
  // Space charge and the lens: the spot grows with current, and as the voltage falls.
  let grow = P.blow * sqrt(max(0.5 * (i0 + i1), 0.0)) * pow(P.hv_nom / max(sa.kv, 1.0), 1.0); var c = 0.5 * (a.c + b.c) + vec3f(grow * grow, 0.0, grow * grow); c = c * min(P.hv_nom / max(sa.kv, 1.0), 6.0);
  let t = select(vec2f(1, 0), (b.p - a.p) / max(jump, 1e-9), jump > 1e-7); let nrm = vec2f(-t.y, t.x); let vt = c.x * t.x * t.x + 2.0 * c.y * t.x * t.y + c.z * t.y * t.y; let vn = c.x * nrm.x * nrm.x + 2.0 * c.y * nrm.x * nrm.y + c.z * nrm.y * nrm.y; let vx = c.x * t.x * nrm.x + c.y * (t.x * nrm.y + t.y * nrm.x) + c.z * t.y * nrm.y;
  let k = array<vec2f, 6>(vec2f(-1, -1), vec2f(1, -1), vec2f(-1, 1), vec2f(-1, 1), vec2f(1, -1), vec2f(1, 1))[vi]; let m = 0.5 * (a.p + b.p); let e = vec2f(k.x * (jump * 0.5 + 2.8 * sqrt(vt)), k.y * 2.8 * sqrt(vn)); let p = m + t * e.x + nrm * e.y;
  o.p = p; o.at = vec4f(p / vec2f(P.w, P.h) * 2.0 / 1.04, 0.5, 1.0); o.mid = vec4f(m, t); o.cov = vec4f(vt, vn, vx, jump * 0.5); o.sl = vec4f(0.5 * (a.s + b.s), sqrt(sa.kv / P.hv_nom) * sa.kv / P.hv_nom, f32(n & 1u)); o.cur = vec4f(i0, i1, f32(n - P.beam_a), 0.0); o.gun = gn; return o;
}
fn erfc_(x: f32) -> f32 { return tanh(x * (1.12838 + x * x * 0.10277)); } // erf, to 4 in 1000
fn noms(c: u32, p: vec2f) -> vec2f { let t = clamp((p / (vec2f(P.w, P.h) * 1.1) + 0.5) * vec2f(64.0, 48.0), vec2f(0), vec2f(63.999, 47.999)); let k = vec2u(t); let f = t - vec2f(k); let a = NOMS + ((c * NY + k.y) * NX + k.x) * 2u; let b = a + NX * 2u; return mix(mix(vec2f(G[a], G[a + 1u]), vec2f(G[a + 2u], G[a + 3u]), f.x), mix(vec2f(G[b], G[b + 1u]), vec2f(G[b + 2u], G[b + 3u]), f.x), f.y); }
/// How much warmer than its springs make up for: they take nine tenths of an even warming.
fn hot(a: u32) -> f32 { return G[a + 6u] - 0.9 * G[a + 7u]; }
fn warm(p: vec2f) -> f32 { let u = clamp((p / vec2f(P.w, P.h) + 0.5) * vec2f(32.0, 24.0), vec2f(0), vec2f(31.999, 23.999)); let i = vec2u(u); let f = u - vec2f(i); let a = MSK + (i.y * 33u + i.x) * 8u; return mix(mix(hot(a), hot(a + 8u), f.x), mix(hot(a + 264u), hot(a + 272u), f.x), f.y); }
fn band(x: f32, half: f32, soft: f32) -> f32 { let d = abs(x - round(x)); return smoothstep(half + soft, half - soft, d); }
fn hex(p: vec2f) -> f32 { let q = p * vec2f(0.57735, 1.0); let a = (fract(q + 0.5) - 0.5) / vec2f(0.57735, 1.0); let b = (fract(q) - 0.5) / vec2f(0.57735, 1.0); return min(length(a), length(b)); } // to the nearest hole of a triangular grid, in pitches
/// How much of a beam gets through the mask, at a place on the mask in pitches.
fn through(m: vec2f, y: f32) -> f32 {
  let px = P.w * 1.04 / f32(P.res_w) / P.pitch * 0.6;
  if (P.mask == 2u) { let r = sqrt(P.open * 0.2757); return smoothstep(r + 0.04 + px, r - 0.04 - px, hex(m)); }
  var t = band(m.x, P.open * 0.5, 0.03 + px); if (P.mask == 0u) { let col = floor(m.x + 0.5); let v = m.y / 1.25 + 0.5 * (col - 2.0 * floor(col * 0.5)); t *= 1.0 - band(v, 0.07, 0.03 + px * 0.5); }
  else { let w = abs(abs(y) - P.h * 0.167); t *= 1.0 - 0.8 * smoothstep(0.00006, 0.00002, w); } return t;
}
fn dot_of(m: vec2f) -> f32 { let px = P.w * 1.04 / f32(P.res_w) / P.pitch * 0.6; if (P.mask == 2u) { return smoothstep(0.285 + px, 0.285 - px, hex(m)); } return band(m.x, 0.135, 0.02 + px); }
struct F { @location(0) now: vec4f, @location(1) a: vec4f, @location(2) b: vec4f }
fn tau_a() -> vec3f { if (P.phos == 1u) { return vec3f(0.0002); } if (P.phos == 2u) { return vec3f(0.0006); } return vec3f(0.0009, 0.00022, 0.00016); }
fn tau_b() -> vec3f { if (P.phos == 1u) { return vec3f(0.006); } if (P.phos == 2u) { return vec3f(0.045); } return vec3f(0.0026, 0.007, 0.006); }
fn wt_a() -> vec3f { if (P.phos == 0u) { return vec3f(0.93, 0.2, 0.14); } return vec3f(0.3); }
fn wt_b() -> vec3f { if (P.phos == 0u) { return vec3f(0.05, 0.03, 0.025); } if (P.phos == 2u) { return vec3f(0.12); } return vec3f(0.04); }
@fragment fn fs(i: V) -> F {
  var o: F; let d = i.p - i.mid.xy; let t = i.mid.zw; let n = vec2f(-t.y, t.x); let vn = i.cov.y; let y = dot(d, n); let x = dot(d, t) - i.cov.z / vn * y; let vt = max(i.cov.x - i.cov.z * i.cov.z / vn, 1e-10); let s = sqrt(vt); let h = max(i.cov.w, s * 0.05);
  let a = (x - h) / (1.41421 * s); let b = (x + h) / (1.41421 * s); let c0 = 0.5 * (i.cur.x + i.cur.y); let c1 = (i.cur.y - i.cur.x) / (2.0 * h); let area = 0.5 * (erfc_(b) - erfc_(a)); let along = ((c0 + c1 * x) * area + c1 * s * 0.398942 * (exp(-b * b) - exp(-a * a))) / (2.0 * h);
  var q = max(along, 0.0) * exp(-0.5 * y * y / vn) / (2.50663 * sqrt(vn)); // mA a square meter, for two samples
  let act = f32(P.n) * 0.785; q *= 2.0 * P.w * P.h / act / P.peak * i.sl.z; var hit = vec3f(0);
  if (P.mask == 3u) { hit = vec3f(1); } else {
    let gap = P.pitch * P.reach / (max(P.sep, 1e-4) * select(3.0, 1.732 * 1.732, P.delta > 0.5)); let bulge = P.dome * warm(i.p) * 0.5; /* m; a warm patch is held back by the cooler steel around it */ let m = (i.p * (1.0 - bulge / P.reach) - gap * i.sl.xy) / P.pitch; let tr = through(m, i.p.y); if (tr <= 0.0) { discard; }
    for (var c = 0u; c < 3u; c++) { hit[c] = dot_of((i.p - gap * noms(c, i.p)) / P.pitch); } hit *= tr / P.open; }
  // A dense beam wears the phosphor's answer down; blue and green give up first.
  let e = hit * q / (1.0 + q * hit * vec3f(0.004, 0.012, 0.018)); let left = max(P.dt - i.cur.z / (P.fs * 1e6), 0.0); let ta = tau_a() * P.decay; let tb = tau_b() * P.decay; let ea = exp(-left / ta); let eb = exp(-left / tb); let wa = wt_a(); let wb = wt_b();
  o.now = vec4f(e * ((1.0 - wa - wb) + wa * (1.0 - ea) + wb * (1.0 - eb)), 1.0); o.a = vec4f(e * wa * ea, 1.0); o.b = vec4f(e * wb * eb, 1.0); return o;
}
