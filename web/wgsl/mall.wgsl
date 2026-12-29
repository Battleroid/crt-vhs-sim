// The camcorder's light: rays from the lens into the mall, onto its chip, and through the camera's circuits to a picture for the encoder.
// The mall's own light is worked out once, by letting rays wander, for eight groups of lamps apart, so that lamps can flicker and fail.
struct Hit { t: f32, id: u32, a: f32, b: f32, f: u32 }
struct Surf { al: vec3f, em: vec3f, n: vec3f, ro: f32, sp: f32, g: u32 }
@group(0) @binding(0) var<uniform> u: array<vec4f, 128>;
@group(0) @binding(1) var<storage, read> nodes: array<vec4f>;
@group(0) @binding(2) var<storage, read> boxes: array<vec4f>;   // four each, then the faces, one each
@group(0) @binding(3) var<storage, read> verts: array<vec4f>;   // place and its light's place; normal
@group(0) @binding(4) var<storage, read> tris: array<u32>;      // four each: corners and material; then the tree's order
@group(0) @binding(5) var<storage, read_write> lit: array<u32>; // eight groups for each place
@group(0) @binding(6) var<storage, read_write> now: array<u32>; // all of them together, as they burn now; their infrared; and how open each place is
@group(0) @binding(7) var<storage, read> own: array<u32>;       // whose place it is
@group(0) @binding(8) var<storage, read_write> film: array<vec4f>;
@group(0) @binding(9) var<storage, read_write> aux: array<f32>;
@group(0) @binding(10) var<uniform> k: vec4u;                   // the bake: first place, how many, pass, -
@group(0) @binding(11) var signs: texture_2d<f32>;
@group(0) @binding(12) var smp: sampler;
@group(0) @binding(13) var osd: texture_2d<f32>;
@group(0) @binding(14) var out: texture_storage_2d<rgba16float, write>;
const PI = 3.14159265; const NB = NBOX; const NT = NTRI; const NP = NPLACE; const NL = NLAMP; const FAR = 1e9;
var<private> seed: u32; var<private> turn = 0u; var<private> own_seed = 0u; var<private> bare = false; var<private> far = 0.0; // without a camera; how far off the first thing is
fn rnd() -> f32 { seed = seed * 747796405u + 2891336453u; let w = ((seed >> ((seed >> 28u) + 4u)) ^ seed) * 277803737u; return f32((w >> 22u) ^ w) * (1.0 / 4294967296.0); }
/// Two lots that spread evenly from one turn to the next, so that a few of them do the work of many.
fn lots(k: u32) -> vec2f { let h = mixh(own_seed ^ (k * 7919u + 1u)); return vec2f(vec2u(h, mixh(h)) + turn * vec2u(3242174889u, 2447445414u)) / 4294967296.0; }
fn mixh(v: u32) -> u32 { let s = v * 747796405u + 2891336453u; let w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u; return (w >> 22u) ^ w; }
fn h2(p: vec2f) -> f32 { return f32(mixh((bitcast<u32>(i32(floor(p.x))) * 7919u) ^ mixh(bitcast<u32>(i32(floor(p.y))) + 91u)) >> 8u) / 16777216.0; }
fn vn(p: vec2f) -> f32 { let f = fract(p); let q = f * f * (3.0 - 2.0 * f); let i = floor(p); return mix(mix(h2(i), h2(i + vec2f(1, 0)), q.x), mix(h2(i + vec2f(0, 1)), h2(i + vec2f(1, 1)), q.x), q.y); }
fn lum(c: vec3f) -> f32 { return dot(c, vec3f(0.299, 0.587, 0.114)); }
fn gs() -> vec2f { let r = sqrt(-2.0 * log(max(rnd(), 1e-7))); let a = 2.0 * PI * rnd(); return r * vec2f(cos(a), sin(a)); }
fn pack(c: vec3f) -> u32 { // three numbers sharing an exponent, rounded by chance so that small steps are not lost
  let m = max(max(c.r, c.g), max(c.b, 1e-9)); let e = clamp(floor(log2(m)) + 16.0, 0.0, 31.0); let q = exp2(e - 24.0); let v = vec3u(min(floor(c / q + vec3f(rnd(), rnd(), rnd())), vec3f(511.0))); return v.r | (v.g << 9u) | (v.b << 18u) | (u32(e) << 27u); }
fn unpack(v: u32) -> vec3f { return vec3f(f32(v & 511u), f32((v >> 9u) & 511u), f32((v >> 18u) & 511u)) * exp2(f32(v >> 27u) - 24.0); }

// ---------- Rays ----------
fn boxhit(i: u32, o: vec3f, inv: vec3f, d: vec3f, best: ptr<function, Hit>) {
  let b0 = boxes[i * 4u]; let b1 = boxes[i * 4u + 1u]; let a = (b0.xyz - o) * inv; let b = (b1.xyz - o) * inv; let lo = min(a, b); let hi = max(a, b); let t0 = max(max(lo.x, lo.y), lo.z); let t1 = min(min(hi.x, hi.y), hi.z); if (t1 < max(t0, 0.0) || t0 > (*best).t) { return; }
  if (b0.w > 255.5) { // an upright cylinder
    let c = (b0.xz + b1.xz) * 0.5; let r = (b1.x - b0.x) * 0.5; let e = o.xz - c; let A = dot(d.xz, d.xz); let B = dot(e, d.xz); let C = dot(e, e) - r * r; let D = B * B - A * C; if (D < 0.0) { return; }
    let ts = (-B - sqrt(D)) / max(A, 1e-12); let y = o.y + d.y * ts; if (ts > 1e-4 && ts < (*best).t && y > b0.y && y < b1.y) { let q = e + d.xz * ts; (*best) = Hit(ts, i, fract(atan2(q.y, q.x) / (2.0 * PI) + 1.0), (y - b0.y) / (b1.y - b0.y), 0u); return; }
    let tc = select(a.y, b.y, d.y < 0.0); let q = e + d.xz * tc; if (tc > 1e-4 && tc < (*best).t && dot(q, q) < r * r) { (*best) = Hit(tc, i, (q.y + r) / (2.0 * r), (q.x + r) / (2.0 * r), select(2u, 3u, d.y < 0.0)); } return;
  }
  if (t0 < 1e-4) { return; } let ax = select(select(2u, 1u, lo.y >= lo.x && lo.y >= lo.z), 0u, lo.x >= lo.y && lo.x >= lo.z); let p = (o + d * t0 - b0.xyz) / (b1.xyz - b0.xyz); (*best) = Hit(t0, i, p[(ax + 1u) % 3u], p[(ax + 2u) % 3u], ax * 2u + select(0u, 1u, d[ax] < 0.0));
}
fn trihit(i: u32, o: vec3f, d: vec3f, best: ptr<function, Hit>, base: u32) {
  let j = i * 4u; let a = verts[tris[j] * 2u].xyz; let e1 = verts[tris[j + 1u] * 2u].xyz - a; let e2 = verts[tris[j + 2u] * 2u].xyz - a; let p = cross(d, e2); let q = dot(e1, p); if (abs(q) < 1e-12) { return; } let s = o - a; let x = dot(s, p) / q; if (x < 0.0 || x > 1.0) { return; } let r = cross(s, e1); let y = dot(d, r) / q; if (y < 0.0 || x + y > 1.0) { return; } let t = dot(e2, r) / q; if (t > 1e-4 && t < (*best).t) { (*best) = Hit(t, NB + i, x, y, base); }
}
fn walk(root: u32, o: vec3f, d: vec3f, best: ptr<function, Hit>, base: u32) {
  let inv = 1.0 / select(d, vec3f(1e-9), abs(d) < vec3f(1e-9)); var st: array<u32, 28>; var n = 0u; var at = root;
  loop { let a = nodes[at * 2u]; let b = nodes[at * 2u + 1u];
    if (b.w > 0.5) { let s = u32(a.w); for (var i = s; i < s + u32(b.w); i++) { let q = tris[NT * 4u + i]; if (q < NB) { boxhit(q, o, inv, d, best); } else { trihit(q - NB, o, d, best, base); } } if (n == 0u) { return; } n--; at = st[n]; continue; }
    let l = u32(a.w); let tl = slab(l, o, inv, (*best).t); let tr = slab(l + 1u, o, inv, (*best).t);
    if (tl < FAR && tr < FAR) { let near = select(l + 1u, l, tl < tr); st[n] = 2u * l + 1u - near; n = min(n + 1u, 27u); at = near; } else if (tl < FAR) { at = l; } else if (tr < FAR) { at = l + 1u; } else { if (n == 0u) { return; } n--; at = st[n]; } }
}
fn slab(i: u32, o: vec3f, inv: vec3f, t: f32) -> f32 { let a = (nodes[i * 2u].xyz - o) * inv; let b = (nodes[i * 2u + 1u].xyz - o) * inv; let lo = min(a, b); let hi = max(a, b); let t0 = max(max(lo.x, lo.y), max(lo.z, 0.0)); let t1 = min(min(hi.x, hi.y), min(hi.z, t)); return select(FAR, t0, t0 <= t1); }
/// What a ray meets first. The one who walks here is asked apart, for he moves.
fn trace(o: vec3f, d: vec3f, tm: f32, who: bool) -> Hit {
  var h = Hit(tm, 0xffffffffu, 0.0, 0.0, 0u); walk(0u, o, d, &h, 0u);
  if (who && u[21].x > 0.5) { let w = u[20]; let c = cos(w.w); let s = sin(w.w); let q = o - w.xyz; let lo = vec3f(c * q.x - s * q.z, q.y / u[21].w, s * q.x + c * q.z); let k3 = vec3f(1.0, 1.0 / u[21].w, 1.0); let ld = vec3f(c * d.x - s * d.z, d.y, s * d.x + c * d.z) * k3; if (slab(u32(u[21].y), lo, 1.0 / select(ld, vec3f(1e-9), abs(ld) < vec3f(1e-9)), h.t) < FAR) { walk(u32(u[21].y), lo, ld, &h, 1u); } }
  return h;
}
/// What is there: color, light of its own, which way it faces, how rough and how shiny.
fn surf(h: Hit, o: vec3f, d: vec3f) -> Surf {
  var s = Surf(vec3f(0.5), vec3f(0), vec3f(0, 1, 0), 0.6, 0.0, 15u); let p = o + d * h.t;
  if (h.id >= NB) {
    let j = (h.id - NB) * 4u; let c = 1.0 - h.a - h.b; let g = cross(verts[tris[j + 1u] * 2u].xyz - verts[tris[j] * 2u].xyz, verts[tris[j + 2u] * 2u].xyz - verts[tris[j] * 2u].xyz); var n = verts[tris[j] * 2u + 1u].xyz * c + verts[tris[j + 1u] * 2u + 1u].xyz * h.a + verts[tris[j + 2u] * 2u + 1u].xyz * h.b; if (dot(n, n) < 1e-6) { n = g; }
    if (h.f == 1u) { let w = u[20].w; let q = n; n = vec3f(cos(w) * q.x + sin(w) * q.z, q.y, -sin(w) * q.x + cos(w) * q.z); } n = normalize(n); if (dot(n, d) > 0.0) { n = -n; } let m = u[64u + tris[j + 3u]]; s.n = n; s.al = m.rgb; s.ro = fract(m.w); s.sp = select(0.04, 0.6, m.w >= 1.0); if (m.w < 1.0 && s.ro > 0.45) { s.sp = 0.0; }
    if (h.f == 1u) { let w = u[20].w; let e = p - u[20].xyz; let l = vec3f(cos(w) * e.x - sin(w) * e.z, e.y / u[21].w, sin(w) * e.x + cos(w) * e.z); if (u[23].w > 0.5) { s.al = vec3f(0.022, 0.02, 0.02); s.ro = 0.7; s.sp = 0.0; } if (l.z > 0.05 && length(vec2f(abs(l.x) - 0.031, l.y - 1.672)) < 0.0105) { s.g = 14u; } } /* an eye sends light back where it came from */
    return s;
  }
  let b0 = boxes[h.id * 4u]; let b1 = boxes[h.id * 4u + 1u]; let tag = u32(b1.w); let m = u32(b0.w) & 255u; s.g = tag & 15u; let sg = (tag >> 4u) & 63u;
  if (b0.w > 255.5 && h.f == 0u) { let c = (b0.xz + b1.xz) * 0.5; s.n = normalize(vec3f(p.x - c.x, 0.0, p.z - c.y)); } else { s.n = vec3f(0); s.n[h.f >> 1u] = select(-1.0, 1.0, (h.f & 1u) == 1u); }
  let q = select(select(p.xy, p.zy, abs(s.n.x) > 0.5), p.xz, abs(s.n.y) > 0.5);
  switch m {
    case 0u: { let c = q / 0.42; let f = abs(fract(c) - 0.5); let i = floor(c); let e = vn(q * 34.0) * 0.6 + h2(q * 160.0) * 0.4; let bandx = abs(q.x); var a = mix(vec3f(0.60, 0.52, 0.41), vec3f(0.70, 0.63, 0.52), e); if (bandx > 3.4 && bandx < 4.6 && abs(q.y) > 11.0) { a = mix(vec3f(0.42, 0.22, 0.17), vec3f(0.52, 0.29, 0.22), e); } let r = fract((i + 0.5) / 6.0) * 6.0; if (u32(r.x) == 2u && u32(r.y) == 2u && f.x + f.y < 0.5) { a = vec3f(0.07, 0.24, 0.24); }
      let gr = step(0.485, max(f.x, f.y)); s.al = mix(a, vec3f(0.22, 0.19, 0.16), gr); let dirt = vn(q * 0.7) * vn(q * 2.3); s.al *= 0.9 - 0.25 * dirt; s.ro = 0.05 + 0.14 * dirt + gr * 0.4; s.sp = 0.045 * (1.0 - gr); let w = vec2f(h2(i), h2(i + 37.0)) - 0.5; s.n = normalize(vec3f(w.x * 0.006, 1.0, w.y * 0.006)); }
    case 1u: { let c = q / vec2f(0.6, 1.2); let f = abs(fract(c) - 0.5) * vec2f(0.6, 1.2); let e = step(min(0.3 - f.x, 0.6 - f.y), 0.014); let sp = h2(q * 90.0); let i = floor(c); s.al = mix(vec3f(0.74, 0.72, 0.66) * (1.0 - 0.18 * step(0.86, sp)), vec3f(0.55), e); let st = h2(i + 5.0); if (st > 0.93) { let r = length(fract(c) - vec2f(0.4, 0.6)); s.al *= mix(vec3f(0.62, 0.48, 0.32), vec3f(1), smoothstep(0.1, 0.35, r + 0.1 * vn(q * 9.0))); } if (st < 0.012) { s.al = vec3f(0.01); } }
    case 2u: { s.al = vec3f(0.66, 0.58, 0.47) * (0.93 + 0.07 * vn(q * 5.0)); if (q.y < 0.14 && abs(s.n.y) < 0.5) { s.al = vec3f(0.12, 0.09, 0.08); } }
    case 3u: { let g = vn(vec2f(q.x * 3.0, q.y * 60.0)); s.al = mix(vec3f(0.24, 0.13, 0.07), vec3f(0.38, 0.22, 0.12), g); s.ro = 0.35; s.sp = 0.03; }
    case 4u: { let y = fract(q.y / 0.085); s.al = vec3f(0.42, 0.43, 0.43) * (0.85 + 0.15 * vn(q * vec2f(0.8, 3.0))) * mix(1.0, 0.45, step(0.9, y)); s.n = normalize(s.n + vec3f(0, (y - 0.5) * 0.9, 0)); s.ro = 0.4; s.sp = 0.12; }
    case 5u: { s.al = vec3f(0.0); s.ro = 0.0; s.sp = 0.04; }
    case 6u: { s.al = vec3f(0.035, 0.035, 0.04); s.ro = 0.3; s.sp = 0.04; }
    case 7u: { s.al = vec3f(0.6); if (s.g < 8u && h.f == 2u) { let w = fract(p.x / 0.6 + 0.5); s.em = vec3f(1.0) * (0.8 + 0.2 * abs(sin(w * 6.2832))); } }
    case 8u: { let r = cross(-s.n, vec3f(0, 1, 0)); let c = (b0.xyz + b1.xyz) * 0.5; let e = b1.xyz - b0.xyz; let l = abs(dot(e, r)); let v = vec2f(dot(p - c, r) / l + 0.5, 0.5 - (p.y - c.y) / e.y); if (l > 0.5 && abs(s.n.y) < 0.5) { let t = textureSampleLevel(signs, smp, (vec2f(f32(sg & 1u), f32(sg >> 1u)) + clamp(v, vec2f(0.004, 0.03), vec2f(0.996, 0.97))) / vec2f(2, 16), 0.0); s.al = mix(vec3f(0.045), t.rgb * 0.6 + 0.12, t.a); if (s.g < 8u) { s.em = t.rgb * t.a + vec3f(0.01); } } else { s.al = vec3f(0.05); } }
    case 9u: { s.al = vec3f(0.36, 0.26, 0.11); s.ro = 0.25; s.sp = 0.5; }
    case 10u: { let c = q * 2.2; let f = fract(c) - 0.5; let i = u32(h2(floor(c)) * 6.0); s.al = vec3f(0.09, 0.05, 0.13); if (i == 1u && length(f) < 0.32 && length(f) > 0.2) { s.al = vec3f(0.05, 0.42, 0.42); } if (i == 2u && abs(f.x + f.y) < 0.07) { s.al = vec3f(0.62, 0.17, 0.3); } if (i == 3u && abs(f.y - 0.15 * sin(f.x * 18.0)) < 0.05) { s.al = vec3f(0.65, 0.5, 0.12); } s.al *= 0.75 + 0.5 * h2(q * 210.0); s.ro = 1.0; }
    case 11u: { var w = q; if (b0.w > 255.5) { w = vec2f(h.a * PI * (b1.x - b0.x), p.y); if (h.f != 0u) { w = p.xz; } } w /= vec2f(0.22, 0.075); w.x += 0.5 * f32(i32(floor(w.y)) & 1); let f = abs(fract(w) - 0.5); let gr = step(0.5, max(f.x + 0.03, f.y + 0.08)); s.al = mix(mix(vec3f(0.30, 0.12, 0.08), vec3f(0.44, 0.2, 0.13), h2(w)), vec3f(0.4, 0.37, 0.33), gr); s.ro = 0.8; }
    case 12u: { s.al = vec3f(0.02, 0.05, 0.055); s.ro = 0.02; s.sp = 0.03; let t = u[21].z; let a = p.xz * 5.0; s.n = normalize(vec3f((vn(a + t * 0.6) - vn(a.yx - t * 0.5)) * 0.07, 1.0, (vn(a * 1.3 - t * 0.4) - 0.5) * 0.07)); let c = length(p.xz) ; if (h2(p.xz * 9.0) > 0.93 && c > 1.0) { s.al = vec3f(0.3, 0.2, 0.08); } }
    case 13u: { s.al = vec3f(0.72, 0.68, 0.6); if (p.y > 2.05 && p.y < 2.35) { s.al = vec3f(0.06, 0.42, 0.43); } if (p.y > 1.8 && p.y < 1.95) { s.al = vec3f(0.72, 0.28, 0.36); } if (p.y < 0.15) { s.al = vec3f(0.1); } s.ro = 0.4; s.sp = 0.02; }
    case 14u: { let c = vec2f(q.x / 1.1, q.y); s.al = vec3f(0.45, 0.35, 0.22) * (0.8 + 0.2 * vn(q * 7.0)); if (abs(fract(c.x) - 0.5) > 0.485) { s.al *= 0.6; } }
    case 15u: { s.al = vec3f(0.0); s.em = vec3f(1.0); }
    case 16u: { s.al = vec3f(0.23, 0.24, 0.25) * select(1.0, 0.5, fract(q.x * 40.0) > 0.6); s.ro = 0.35; s.sp = 0.1; }
    case 17u: { var w = q / vec2f(0.4, 0.2); w.x += 0.5 * f32(i32(floor(w.y)) & 1); let f = abs(fract(w) - 0.5); s.al = vec3f(0.5, 0.52, 0.47) * (0.85 + 0.15 * vn(q * 6.0)); if (abs(s.n.y) < 0.5) { s.al *= 1.0 - 0.3 * step(0.48, max(f.x, f.y * 0.98)); if (q.y < 1.1) { s.al *= vec3f(0.45, 0.6, 0.55); } } else { s.al *= 0.7; } s.ro = 0.6; s.sp = 0.01; }
    case 18u: { s.al = vec3f(0.36, 0.09, 0.07); s.ro = 0.4; s.sp = 0.03; }
    case 19u: { let i = h.id; s.al = vec3f(0.18 + 0.5 * f32(mixh(i) & 255u) / 255.0, 0.15 + 0.45 * f32(mixh(i + 9u) & 255u) / 255.0, 0.14 + 0.45 * f32(mixh(i + 77u) & 255u) / 255.0); if (fract(q.y * 7.0) > 0.7) { s.al *= 1.4; } s.ro = 0.5; }
    case 20u: { let c = q / 0.15; let f = abs(fract(c) - 0.5); let i = floor(c); let gr = step(0.482, max(f.x, f.y)); s.al = mix(vec3f(0.80, 0.83, 0.81) * (0.94 + 0.06 * h2(i)), vec3f(0.5, 0.53, 0.5), gr); let w = vec2f(h2(i), h2(i + 37.0)) - 0.5; s.n = normalize(s.n + 0.012 * select(select(vec3f(w, 0.0), vec3f(0.0, w), abs(s.n.x) > 0.5), vec3f(w.x, 0.0, w.y), abs(s.n.y) > 0.5)); s.ro = 0.08 + gr * 0.5; s.sp = 0.05 * (1.0 - gr); if (q.y < 0.3 && abs(s.n.y) < 0.5) { s.al *= mix(vec3f(0.6, 0.8, 0.72), vec3f(1), smoothstep(-0.1, 0.3, q.y + 0.1 * vn(q * 6.0))); } }
    case 21u: { let c = q / vec2f(0.46, 0.46); let i = floor(c); let f = fract(c) - 0.5; let r = length(f + select(vec2f(0.5), vec2f(-0.5), (i32(i.x + i.y) & 1) == 0)); let z = fract(r * 3.0); var a = select(vec3f(0.24, 0.035, 0.03), vec3f(0.42, 0.17, 0.035), z > 0.55); if (z > 0.48 && z < 0.55) { a = vec3f(0.5, 0.42, 0.24); } if (abs(q.x - floor(q.x / 60.0 + 0.5) * 60.0) > 0.95 && abs(q.x - floor(q.x / 60.0 + 0.5) * 60.0) < 1.12) { a = vec3f(0.12, 0.02, 0.02); } s.al = a * (0.7 + 0.5 * h2(q * 190.0)) * (0.85 + 0.15 * vn(q * 1.7)); s.ro = 1.0; }
    case 22u: { if (q.y < 0.86) { let b = fract(q.x / 0.4); s.al = vec3f(0.30, 0.17, 0.09) * (0.8 + 0.2 * vn(vec2f(q.x * 50.0, q.y * 3.0))) * select(1.0, 0.45, b < 0.03 || abs(q.y - 0.8) < 0.012); s.ro = 0.35; s.sp = 0.02; } else { let c = vec2f(q.x / 0.32, q.y / 0.4); let i = floor(c); var f = fract(c) - 0.5; let k2 = abs(f.x) * (1.4 + sin(f.y * 12.0)) + abs(f.y) * 0.55; s.al = mix(vec3f(0.46, 0.36, 0.15), vec3f(0.60, 0.50, 0.25), step(0.27, k2)) * (0.9 + 0.1 * vn(q * 4.0)); if (abs(k2 - 0.27) < 0.02) { s.al *= 0.62; } let st = vn(q * vec2f(0.6, 0.5) + 3.0); s.al *= 1.0 - 0.35 * smoothstep(0.62, 0.9, st); s.ro = 0.7; } }
    case 23u: { s.al = vec3f(0.0); s.ro = 0.0; s.sp = 0.03; let t = u[21].z; let a = p.xz * 2.1; s.n = normalize(vec3f((vn(a + t * 0.33) - vn(a.yx * 1.3 - t * 0.27)) * 0.045, 1.0, (vn(a * 1.4 - t * 0.21) - vn(a.yx + t * 0.3)) * 0.045)); }
    case 24u: { s.al = mix(vec3f(0.05, 0.20, 0.045), vec3f(0.10, 0.32, 0.07), h2(q * 130.0)) * (0.85 + 0.15 * vn(q * 1.3)); if (fract(q.x / 4.0) < 0.004 && s.n.y > 0.5) { s.al *= 0.4; } s.ro = 1.0; }
    case 25u: { let y = fract(q.y / 0.16); s.al = vec3f(0.62, 0.61, 0.54) * mix(1.0, 0.45, step(0.92, y)) * (0.93 + 0.07 * vn(q * vec2f(1.0, 9.0))); s.n = normalize(s.n + vec3f(0.0, 0.12 * (0.5 - y), 0.0)); s.ro = 0.6; }
    case 26u: { let y = select(q.y / 9.0, 1.0, s.n.y < -0.5); let c = q * vec2f(0.13, 0.3); let v = vn(c) * 0.55 + vn(c * 2.3) * 0.3 + vn(c * 5.1) * 0.15; s.al = mix(mix(vec3f(0.52, 0.62, 0.70), vec3f(0.16, 0.30, 0.56), clamp(y, 0.0, 1.0)), vec3f(0.78, 0.77, 0.74), smoothstep(0.5, 0.74, v)); let e = abs(fract(q / 3.0) - 0.5); if (max(e.x, e.y) > 0.497) { s.al *= 0.55; } s.ro = 0.8; } /* a sky in panels, and the seams show */
    case 27u: { let c = (b0.xyz + b1.xyz) * 0.5; let v = (p - c) / (b1.xyz - b0.xyz); let x = select(v.x, v.z, abs(s.n.x) > 0.5); s.al = vec3f(0.035, 0.04, 0.05); s.ro = 0.04; s.sp = 0.05; if (abs(x) < 0.03 || abs(v.y) < 0.03) { s.al = vec3f(0.6, 0.58, 0.52); s.sp = 0.0; } else if (s.g < 8u) { s.em = vec3f(0.55 + 0.35 * v.y) * (0.75 + 0.25 * sin(x * 90.0)) * select(1.0, 0.35, abs(x) > 0.33); } }
    case 28u: { s.al = vec3f(0.075, 0.075, 0.08) * (0.7 + 0.6 * h2(q * 120.0)); if (abs(q.y) < 0.07 && fract(q.x / 4.0) < 0.5) { s.al = vec3f(0.55, 0.45, 0.12); } s.ro = 0.9; }
    default: {}
  }
  return s;
}
fn isglass(h: Hit) -> bool { if (h.id >= NB) { return false; } let m = u32(boxes[h.id * 4u].w); return m == 5u || m == 23u; }
/// How much infrared a paint sends back: dyes that swallow colors let it through to the white below, soot does not.
fn ired(a: vec3f) -> f32 { let m = max(a.r, max(a.g, a.b)); let l = min(a.r, min(a.g, a.b)); return mix(m, 0.72, 0.08 + 0.62 * clamp((m - l) / max(m, 0.02), 0.0, 1.0)); }
fn dims(i: u32, f: u32) -> vec2u { let e = boxes[i * 4u + 1u].xyz - boxes[i * 4u].xyz; let fine = f32(u32(boxes[i * 4u + 1u].w) >> 10u); let a = f >> 1u; var l = vec2f(e[(a + 1u) % 3u], e[(a + 2u) % 3u]); if (boxes[i * 4u].w > 255.5 && f == 0u) { l = vec2f(e.x * 3.14159, e.y); } return max(vec2u(ceil(l * fine - 1e-4)) + 1u, vec2u(2)); }
fn at(i: u32, f: u32) -> i32 { if (f < 4u) { return i32(boxes[i * 4u + 2u][f]); } return i32(boxes[i * 4u + 3u][f - 4u]); }
fn nw(q: u32) -> vec4f { return vec4f(unpack(now[q]), bitcast<f32>(now[NP + q])); }
/// The stored places around what was hit, and how much each counts.
struct Near { q: vec4u, w: vec4f }
fn around(h: Hit) -> Near {
  if (h.id >= NB) { let j = (h.id - NB) * 4u; return Near(vec4u(u32(verts[tris[j] * 2u].w), u32(verts[tris[j + 1u] * 2u].w), u32(verts[tris[j + 2u] * 2u].w), 0u), vec4f(1.0 - h.a - h.b, h.a, h.b, 0.0)); }
  let o = at(h.id, h.f); if (o < 0) { return Near(vec4u(0), vec4f(0)); } let n = dims(h.id, h.f); let g = clamp(vec2f(h.a, h.b), vec2f(0), vec2f(1)) * vec2f(n - 1u); let i = min(vec2u(g), n - 2u); let f = g - vec2f(i); let q = u32(o) + i.y * n.x + i.x; return Near(vec4u(q, q + 1u, q + n.x, q + n.x + 1u), vec4f((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y));
}
/// The light that falls on what was hit, from everywhere, as a mean brightness; its infrared comes last.
fn light(h: Hit) -> vec4f { let a = around(h); return nw(a.q.x) * a.w.x + nw(a.q.y) * a.w.y + nw(a.q.z) * a.w.z + nw(a.q.w) * a.w.w; }
// The places are too far apart for the shade under a bench. So each also keeps how open it is: 1 where nothing is near, and less where things are, by their paint.
// A ray from the very spot that is seen says how open that spot is, and the stored light is scaled by the difference.
const REACH = 1.2;
fn openat(h: Hit, o: vec3f, d: vec3f) -> vec3f { if (h.t >= REACH || isglass(h)) { return vec3f(1); } let k2 = h.t * h.t / (REACH * REACH); return mix(surf(h, o, d).al, vec3f(1), k2 * k2); }
fn facing(h: Hit, n: vec3f) -> vec3f { if (h.id >= NB || (boxes[h.id * 4u].w > 255.5 && h.f == 0u)) { return n; } var m = vec3f(0); m[h.f >> 1u] = select(-1.0, 1.0, (h.f & 1u) == 1u); return m; }
fn shade(h: Hit, p: vec3f, n: vec3f) -> vec4f {
  let a = around(h); let s = unpack(now[2u * NP + a.q.x]) * a.w.x + unpack(now[2u * NP + a.q.y]) * a.w.y + unpack(now[2u * NP + a.q.z]) * a.w.z + unpack(now[2u * NP + a.q.w]) * a.w.w; if (min(s.r, min(s.g, s.b)) > 0.985 && (u[21].x < 0.5 || distance(p, u[20].xyz) > REACH + 0.5)) { return vec4f(1); }
  let m = facing(h, n); let o = p + m * 0.004; var c = vec3f(0); let k2 = select(1u, 2u, bare); /* a chip has grain enough of its own */ for (var i = 0u; i < k2; i++) { let d = domeof(m, fract(lots(0u) + f32(i) * 0.5)); c += openat(trace(o, d, REACH, true), o, d) / f32(k2); } let r = min(c / max(s, vec3f(0.15)), vec3f(2.5)); return vec4f(r, dot(r, vec3f(1.0 / 3.0)));
}
fn frame(n: vec3f) -> mat3x3f { let s = select(-1.0, 1.0, n.z >= 0.0); let a = -1.0 / (s + n.z); let b = n.x * n.y * a; return mat3x3f(vec3f(1.0 + s * n.x * n.x * a, s * b, -s * n.x), vec3f(b, s + n.y * n.y * a, -n.y), n); }
fn dome(n: vec3f) -> vec3f { return domeof(n, vec2f(rnd(), rnd())); }
fn domeof(n: vec3f, q: vec2f) -> vec3f { let r = sqrt(q.x); let a = 2.0 * PI * q.y; return frame(n) * vec3f(r * cos(a), r * sin(a), sqrt(max(1.0 - r * r, 0.0))); }
fn burn(g: u32) -> vec3f { if (g > 7u) { return vec3f(0); } return u[10u + g].rgb * u[8u + (g >> 2u)][g & 3u]; }

/// The same, with its infrared.
fn burn4(g: u32) -> vec4f { let b = burn(g); if (g > 7u) { return vec4f(0); } return vec4f(b, lum(b) * u[10u + g].w); }

// ---------- The mall's light ----------
/// The lamps' light at a place. In each group one lamp is picked by how much it would give, and whether anything stands in between is asked for that one. A group that is out of sight then takes no turns from one that is not.
fn lampat(p: vec3f, n: vec3f, s: ptr<function, array<vec3f, 8>>, share: f32) {
  var sum: array<f32, 8>; var best: array<vec3f, 8>; var bp: array<vec3f, 8>; var pw: array<f32, 8>; const TRY = min(NL, 64u); let first = u32(rnd() * f32(NL));
  for (var i = 0u; i < TRY; i++) { let id = own[NP + (first + i) % NL]; let b0 = boxes[id * 4u]; let b1 = boxes[id * 4u + 1u]; let e = b1.xyz - b0.xyz; let mat = u32(b0.w) & 255u; let g = u32(b1.w) & 15u; var f = 2u;
    if (mat == 8u || mat == 27u) { let thin = select(2u, 0u, e.x < e.z); f = thin * 2u + select(0u, 1u, p[thin] > (b0[thin] + b1[thin]) * 0.5); }
    let ax = f >> 1u; let ab = vec2f(rnd(), rnd()); var v = vec3f(0); v[ax] = f32(f & 1u); v[(ax + 1u) % 3u] = ab.x; v[(ax + 2u) % 3u] = ab.y; let q = b0.xyz + v * e; var m = vec3f(0); m[ax] = select(-1.0, 1.0, (f & 1u) == 1u); let d = q - p; let r2 = max(dot(d, d), 0.0025); let l = d / sqrt(r2); let c = dot(n, l); let k = -dot(m, l); if (c <= 0.0 || k <= 0.0) { continue; }
    let em = surf(Hit(sqrt(r2), id, ab.x, ab.y, f), p, l).em; let area = e[(ax + 1u) % 3u] * e[(ax + 2u) % 3u]; let y = em * c * k / (r2 * PI) * area * f32(NL); let w = max(y.r, max(y.g, y.b)); if (w <= 0.0) { continue; } sum[g] += w; if (rnd() * sum[g] < w) { best[g] = y; pw[g] = w; bp[g] = q; } }
  for (var g = 0u; g < 8u; g++) {
    if (sum[g] <= 0.0) { continue; } let d = bp[g] - p; let r = length(d); let l = d / r; var o = p; var left = r - 0.02; var tr = 1.0; for (var j = 0u; j < 4u; j++) { let h = trace(o, l, left, false); if (h.id == 0xffffffffu) { break; } if (!isglass(h)) { tr = 0.0; break; } tr *= 0.86; o += l * (h.t + 0.03); left -= h.t + 0.03; if (left <= 0.0) { break; } }
    (*s)[g] += best[g] / pw[g] * (sum[g] / f32(TRY)) * tr * share; }
}
@compute @workgroup_size(64) fn bake(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= k.y) { return; } let q = k.x + id.x; seed = mixh(q ^ mixh(k.z * 7919u + 3u)); let w = own[q]; var p: vec3f; var n: vec3f;
  if (w >= 0x80000000u) { let v = w & 0x7fffffffu; p = verts[v * 2u].xyz; n = verts[v * 2u + 1u].xyz; p += n * 0.004; }
  else { let c = boxes[NB * 4u + w]; let i = u32(c.x); let f = u32(c.y); let r = q - u32(c.z); let nu = u32(c.w); let nn = dims(i, f); let a = f >> 1u; let b0 = boxes[i * 4u].xyz; let e = boxes[i * 4u + 1u].xyz - b0; let round = boxes[i * 4u].w > 255.5; var g = (vec2f(f32(r % nu), f32(r / nu)) + (vec2f(rnd(), rnd()) - 0.5) * 0.9) / vec2f(nn - 1u); g = clamp(g, vec2f(0.012), vec2f(0.988));
    if (round && f == 0u) { let t = g.x * 2.0 * PI; n = vec3f(cos(t), 0.0, sin(t)); p = vec3f(b0.x + e.x * 0.5, b0.y + g.y * e.y, b0.z + e.z * 0.5) + n * (e.x * 0.5 + 0.004); }
    else { n = vec3f(0); n[a] = select(-1.0, 1.0, (f & 1u) == 1u); var v = vec3f(0); v[a] = f32(f & 1u); v[(a + 1u) % 3u] = g.x; v[(a + 2u) % 3u] = g.y; p = b0 + v * e + n * 0.004; if (round) { let c2 = b0.xz + e.xz * 0.5; let l = length(p.xz - c2); if (l > e.x * 0.49) { let z = c2 + (p.xz - c2) * (e.x * 0.49 / l); p.x = z.x; p.z = z.y; } } } }
  var s: array<vec3f, 8>; var open = vec3f(0); const R = 12u; own_seed = mixh(q); for (var i = 0u; i < 2u; i++) { lampat(p, n, &s, f32(R) / 2.0); }
  for (var i = 0u; i < R; i++) { var o = p; turn = k.z * R + i; let d = domeof(n, lots(2u)); var tr = 1.0; for (var j = 0u; j < 4u; j++) { let h = trace(o, d, 200.0, false); if (j == 0u) { open += openat(h, o, d); } if (h.id == 0xffffffffu) { break; } if (isglass(h)) { tr *= 0.86; o += d * (h.t + 0.03); continue; }
      let x = surf(h, o, d); let al = x.al * (1.0 - x.sp) + x.sp * 0.7; var z = 0u;
      if (h.id >= NB) { let y = (h.id - NB) * 4u; let r = rnd(); z = u32(verts[tris[y + select(select(2u, 1u, r < h.a), 0u, r > h.a + h.b)] * 2u].w); } else { let a = at(h.id, h.f); if (a < 0) { break; } let m = dims(h.id, h.f); let g = vec2u(clamp(vec2f(h.a, h.b) * vec2f(m - 1u) + vec2f(rnd(), rnd()), vec2f(0), vec2f(m - 1u))); z = u32(a) + g.y * m.x + g.x; }
      for (var g = 0u; g < 8u; g++) { s[g] += unpack(lit[z * 8u + g]) * al * tr; } break; } }
  let mixw = max(1.0 / f32(k.z + 1u), 1.0 / 200.0); for (var g = 0u; g < 8u; g++) { let a = q * 8u + g; let old = select(vec3f(0), unpack(lit[a]), k.z > 0u); lit[a] = pack(mix(old, s[g] / f32(R), mixw)); }
  now[2u * NP + q] = pack(mix(select(vec3f(0), unpack(now[2u * NP + q]), k.z > 0u), open / f32(R), mixw));
}
@compute @workgroup_size(64) fn blend(@builtin(global_invocation_id) id: vec3u, @builtin(num_workgroups) nw: vec3u) {
  let q = id.y * nw.x * 64u + id.x; if (q >= NP) { return; } seed = mixh(q); var c = vec3f(0); var ir = 0.0; for (var g = 0u; g < 8u; g++) { let a = unpack(lit[q * 8u + g]); c += a * burn(g); ir += lum(a) * burn4(g).w; } now[q] = pack(c); now[NP + q] = bitcast<u32>(ir);
}

// ---------- The lens ----------
fn fres(c: f32, f0: f32) -> f32 { return f0 + (1.0 - f0) * pow(1.0 - clamp(c, 0.0, 1.0), 5.0); }
/// The lamps on the camera, at a place: a small hot bulb in a dish, which gives more infrared than light, and two diodes that give nothing else.
fn beams(p: vec3f, o: vec3f, fw: vec3f) -> vec4f {
  if (u[18].x + u[19].w <= 0.0) { return vec4f(0); } let v = o - p; let r2 = max(dot(v, v), 0.02); let c = dot(-normalize(v), fw); let s = smoothstep(u[18].y, 1.0, c); let q = exp2(-(1.0 - c) / (1.0 - u[18].z)) * step(0.0, c); let a = u[18].x * s * (0.25 + 0.75 * s) / r2; return vec4f(vec3f(1.0, 0.72, 0.45) * a, a * 1.9 + u[19].w * q / r2 * 14.0);
}
fn lamp(p: vec3f, n: vec3f, o: vec3f, fw: vec3f) -> vec4f { let l = o - p; let r = length(l); let c = max(dot(n, l) / r, 0.0); let e = beams(p, o, fw) * c; if (e.w < 1e-5) { return vec4f(0); } let h = trace(p + n * 0.004, l / r, r - 0.05, true); if (h.id != 0xffffffffu && !isglass(h)) { return vec4f(0); } return e; }
/// That light once more, off whatever it falls on: a ray picked from the beams lands somewhere, and that spot lights this one.
fn again(p: vec3f, n: vec3f, lo: vec3f, lf: vec3f) -> vec4f {
  let a = u[18].x > 0.0; let b = u[19].w > 0.0; if (!a && !b) { return vec4f(0); } let wide = 1.0 - u[18].y; let half = 1.0 - u[18].z; let pa = select(0.0, select(1.0, 0.5, b), a); var c = 1.0; let q2 = min(lots(1u), vec2f(0.9999999)); if (rnd() < pa) { c -= q2.x * wide; } else { c += log2(max(q2.x, 1e-6)) * half; } if (c <= 0.0) { return vec4f(0); }
  let pdf = (pa * select(0.0, 1.0 / wide, c > 1.0 - wide) + (1.0 - pa) * 0.693 * exp2(-(1.0 - c) / half) / half) / (2.0 * PI); let t = 2.0 * PI * q2.y; let s = sqrt(1.0 - c * c); let d = frame(lf) * vec3f(s * cos(t), s * sin(t), c); var o = lo; var tr = 1.0; var h = Hit(0.0, 0xffffffffu, 0.0, 0.0, 0u);
  for (var j = 0u; j < 3u; j++) { h = trace(o, d, 40.0, true); if (h.id == 0xffffffffu) { return vec4f(0); } if (!isglass(h)) { break; } tr *= 0.86; o += d * (h.t + 0.03); } if (isglass(h)) { return vec4f(0); }
  let q = o + d * h.t; let x = surf(h, o, d); let e = q - p; let r2 = dot(e, e); let r = sqrt(r2); let l = e / r; let w = max(dot(n, l), 0.0) * max(-dot(x.n, l), 0.0); if (w <= 0.0) { return vec4f(0); } let z = trace(p + n * 0.004, l, r - 0.02, true); if (z.id != 0xffffffffu && !isglass(z)) { return vec4f(0); }
  let al = x.al * (1.0 - x.sp) + x.sp * 0.7; let v = q - lo; return vec4f(al, ired(al)) * beams(q, lo, lf) * (max(dot(v, v), 0.02) * tr * w / (pdf * PI * max(r2, 0.3)));
}
/// What a mirror sends on to the chip when a polarizer is on the lens. Light that glances off glass, water, or wax mostly swings along the surface, and the filter passes only what swings along its own axis.
fn polar(F: f32, n: vec3f, d: vec3f, f0: f32) -> f32 {
  if (bare || u[59].x != 1.0) { return F; } let e = cross(d, n); if (dot(e, e) < 1e-6) { return F; } let r = (1.0 + sqrt(f0)) / (1.0 - sqrt(f0)); let c = abs(dot(n, d)); let g = sqrt(r * r - 1.0 + c * c); let a = (c - g) / (c + g); let b = (r * r * c - g) / (r * r * c + g); let s = a * a; let p = b * b;
  let up = u[26].xyz; let rt = u[25].xyz; let x = rt * sin(u[59].y) + up * cos(u[59].y); let k = dot(normalize(x - d * dot(x, d)), normalize(e)); return clamp(F * 2.0 * mix(p, s, k * k) / max(s + p, 1e-6), 0.0, 1.0);
}
fn see(o0: vec3f, d0: vec3f, lo: vec3f, lf: vec3f) -> vec4f {
  var L = vec4f(0); var first = vec4f(0); var o = o0; var d = d0; var w = vec4f(1); var qo: vec3f; var qd: vec3f; var qw = vec4f(0); var spare = true; let fog = u[23].z; let fine = u[4].y > 0.5;
  for (var pass_ = 0u; pass_ < 2u; pass_++) {
    for (var j = 0u; j < 5u; j++) {
      let h = trace(o, d, 200.0, true); if (h.id == 0xffffffffu) { break; } let p = o + d * h.t; let s = surf(h, o, d); let c = abs(dot(s.n, d)); if (pass_ + j == 0u) { far = h.t; }
      if (fog > 0.0) { /* somewhere along the way the air itself sends some of its light here */ let T = exp(-fog * h.t); let a = -log(1.0 - rnd() * (1.0 - T)) / fog; let dn = trace(o + d * a, vec3f(0, -1, 0), 12.0, false); if (dn.id != 0xffffffffu) { L += w * (1.0 - T) * light(dn) * 0.45; } /* the lamps light the air close to the lens most, so that is where most lots fall */ let A = atan(h.t / 0.2); let r = 0.2 * tan(rnd() * A); L += w * beams(o + d * r, lo, lf) * 0.045 * fog * exp(-fog * r) * (0.04 + r * r) * A / 0.2; w *= T; }
      if (isglass(h)) {
        if (u32(boxes[h.id * 4u].w) == 23u) { var F = fres(c, 0.02); if (pass_ == 0u) { F = polar(F, s.n, d, 0.02); } let n = select(s.n, -s.n, d.y > 0.0); if (spare) { spare = false; qo = p + n * 0.002; qd = reflect(d, n); qw = w * F; } w *= (1.0 - F) * vec4f(0.80, 0.94, 0.92, 0.6); let z = refract(d, n, select(0.75, 1.333, d.y > 0.0)); if (dot(z, z) < 0.5) { break; } d = z; o = p - n * 0.012; continue; }
        var F = min(2.0 * fres(c, 0.04), 1.0); if (pass_ == 0u) { F = polar(F, s.n, d, 0.04); } if (spare) { spare = false; qo = p - d * 0.002; qd = reflect(d, s.n); qw = w * F; } w *= (1.0 - F) * vec4f(0.9, 0.94, 0.92, 0.88); o = p + d * 0.03; continue; }
      var E = vec4f(0); if (h.id >= NB && h.f == 1u) { /* what moves keeps no light of its own: it borrows what falls on the floor under it and what comes back off the walls */ let o2 = p + s.n * 0.01; let dn = trace(o2, vec3f(0, -1, 0), 9.0, false); var fl = vec4f(0); if (dn.id != 0xffffffffu) { fl = light(dn); } let dd = dome(s.n); let g = trace(o2, dd, 60.0, false); if (g.id != 0xffffffffu) { let a = surf(g, o2, dd).al; E = vec4f(a, ired(a)) * light(g); } E = mix(E, fl, 0.5 + 0.5 * s.n.y); } else { E = light(h); if (fine && pass_ == 0u) { E *= shade(h, p, s.n); } }
      var e = E + lamp(p, s.n, lo, lf); if (fine && pass_ == 0u) { if (bare) { e += again(p, s.n, lo, lf); } else if ((turn & 1u) == 0u) { e += again(p, s.n, lo, lf) * 2.0; } } /* two rays, so every other one of the camera's */ L += w * (vec4f(s.al, ired(s.al)) * e + vec4f(s.em, lum(s.em)) * burn4(s.g)); if (s.g == 14u) { L += w * beams(p, lo, lf) * 90.0; } let me = select(vec4f(1), vec4f(s.al, lum(s.al)) * 2.0, s.sp > 0.3);
      if (spare && s.sp > 0.0 && s.ro > 0.2) { L += w * s.sp * e * me; } /* too rough for a mirror: it gives back the light around it */ if (spare && s.sp > 0.0 && s.ro <= 0.2) { spare = false; var F = fres(c, s.sp) * (1.0 - s.ro * 0.7); if (pass_ == 0u && s.sp < 0.3) { F = polar(F, s.n, d, s.sp); } let a = s.ro * s.ro; let g = gs() * a; let m = normalize(frame(s.n) * vec3f(g, 1.0)); qd = reflect(d, m); if (dot(qd, s.n) < 0.0) { qd = reflect(d, s.n); } qo = p + s.n * 0.002; qw = w * F * me; }
      break;
    }
    if (pass_ == 1u) { break; } first = L; if (spare || max(max(qw.r, qw.w), max(qw.g, qw.b)) < 0.002) { break; } spare = false; o = qo; d = qd; w = qw;
  }
  let cap = select(3.0 * u[3].z / u[3].x, 4.0 / aux[EYE + 1u], bare); return min(first, vec4f(cap * 3.0)) + min(max(L - first, vec4f(0)), vec4f(cap)); // one stray glint does not fill a cell
}
fn cam(t: f32, r: u32) -> vec3f { let a = clamp(t, 0.0, 0.9999) * 7.0; let i = u32(a); return mix(u[24u + i * 4u + r].xyz, u[28u + i * 4u + r].xyz, fract(a)); }
/// The chip's colors: cyan and yellow over magenta and green, read two rows at a time.
fn mosaic(c: vec3f, x: u32, row: u32) -> f32 { let a = (x & 1u) == 0u; let m = row & 3u; if (m == 0u || m == 2u) { return select(c.r + c.g, c.g + c.b, a); } let mg = c.r + c.b; return select(select(c.g, mg, m == 1u), select(mg, c.g, m == 1u), !a); }
@compute @workgroup_size(8, 8) fn shoot(@builtin(global_invocation_id) id: vec3u) {
  let W = u32(u[0].x); let H = u32(u[0].y); if (id.x >= W || id.y >= H) { return; } seed = mixh((id.y * W + (id.x >> 1u)) ^ bitcast<u32>(u[1].y)); /* neighbors draw the same lots, for their difference is taken for color */ let n = u32(u[1].x); var c = vec3f(0); var m = 0.0; let fld = u32(u[0].w);
  own_seed = mixh(id.y * W + (id.x >> 1u)); for (var i = 0u; i < n; i++) {
    turn = u32(u[1].y) * n + i; let row = id.y * 2u + fld + (i & 1u); let s = vec2f((f32(id.x) + rnd()) / f32(W) * 2.0 - 1.0, 1.0 - (f32(row) + rnd()) / u[0].z * 2.0); let r2 = dot(s * vec2f(1.0, 0.75), s * vec2f(1.0, 0.75)); let t = (f32(i) + rnd()) / f32(n);
    let o = cam(t, 0u); let rt = cam(t, 1u); let up = cam(t, 2u); let fw = cam(t, 3u); let e = s * (1.0 + u[2].z * r2) * vec2f(u[1].z, u[1].w);
    // The opening is a diamond of two blades; the glass knocked out of line leaves one side soft.
    var a = vec2f(rnd() - 0.5, rnd() - 0.5); a = vec2f(a.x + a.y, a.x - a.y) * 1.25 * u[2].y; let z = max(u[2].x * (1.0 + dot(s, u[23].xy)), 0.05); let f = fw * z + rt * e.x * z + up * e.y * z; let oo = o + rt * a.x + up * a.y; let d = normalize(o + f - oo);
    let v = see(oo, d, o + up * 0.05, fw); let l = min(v.rgb * u[57].rgb + v.w * u[57].w * u[22].z * 1.2, vec3f(4000.0)) * (1.0 - u[2].w * r2 * r2); /* the dyes over the cells do not stop infrared: every cell gets the same, so it has no color */ c += l; m += mosaic(l, id.x, row);
  }
  film[id.y * W + id.x] = vec4f(c, m) / f32(n);
}
// ---------- No camera ----------
// The place itself: light through a point, in the middle of the time the shutter is open. No glass, chip, or circuits. Each picture is mixed into the one before, moved to where things are now, so edges settle.
const EYE = 9200u; // the brightness it has got used to, and what that multiplies light by
fn into(c: vec3f) -> vec3f { let q = c * aux[EYE + 1u]; return q / (1.0 + max(q.r, max(q.g, q.b))); }
fn outof(c: vec3f) -> vec3f { return c / max(1.0 - max(c.r, max(c.g, c.b)), 0.002) / aux[EYE + 1u]; }
/// Which way a place in the picture lies, from corner to corner 0 to 1. Digital zoom counts as zoom.
fn toward(p: vec2f) -> vec3f { let s = vec2f(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0) * vec2f(1.0, 0.75) * u[1].z / u[56].x; return normalize(cam(0.5, 3u) + cam(0.5, 1u) * s.x + cam(0.5, 2u) * s.y); }
@compute @workgroup_size(8, 8) fn sight(@builtin(global_invocation_id) id: vec3u) {
  let W = u32(u[61].w); let H = u32(u[62].w); if (id.x >= W || id.y >= H) { return; } let i = id.y * W + id.x; seed = mixh(i ^ bitcast<u32>(u[1].y)); bare = true; far = 200.0; own_seed = mixh(i); turn = u32(u[1].y);
  let o = cam(0.5, 0u); let c = see(o, toward((vec2f(id.xy) + vec2f(rnd(), rnd())) / vec2f(f32(W), f32(H))), o + cam(0.5, 2u) * 0.05, cam(0.5, 3u)); film[i] = vec4f(c.rgb, far);
}
/// The last picture between its dots, without the blur of plain mixing.
fn before(p: vec2f, m: vec2f) -> vec3f {
  let q = p * m; let c = floor(q - 0.5) + 0.5; let f = q - c; let a = f * (-0.5 + f * (1.0 - 0.5 * f)); let b = 1.0 + f * f * (-2.5 + 1.5 * f); let g = f * f * (-0.5 + 0.5 * f); let e = 1.0 - a - g; let x = array<vec2f, 3>((c - 1.0) / m, (c + (e - b) / e) / m, (c + 2.0) / m); let w = array<vec2f, 3>(a, e, g);
  var s = vec3f(0); for (var i = 0u; i < 9u; i++) { let k2 = vec2u(i % 3u, i / 3u); s += textureSampleLevel(osd, smp, vec2f(x[k2.x].x, x[k2.y].y), 0.0).rgb * w[k2.x].x * w[k2.y].y; } return max(s, vec3f(0));
}
@compute @workgroup_size(8, 8) fn settle(@builtin(global_invocation_id) id: vec3u) {
  let m = vec2i(i32(u[61].w), i32(u[62].w)); let q = vec2i(id.xy); if (any(q >= m)) { return; } var a = vec3f(0); var b = vec3f(0); var z = 1e9; for (var y = -1; y < 2; y++) { for (var x = -1; x < 2; x++) { let e = clamp(q + vec2i(x, y), vec2i(0), m - 1); let v = film[e.y * m.x + e.x]; let c = into(v.rgb); a += c; b += c * c; z = min(z, v.w); } } a /= 9.0;
  var c = into(film[q.y * m.x + q.x].rgb); let p = cam(0.5, 0u) + toward((vec2f(q) + 0.5) / vec2f(m)) * z - u[60].xyz; let t = dot(p, u[63].xyz); let s = vec2f(dot(p, u[61].xyz), -dot(p, u[62].xyz) / 0.75) / (max(t, 1e-6) * u[60].w) * 0.5 + 0.5;
  if (t > 0.0 && all(s > vec2f(0)) && all(s < vec2f(1))) { let e = sqrt(max(b / 9.0 - a * a, vec3f(0))) * 1.5 + 0.002; c = mix(clamp(into(before(s, vec2f(m))), a - e, a + e), c, u[63].w); } textureStore(out, q, vec4f(outof(c), 1.0));
}
/// An eye gets used to how bright it is, in about a second and never all the way: a dark place looks darker than the hall with its lights on, which is at 2^-8.3.
@compute @workgroup_size(1) fn adapt() {
  let W = u32(u[61].w); let H = u32(u[62].w); var s = 0.0; for (var y = 0u; y < 48u; y++) { for (var x = 0u; x < 64u; x++) { s += pow(clamp(lum(film[((y * 2u + 1u) * H / 96u) * W + (x * 2u + 1u) * W / 128u].rgb), 1e-6, 1.0), 0.3); } }
  let v = log2(s / 3072.0) / 0.3; let was = aux[EYE]; let now_ = select(mix(was, v, 0.03), v, u[63].w >= 1.0); aux[EYE] = now_; aux[EYE + 1u] = 0.16 * exp2(8.3 - 0.6 * (clamp(now_, -13.0, 2.0) + 8.3));
}
// ---------- A filter that scatters ----------
// Part of the light leaves the filter at a small angle. On the chip that is a glow, wider the closer the zoom. It is worked out on a grid of four cells by two rows.
fn FW() -> u32 { return u32(u[0].x) / 4u; } fn FH() -> u32 { return u32(u[0].y) / 2u; }
fn soft(k: u32, x: u32, y: u32) -> u32 { return W_H_() + (k * FH() + y) * FW() + x; } fn W_H_() -> u32 { return u32(u[0].x) * 1200u + 48u * 36u; }
fn softat(k: u32, p: vec2f) -> vec3f { let q = clamp(p, vec2f(0), vec2f(f32(FW()) - 1.001, f32(FH()) - 1.001)); let i = vec2u(q); let f = q - vec2f(i); return mix(mix(film[soft(k, i.x, i.y)].rgb, film[soft(k, i.x + 1u, i.y)].rgb, f.x), mix(film[soft(k, i.x, i.y + 1u)].rgb, film[soft(k, i.x + 1u, i.y + 1u)].rgb, f.x), f.y); }
@compute @workgroup_size(8, 8) fn soften(@builtin(global_invocation_id) id: vec3u) { if (id.x >= FW() || id.y >= FH()) { return; } var c = vec3f(0); for (var y = 0u; y < 2u; y++) { for (var x = 0u; x < 4u; x++) { c += film[(id.y * 2u + y) * u32(u[0].x) + id.x * 4u + x].rgb; } } film[soft(0u, id.x, id.y)] = vec4f(c / 8.0, 0.0); }
fn spread(id: vec3u, from_: u32, to: u32, wide: f32, dir: vec2f) {
  if (id.x >= FW() || id.y >= FH()) { return; } let p = vec2f(id.xy); let m = vec2f(f32(FW()), f32(FH())) - 1.0; let st = max(wide * 3.0 / 24.0, 1.0); var c = vec3f(0); var w = 0.0; for (var i = -24; i <= 24; i++) { let r = f32(i) * st; let q = p + dir * r; if (any(q < vec2f(0)) || any(q > m)) { continue; } let g = exp(-0.5 * r * r / max(wide * wide, 0.01)); c += g * softat(from_, q); w += g; } film[soft(to, id.x, id.y)] = vec4f(c / w, 0.0);
}
/// Rows are taller than cells are wide, so a glow covers fewer of them.
fn tall() -> f32 { return f32(FH()) / (f32(FW()) * 0.75); }
@compute @workgroup_size(8, 8) fn near_x(@builtin(global_invocation_id) id: vec3u) { spread(id, 0u, 3u, u[58].y, vec2f(1, 0)); }
@compute @workgroup_size(8, 8) fn near_y(@builtin(global_invocation_id) id: vec3u) { spread(id, 3u, 1u, u[58].y * tall(), vec2f(0, 1)); }
@compute @workgroup_size(8, 8) fn far_x(@builtin(global_invocation_id) id: vec3u) { spread(id, 1u, 3u, u[58].z, vec2f(1, 0)); }
@compute @workgroup_size(8, 8) fn far_y(@builtin(global_invocation_id) id: vec3u) { spread(id, 3u, 2u, u[58].z * tall(), vec2f(0, 1)); }
/// Lines cut into the glass throw light to both sides of each: two sets of them make a star of four points.
@compute @workgroup_size(8, 8) fn star(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= FW() || id.y >= FH()) { return; } let p = vec2f(id.xy); let m = vec2f(f32(FW()), f32(FH())) - 1.0; let l = u[58].y; let st = max(l / 48.0, 0.7); var c = vec3f(0); var w = 0.0;
  for (var a = 0u; a < 4u; a++) { let t = u[59].y + f32(a) * PI * 0.5; let e = vec2f(cos(t), -sin(t) * tall()); for (var i = 1; i <= 48; i++) { let r = f32(i) * st; let g = 1.0 / (1.0 + r * r * 60.0 / (l * l)); w += g; let q = p + e * r; if (any(q < vec2f(0)) || any(q > m)) { continue; } c += g * softat(0u, q); } } film[soft(1u, id.x, id.y)] = vec4f(c / w, 0.0); film[soft(2u, id.x, id.y)] = vec4f(0);
}
/// What went straight through, and the glow over it.
@compute @workgroup_size(8, 8) fn glow(@builtin(global_invocation_id) id: vec3u) {
  let W = u32(u[0].x); let H = u32(u[0].y); if (id.x >= W || id.y >= H) { return; } let i = id.y * W + id.x; let row = id.y * 2u + u32(u[0].w); let p = (vec2f(id.xy) + 0.5) / vec2f(4, 2) - 0.5; let g = (softat(1u, p) * (1.0 - u[58].w) + softat(2u, p) * u[58].w) * u[58].x;
  film[i] = film[i] * (1.0 - u[58].x) + vec4f(g, 0.5 * (mosaic(g, id.x, row) + mosaic(g, id.x, row + 1u)));
}
// ---------- The chip ----------
const GW = 48u; const GH = 36u; const GA = 0u; const CO = 6912u; const ST = 8960u; // the glare's grid, the columns, what the camera measures
@compute @workgroup_size(8, 8) fn grid(@builtin(global_invocation_id) id: vec3u) { if (id.x >= GW || id.y >= GH) { return; } let W = u32(u[0].x); let H = u32(u[0].y); let a = id.xy * vec2u(W, H) / vec2u(GW, GH); let b = (id.xy + 1u) * vec2u(W, H) / vec2u(GW, GH); var c = vec3f(0); for (var y = a.y; y < b.y; y++) { for (var x = a.x; x < b.x; x++) { c += film[y * W + x].rgb; } } c /= f32((b.x - a.x) * (b.y - a.y)); let o = GA + (id.y * GW + id.x) * 4u; aux[o] = c.r; aux[o + 1u] = c.g; aux[o + 2u] = c.b; }
@compute @workgroup_size(64) fn cols(@builtin(global_invocation_id) id: vec3u) { let W = u32(u[0].x); let H = u32(u[0].y); if (id.x >= W) { return; } var c = 0.0; for (var y = 0u; y < H; y++) { c += film[y * W + id.x].w; } aux[CO + id.x] = c / f32(H); }
/// Light scattered in the glass: every bright thing leaves a little everywhere.
@compute @workgroup_size(8, 8) fn glare(@builtin(global_invocation_id) id: vec3u) { if (id.x >= GW || id.y >= GH) { return; } var c = vec3f(0); var w = 0.0; for (var y = 0u; y < GH; y++) { for (var x = 0u; x < GW; x++) { let d = vec2f(vec2i(vec2u(x, y)) - vec2i(id.xy)); let g = 1.0 / (0.6 + dot(d, d)); let o = GA + (y * GW + x) * 4u; c += g * vec3f(aux[o], aux[o + 1u], aux[o + 2u]); w += g; } } film[W_H() + id.y * GW + id.x] = vec4f(c / 11.0, 0.0); }
fn W_H() -> u32 { return u32(u[0].x) * u32(u[0].y); }
fn veil(p: vec2f) -> vec3f { let g = clamp(p * vec2f(f32(GW), f32(GH)) - 0.5, vec2f(0), vec2f(f32(GW) - 1.001, f32(GH) - 1.001)); let i = vec2u(g); let f = g - vec2f(i); let o = W_H() + i.y * GW + i.x; return mix(mix(film[o].rgb, film[o + 1u].rgb, f.x), mix(film[o + GW].rgb, film[o + GW + 1u].rgb, f.x), f.y); }
@compute @workgroup_size(8, 8) fn chip(@builtin(global_invocation_id) id: vec3u) {
  let W = u32(u[0].x); let H = u32(u[0].y); if (id.x >= W || id.y >= H) { return; } let i = id.y * W + id.x; seed = mixh(i ^ bitcast<u32>(u[1].y) ^ 0x5bd1e995u); let row = id.y * 2u + u32(u[0].w);
  let g = veil((vec2f(id.xy) + 0.5) / vec2f(f32(W), f32(H))) * u[18].w; let gm = 0.5 * (mosaic(g, id.x, row) + mosaic(g, id.x, row + 1u)); let hx = mixh(i * 31u + 7u); let hot = select(0.0, 40.0, (hx & 0xfffu) == 5u);
  if (u[56].w > 0.5) { three(i, id.x, veil((vec2f(id.xy) + 0.5) / vec2f(f32(W), f32(H))) * u[18].w, hx, hot); return; }
  let nf = u[19].y; let hold = W * 300u + GW * GH + i; var got = film[i].w * (1.0 - u[18].w) + gm;
  if (nf > 1.5) { /* the chip is not emptied every field; in between, a memory repeats the last picture */ got += film[hold].x; if (u[19].z < 0.5) { film[hold].x = got; film[i].w = film[hold].y; return; } film[hold].x = 0.0; }
  var e = got * u[3].x; e = min(e, u[3].z * 1.0); e += aux[CO + id.x] * u[3].x * u[3].w; // what leaks into the columns on the way out
  let dk = u[4].x * nf * (0.6 + 0.8 * f32(hx >> 24u) / 255.0 + hot); e += dk; let q = gs(); e += q.x * sqrt(max(e, 0.0)) + q.y * u[3].y; e = min(e, u[3].z * 1.1) - u[4].x * nf;
  film[hold].y = e / u[3].z * 1.75; film[i].w = e / u[3].z * 1.75; // a full well comes out as white, before the gain
}
/// Three chips behind a prism: each cell has a color to itself, and all of the light of that color.
fn three(i: u32, x: u32, g: vec3f, hx: u32, hot: f32) {
  let nf = u[19].y; let W = u32(u[0].x); let hold = W * 600u + GW * GH + i; var got = film[i].rgb * (1.0 - u[18].w) + g;
  if (nf > 1.5) { got += film[hold].rgb; if (u[19].z < 0.5) { let last = film[hold + W * 300u]; film[hold] = vec4f(got, 0.0); film[i] = last; return; } film[hold] = vec4f(0.0); }
  let dk = u[4].x * nf * (0.6 + 0.8 * f32(hx >> 24u) / 255.0 + hot); let q = vec4f(gs(), gs()); let n = vec3f(gs(), q.w); var e = min(got * u[3].x * 1.75, vec3f(u[3].z)) + aux[CO + x] * u[3].x * u[3].w + dk; e += q.xyz * sqrt(max(e, vec3f(0))) + n * u[3].y; e = (min(e, vec3f(u[3].z * 1.1)) - dk) / u[3].z;
  let v = vec4f(e, (e.r * 2.0 + e.g * 3.0 + e.b * 2.0) * 0.25); film[hold + W * 300u] = v; film[i] = v;
}
// ---------- The camera's circuits ----------
fn px(x: i32, y: i32) -> f32 { let W = i32(u[0].x); let H = i32(u[0].y); return film[clamp(y, 0, H - 1) * W + clamp(x, 0, W - 1)].w; }
fn yl(x: i32, y: i32) -> f32 { return (px(x, y) * 2.0 + px(x - 1, y) + px(x + 1, y)) * 0.25; }
/// The difference of neighbors is a color: red on one line, blue on the next. A delay line lends each the other's.
fn cd(x: i32, y: i32) -> f32 { var s = 0.0; var w = 0.0; let q = i32(u[6].x); for (var i = -q; i <= q; i++) { let g = 0.5 + 0.5 * cos(PI * f32(i) / f32(q + 1)); let sg = select(-1.0, 1.0, ((x + i) & 1) == 0); s += g * sg * px(x + i, y); w += g; } return 2.0 * s / w; }
fn curve(v: f32) -> f32 { let kn = u[6].y; var x = max(v, 0.0); if (x > kn) { x = kn + (1.0 - exp(-(x - kn) / max(1.12 - kn, 0.02))) * (1.12 - kn); } let g = u[4].w; return select(1.099 * pow(max(x, 1e-6), g) - 0.099, x * 4.5, x < 0.018); }
@compute @workgroup_size(8, 8) fn develop(@builtin(global_invocation_id) id: vec3u) {
  let W = u32(u[0].x); let H = u32(u[0].y); if (id.x >= W || id.y >= H) { return; } let x = i32(id.x); let y = i32(id.y); seed = mixh((id.y * W + id.x) ^ bitcast<u32>(u[1].y) ^ 0x1b873593u); let gain = u[4].z; let fld = i32(u[0].w);
  // What one cell and its neighbor hold makes 2R + 3G + 2B, the brightness. Their difference is 2B - G on one line and G - 2R on the next.
  let Y = yl(x, y) * 4.0 / 7.0; let c0 = cd(x, y) * 2.0; let c1 = cd(x, y - 1) + cd(x, y + 1); let blue = (y & 1) == 0; let B2 = select(c1, c0, blue); let R2 = -select(c0, c1, blue);
  let G = max((Y * 7.0 - R2 - B2) / 5.0, 0.0); var rgb = vec3f((R2 + G) * 0.5, G, (B2 + G) * 0.5) * vec3f(u[5].x, 1.0, u[5].y) * gain;
  if (u[56].w > 0.5) { rgb = film[y * i32(W) + x].rgb * vec3f(u[5].x, 1.0, u[5].y) * gain; }
  let hi = max(smoothstep(0.75, 1.0, Y * gain), smoothstep(0.7, 0.92, Y)); let yy = dot(rgb, vec3f(0.299, 0.587, 0.114)); rgb = mix(vec3f(yy), rgb, u[5].w * (1.0 - hi)); // past white the colors cannot be told, so they are let go
  let bw = Y * gain; rgb += bw - yy; if (u[19].x > 0.5) { rgb = vec3f(bw) * mix(vec3f(1), vec3f(0.42, 1.2, 0.5), u[22].y); } // fine detail comes from the brightness alone
  let dh = yl(x, y) * 2.0 - yl(x - 2, y) - yl(x + 2, y); let dv = yl(x, y) * 2.0 - yl(x, y - 1) - yl(x, y + 1); var d = (dh + dv) * 4.0 / 7.0 * gain; d = sign(d) * max(abs(d) - 0.012, 0.0); // sharpening, that leaves noise be
  let rip = u[7].x * sin(2.0 * PI * (u[7].y * f32(x) + u[7].z * f32(y) + u[7].w)); let nz = gs() * u[6].w; let add = d * u[5].z + rip + nz.x + u[6].z;
  var o = vec3f(curve(rgb.r), curve(rgb.g), curve(rgb.b)); o = (o + clamp(add, -0.3, 0.3)) * u[22].w; let t = textureLoad(osd, vec2i(x * i32(textureDimensions(osd).x) / i32(W), (y * 2 + fld) * i32(textureDimensions(osd).y) / i32(H * 2u)), 0); o = mix(o, t.rgb, t.a); let r = vec4f(clamp(o, vec3f(-0.05), vec3f(1.12)), 1.0); textureStore(out, vec2i(x, y * 2), r); textureStore(out, vec2i(x, y * 2 + 1), r);
}
/// How sharp the middle is, one row for each of 64. Fine detail is what one row and the next have in common: grain is different in each, so it cancels. Counting it would make a blurred, grainy picture look sharp.
fn sees(x: i32, y: i32) -> f32 { return min(yl(x, y) * 4.0 / 7.0 * u[4].z, 1.0); }
@compute @workgroup_size(64) fn focus(@builtin(global_invocation_id) id: vec3u) {
  let W = u[0].x; let H = u[0].y; let part = 0.18 * clamp(2.8 / u[56].x, 0.3, 1.0); /* no wider than digital zoom shows */ let y = i32(H * (0.5 + part * (f32(id.x) / 31.5 - 1.0))); var s = 0.0; var l = 0.0;
  for (var i = 0; i < 70; i++) { let x = i32(W * (0.5 + part * (f32(i) / 34.5 - 1.0))); l += sees(x, y); s += 2.0 * (sees(x + 2, y) - sees(x - 2, y)) * (sees(x + 2, y + 1) - sees(x - 2, y + 1)) + (sees(x + 5, y) - sees(x - 5, y)) * (sees(x + 5, y + 1) - sees(x - 5, y + 1)) + (sees(x, y + 1) - sees(x, y - 1)) * (sees(x + 4, y + 1) - sees(x + 4, y - 1)); }
  aux[ST + 8u + id.x] = s / 70.0; aux[ST + 72u + id.x] = l / 70.0;
}
/// For the iris, the focus and the white balance: how bright it is, how sharp in the middle, and of what color.
@compute @workgroup_size(1) fn meter() {
  let W = i32(u[0].x); let H = i32(u[0].y); var s = 0.0; var w = 0.0; var pk = 0.0; var c = vec3f(0); for (var y = 4; y < H; y += 6) { for (var x = 4; x < W; x += 10) { let v = yl(x, y) * 4.0 / 7.0 * u[4].z; let e = vec2f(f32(x) / f32(W) - 0.5, f32(y) / f32(H) - 0.55); let g = exp(-dot(e, e) * 7.0) + 0.15; s += v * g; w += g; pk += select(0.0, 1.0, v > 0.9); c += film[y * W + x].rgb; } }
  var hf = 0.0; var hl = 0.0; for (var i = 0u; i < 64u; i++) { hf += aux[ST + 8u + i]; hl += aux[ST + 72u + i]; }
  aux[ST] = s / w; aux[ST + 1u] = max(hf, 0.0) * 64.0 / max(hl * hl, 1e-3); aux[ST + 2u] = pk / w; aux[ST + 3u] = c.r; aux[ST + 4u] = c.g; aux[ST + 5u] = c.b;
}
