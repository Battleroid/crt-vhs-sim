// The tube's inside: electrons through the yoke, the rings, stray fields and the mask's own magnetism. Lengths in m, fields in T, the
// screen's middle at the origin, x right and y up as seen from the front, z toward the viewer.
@group(0) @binding(0) var<storage, read> P: Sim;
@group(0) @binding(1) var<storage, read_write> G: array<f32>;
@group(0) @binding(2) var<storage, read> T: array<f32>;
@group(0) @binding(3) var glow: texture_2d<f32>;
@group(0) @binding(4) var<storage, read_write> L: array<f32>;
const NX = 65u; const NY = 49u; const GN = 9555u; // 3 guns by the grid
const LAND = 0u; const NOMI = 76440u; const NOMS = 152880u; const MSK = 171990u; // 8, 8, 2 and 8 numbers a node
const SPAN = 1.3; const TAU = 6.283185307;
fn brho(kv: f32) -> f32 { let g = 1.0 + max(kv, 0.05) / 510.999; return 1.70451e-3 * sqrt(g * g - 1.0); }
fn mask_at(p: vec2f) -> array<f32, 8> { let u = clamp((p / vec2f(P.w, P.h) + 0.5) * vec2f(32.0, 24.0), vec2f(0), vec2f(31.999, 23.999)); let i = vec2u(u); let f = u - vec2f(i); var o: array<f32, 8>; for (var k = 0u; k < 8u; k++) { let a = MSK + (i.y * 33u + i.x) * 8u + k; o[k] = mix(mix(G[a], G[a + 8u], f.x), mix(G[a + 264u], G[a + 272u], f.x), f.y); } return o; }
fn rem(m: array<f32, 8>) -> vec2f { return P.mask_mag * tanh(vec2f(m[0] * 0.3 + m[2] * 0.35 + m[4] * 0.35, m[1] * 0.3 + m[3] * 0.35 + m[5] * 0.35) * 1800.0); }
fn outside(p: vec3f, ph: f32) -> vec3f { // earth and magnets, unshielded, `ph` cycles into the mains
  var b = vec3f(P.ex, P.ey, P.ez); for (var i = 0u; i < 4u; i++) { let o = 10464u + i * 8u; let d = p - vec3f(T[o], T[o + 1u], T[o + 2u]); let m = vec3f(T[o + 4u], T[o + 5u], T[o + 6u]) * select(1.0, sin(TAU * ph), T[o + 7u] > 0.5); let r2 = max(dot(d, d), 4e-4); let r = sqrt(r2); b += 1e-7 / (r2 * r) * (3.0 * d * dot(m, d) / r2 - m); } return b;
}
fn field(p: vec3f, ih: f32, iv: f32, nomi: bool) -> vec3f {
  let zc = p.z + P.reach - P.yz * select(1.0, 0.0, nomi); let g = exp(-zc * zc / 0.000968); let a = T[10496u] + T[10498u] * zc / 0.022; let v = T[10497u] + T[10499u] * zc / 0.022; let c = cos(P.yrot); let s = select(sin(P.yrot), 0.0, nomi); let q = vec2f(c * p.x + s * p.y, c * p.y - s * p.x); let x2 = q.x * q.x; let y2 = q.y * q.y;
  // Fields that no current runs through: each is the gradient of a potential.
  let bq = g * vec2f(ih * 2.0 * a * q.x * q.y + iv * (1.0 + v * (y2 - x2)), ih * (1.0 + a * (x2 - y2)) + iv * 2.0 * v * q.x * q.y); var b = vec3f(c * bq.x - s * bq.y, s * bq.x + c * bq.y, 0.0);
  if (!nomi) { b += outside(p, P.gauss_ph) * mix(P.shield, 0.5, smoothstep(-0.09, -0.015, p.z)); if (p.z > -0.09) { b += vec3f(rem(mask_at(p.xy)), 0.0) * exp(p.z / 0.03); } }
  return b;
}
struct Hit { p: vec2f, s: vec2f }
fn fly(p0: vec3f, d0: vec3f, ih: f32, iv: f32, nomi: bool) -> Hit {
  var p = p0; var d = normalize(d0); let k = 1.0 / brho(P.hv_nom); let n = 60; let dz = -p0.z / f32(n);
  for (var i = 0; i < n; i++) { let h = dz / max(d.z, 0.15); let m = p + d * h * 0.5; let t = field(m, ih, iv, nomi) * (-k * h * 0.5); let e = d + cross(d, t); d = d + cross(e, 2.0 * t / (1.0 + dot(t, t))); p += d * h; } // Boris: it turns, it never speeds up
  for (var i = 0; i < 3; i++) { let zs = -(p.x * p.x / P.rx + p.y * p.y / P.ry) * 0.5; p += d * ((zs - p.z) / max(d.z, 0.15)); }
  return Hit(p.xy, d.xy / max(d.z, 0.15));
}
fn gun(c: u32) -> vec2f { if (P.sep == 0.0) { return vec2f(0); } if (P.delta > 0.5) { let a = TAU * (0.25 + (f32(c) + 1.0) / 3.0); return P.sep * vec2f(cos(a), sin(a)); } return vec2f((f32(c) - 1.0) * P.sep, 0.0); }
fn shoot(c: u32, ih: f32, iv: f32, off: vec2f, nomi: bool) -> Hit {
  let z0 = -P.reach - 0.07; let g = gun(c); let dy = 10500u + c * 4u; let f = vec2f(ih, -iv) / (brho(P.hv_nom) / 0.05515); var s = g / z0 * (1.0 + T[dy] * f.x * f.x + T[dy + 1u] * f.y * f.y + T[dy + 2u] * f.x - T[dy + 3u] * f.y); var o = off;
  if (!nomi) { let kick = 1e-4 * 0.01 / brho(P.hv_nom); let sg = f32(i32(c) - 1); s += kick * vec2f(P.d2x, P.d2y) + kick * sg * vec2f(P.q4x, P.q4y) + kick * abs(sg) * vec2f(P.q6, 0.0); s += off / z0 * (1.0 + P.focus / 2300.0); } else { s += off / z0; }
  return fly(vec3f(g + o, z0), vec3f(s, 1.0), ih, iv, nomi);
}
fn full() -> vec2f { let s = 0.05515; return brho(P.hv_nom) / s * vec2f(sin(atan(P.w * 0.5 / P.reach)), sin(atan(P.h * 0.5 / P.reach))); }
@compute @workgroup_size(8, 8) fn trace(@builtin(global_invocation_id) id: vec3u) { // where a beam lands for each pair of yoke currents
  if (id.x >= NX || id.y >= NY || id.z >= 6u) { return; } let c = id.z % 3u; let nomi = id.z >= 3u; let u = (vec2f(id.xy) / vec2f(f32(NX - 1u), f32(NY - 1u)) * 2.0 - 1.0) * SPAN * full() * vec2f(1.0, -1.0);
  let r = 0.0007; let m = shoot(c, u.x, u.y, vec2f(0), nomi); let a = 0.5 * (shoot(c, u.x, u.y, vec2f(r, 0), nomi).p - shoot(c, u.x, u.y, vec2f(-r, 0), nomi).p); let b = 0.5 * (shoot(c, u.x, u.y, vec2f(0, r), nomi).p - shoot(c, u.x, u.y, vec2f(0, -r), nomi).p);
  let o = select(LAND, NOMI, nomi) + ((c * NY + id.y) * NX + id.x) * 8u; G[o] = m.p.x; G[o + 1u] = m.p.y; G[o + 2u] = m.s.x; G[o + 3u] = m.s.y;
  let w = P.spot * P.spot; G[o + 4u] = w + 0.25 * (a.x * a.x + b.x * b.x); G[o + 5u] = 0.25 * (a.x * a.y + b.x * b.y); G[o + 6u] = w + 0.25 * (a.y * a.y + b.y * b.y); G[o + 7u] = 0.0;
}
fn nl(c: u32, u: vec2f) -> vec4f { let t = clamp(u, vec2f(0), vec2f(0.9999)) * vec2f(64.0, 48.0); let i = vec2u(t); let f = t - vec2f(i); let a = NOMI + ((c * NY + i.y) * NX + i.x) * 8u; let b = a + NX * 8u; var o: vec4f; for (var k = 0u; k < 4u; k++) { o[k] = mix(mix(G[a + k], G[a + k + 8u], f.x), mix(G[b + k], G[b + k + 8u], f.x), f.y); } return o; }
@compute @workgroup_size(8, 8) fn expose(@builtin(global_invocation_id) id: vec3u) {
  // The slope each beam was meant to land with at each place: where the phosphor was laid, the way a factory exposes it through the mask.
  if (id.x >= NX || id.y >= NY || id.z >= 3u) { return; } let goal = (vec2f(id.xy) / vec2f(64.0, 48.0) - 0.5) * vec2f(P.w, P.h) * 1.1; var u = vec2f(id.xy) / vec2f(64.0, 48.0) * 0.8 + 0.1; let e = 0.02;
  for (var i = 0; i < 9; i++) { let m = nl(id.z, u); let dx = (nl(id.z, u + vec2f(e, 0)).xy - nl(id.z, u - vec2f(e, 0)).xy) / (2.0 * e); let dy = (nl(id.z, u + vec2f(0, e)).xy - nl(id.z, u - vec2f(0, e)).xy) / (2.0 * e); let d = goal - m.xy; let det = dx.x * dy.y - dx.y * dy.x; u = clamp(u + clamp(vec2f(d.x * dy.y - d.y * dy.x, dx.x * d.y - dx.y * d.x) / det, vec2f(-0.2), vec2f(0.2)), vec2f(0.03), vec2f(0.97)); }
  let m = nl(id.z, u); let o = NOMS + ((id.z * NY + id.y) * NX + id.x) * 2u; G[o] = m.z; G[o + 1u] = m.w;
}
@compute @workgroup_size(8, 4) fn mask(@builtin(global_invocation_id) id: vec3u) {
  // The mask's steel: play operators keep what field they last saw, the coil's dying swings walk it down to nothing; and it warms where the beam strikes.
  if (id.x > 32u || id.y > 24u) { return; } let o = MSK + (id.y * 33u + id.x) * 8u; let uv = vec2f(id.xy) / vec2f(32.0, 24.0); let p = (uv - 0.5) * vec2f(P.w, P.h); let hand = dot(abs(vec3f(T[10484u], T[10485u], T[10486u])), vec3f(1)) > 0.0; let hs = array<f32, 3>(0.0003, 0.0006, 0.001);
  let coil = P.gauss * 1.2566e-6 / (P.w * 1.1) * (0.75 + 0.9 * dot(p, p) / (0.06 * P.w / 0.4)); let dir = normalize(p + vec2f(1e-5, 2e-5)); let steps = select(1, 24, P.gauss > 0.0 || hand);
  for (var i = 0; i < steps; i++) { let ph = P.gauss_ph + f32(i) / 24.0 * P.dt * 60.0; let h = outside(vec3f(p, -0.012), ph).xy + dir * coil * sin(TAU * ph) * select(0.0, 1.0, P.gauss > 0.0); for (var k = 0u; k < 3u; k++) { var q = vec2f(G[o + 2u * k], G[o + 2u * k + 1u]) - h; q = h + q * min(1.0, hs[k] / max(length(q), 1e-9)); q *= min(1.0, 0.6 * hs[k] / max(length(q), 1e-9)); /* steel holds only so much */ G[o + 2u * k] = q.x; G[o + 2u * k + 1u] = q.y; } }
  let g = textureLoad(glow, vec2u(vec2f(textureDimensions(glow)) * clamp(vec2f(uv.x, 1.0 - uv.y), vec2f(0), vec2f(0.99))), 0).rgb; let into = dot(g, vec3f(0.4)) * 32.0; G[o + 6u] += (into - G[o + 6u]) * (1.0 - exp(-P.dt / 7.0));
  // The whole mask's average, which its springs answer by moving it toward the glass.
  var all = 0.0; for (var i = 0u; i < 48u; i++) { all += dot(textureLoad(glow, vec2u(vec2f(textureDimensions(glow)) * (vec2f(f32(i % 8u), f32(i / 8u)) + 0.5) / vec2f(8.0, 6.0)), 0).rgb, vec3f(0.4)) * 32.0 / 48.0; } G[o + 7u] += (all - G[o + 7u]) * (1.0 - exp(-P.dt / 7.0));
}
