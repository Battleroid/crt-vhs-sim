// The bench. One unit of light is 100 cd/m2, so the room, the lamp and the picture are in proportion.
struct Cam { vp: mat4x4f, sun: mat4x4f, eye: vec4f, tv: vec4f, size: vec4f, lamp: vec4f, lampd: vec4f, opt: vec4f, phos: vec4f } // size: screen w, h, face radius, gain; opt: room, exposure, glass, mono/phos
struct Part { m: mat4x4f, col: vec4f, mat: vec4f, em: vec4f } // mat: metal, rough, coat, picked
@group(0) @binding(0) var<uniform> C: Cam;
@group(0) @binding(1) var<storage, read> Q: array<Part>;
@group(0) @binding(2) var glow: texture_2d<f32>;
@group(0) @binding(3) var halo: texture_2d<f32>;
@group(0) @binding(4) var burn: texture_2d<f32>;
@group(0) @binding(5) var smp: sampler;
@group(0) @binding(6) var shade: texture_depth_2d;
@group(0) @binding(7) var cmp: sampler_comparison;
@group(0) @binding(8) var tubes: texture_2d<f32>;
@group(0) @binding(9) var<uniform> D: array<vec4f, 2>; // the display: its middle, its wires' own light; the window in front of it
struct V { @builtin(position) at: vec4f, @location(0) p: vec3f, @location(1) n: vec3f, @location(2) @interpolate(flat) id: u32 }
@vertex fn vs(@location(0) p: vec3f, @location(1) n: vec3f, @builtin(instance_index) i: u32) -> V { let w = Q[i].m * vec4f(p, 1.0); return V(C.vp * w, w.xyz, (Q[i].m * vec4f(n, 0.0)).xyz, i); }
@vertex fn vshadow(@location(0) p: vec3f, @builtin(instance_index) i: u32) -> @builtin(position) vec4f { return C.sun * Q[i].m * vec4f(p, 1.0); }
fn seen(c: vec3f) -> vec3f { if (C.opt.w > 0.5) { return c.g * C.phos.rgb; } return mat3x3f(0.9395, 0.0178, -0.0016, 0.0502, 0.9658, -0.0044, 0.0103, 0.0164, 1.006) * c; }
fn ggx(n: vec3f, v: vec3f, l: vec3f, r: f32, f0: vec3f) -> vec3f { let h = normalize(v + l); let a = r * r; let nh = max(dot(n, h), 0.0); let d = nh * nh * (a * a - 1.0) + 1.0; let nl = max(dot(n, l), 0.0); let nv = max(dot(n, v), 0.02); let k = a * 0.5 + 0.01; return (f0 + (1.0 - f0) * pow(1.0 - max(dot(v, h), 0.0), 5.0)) * (a * a / (3.14159 * d * d) / (4.0 * (nl * (1.0 - k) + k) * (nv * (1.0 - k) + k)) * nl); }
fn room(d: vec3f) -> vec3f { // a dim workshop: a ceiling panel, a window's glow on the left, a dark floor
  let e = C.opt.x / 314.0; let up = smoothstep(-0.3, 1.0, d.y); var c = mix(vec3f(0.10, 0.085, 0.075), vec3f(0.55, 0.58, 0.62), up); let p = d.xz / max(d.y, 0.02); if (d.y > 0.05) { c += vec3f(5.0, 4.8, 4.4) * smoothstep(1.1, 0.9, max(abs(p.x + 0.4), abs(p.y - 0.8) * 1.8)); } c += vec3f(1.0, 1.3, 1.8) * smoothstep(0.16, 0.1, abs(d.y - 0.25)) * smoothstep(0.7, 0.8, -d.x) * smoothstep(0.35, 0.25, abs(d.z - 0.2)); return c * e;
}
fn shadow(p: vec3f, n: vec3f) -> f32 { let q = C.sun * vec4f(p + n * 0.004, 1.0); let u = q.xy * vec2f(0.5, -0.5) + 0.5; var s = 0.0; for (var i = 0; i < 9; i++) { s += textureSampleCompareLevel(shade, cmp, u + vec2f(f32(i % 3) - 1.0, f32(i / 3) - 1.0) * 0.0011, q.z - 0.0012); } return s / 9.0; }
fn lit(p: vec3f, n0: vec3f, base: vec3f, metal: f32, r0: f32, coat: f32) -> vec3f {
  let v = normalize(C.eye.xyz - p); var n = normalize(n0); if (dot(n, v) < 0.0) { n = -n; } let r = clamp(r0, 0.08, 1.0); let f0 = mix(vec3f(0.04), base, metal); let dif = base * (1.0 - metal) / 3.14159; var o = vec3f(0);
  let e = C.opt.x / 100.0; let sh = shadow(p, n); let sl = normalize(vec3f(-0.35, 0.9, 0.5)); o += (dif * max(dot(n, sl), 0.0) + ggx(n, v, sl, max(r, 0.25), f0)) * e * 0.65 * sh * vec3f(1.0, 0.97, 0.9); let amb = e * mix(vec3f(0.12, 0.10, 0.09), vec3f(0.42, 0.44, 0.48), n.y * 0.5 + 0.5); o += dif * amb * (0.55 + 0.45 * sh);
  let rf = reflect(-v, n); let fr = f0 + (max(vec3f(1.0 - r), f0) - f0) * pow(1.0 - max(dot(n, v), 0.0), 5.0); o += fr * mix(room(rf), vec3f(0.35 * C.opt.x / 314.0), r) * (0.5 + 0.5 * sh); if (coat > 0.0) { let g = 0.04 + 0.96 * pow(1.0 - max(dot(n, v), 0.0), 5.0); o += coat * g * room(rf); }
  // The lamp.
  if (C.lamp.w > 0.0) { let d = C.lamp.xyz - p; let l = normalize(d); let cone = smoothstep(0.45, 0.8, dot(-l, C.lampd.xyz)); let k = C.lamp.w * cone / max(dot(d, d), 0.004); o += (dif * max(dot(n, l), 0.0) + ggx(n, v, l, max(r, 0.15), f0)) * k * vec3f(1.0, 0.72, 0.45); }
  // The picture itself lights what is in front of it: a grid of small lamps, each the color of its part of the screen.
  for (var j = 0; j < 4; j++) { for (var i = 0; i < 5; i++) { let u = (vec2f(f32(i), f32(j)) + 0.5) / vec2f(5.0, 4.0); let q = C.tv.xyz + vec3f((u.x - 0.5) * C.size.x, (0.5 - u.y) * C.size.y, 0.004); let d = q - p; let d2 = dot(d, d); let l = d / sqrt(d2); let facing = max(-l.z, 0.0); if (facing <= 0.0) { continue; } let c = seen(textureSampleLevel(glow, smp, u, 8.0).rgb) * C.size.w * C.opt.z; o += (dif * max(dot(n, l), 0.0) + ggx(n, v, l, max(r, 0.3), f0)) * c * facing * C.size.x * C.size.y / 20.0 / max(d2, 0.003); } }
  return o;
}
fn film(c: vec3f) -> vec3f { let k = max(c.r, max(c.g, c.b)); let m = select(k, 0.7 + 0.3 * (1.0 - exp(-(k - 0.7) / 0.3)), k > 0.7); var y = max(c, vec3f(0)) * (m / max(k, 1e-6)); y = mix(y, vec3f(m), clamp((k - 1.0) * 0.12, 0.0, 0.7)); return select(1.055 * pow(y, vec3f(1.0 / 2.4)) - 0.055, y * 12.92, y < vec3f(0.0031308)); }
fn hash(p: vec2f) -> f32 { return fract(sin(dot(p, vec2f(12.9898, 78.233))) * 43758.547); }
fn show(c: vec3f, at: vec4f) -> vec4f { return vec4f(film(c * C.opt.y) + (hash(at.xy) - 0.5) / 255.0, 1.0); }
@fragment fn fs(i: V) -> @location(0) vec4f { let q = Q[i.id]; var c = lit(i.p, i.n, q.col.rgb, q.mat.x, q.mat.y, q.mat.z) + q.em.rgb; if (q.mat.w > 0.0) { let v = normalize(C.eye.xyz - i.p); c += vec3f(0.95, 0.66, 0.1) * q.mat.w * (0.06 + 0.5 * pow(1.0 - abs(dot(normalize(i.n), v)), 2.0)) / C.opt.y; } return show(c, i.at); }
@fragment fn fglass(i: V) -> @location(0) vec4f { let q = Q[i.id]; let v = normalize(C.eye.xyz - i.p); var n = normalize(i.n); if (dot(n, v) < 0.0) { n = -n; } let f = 0.04 + 0.96 * pow(1.0 - dot(n, v), 5.0); let c = room(reflect(-v, n)) * f + lit(i.p, n, q.col.rgb * 0.3, 0.0, 0.2, 0.0) * 0.25; return vec4f(film(c * C.opt.y), clamp(f + 0.12, 0.0, 1.0)); }
// ---------- The deck's display ----------
/// A line `w` wide every `per`, as much of it as a dot this size takes in.
fn line(x: f32, per: f32, w: f32) -> f32 { let f = max(fwidth(x), 1e-9); let d = abs(x - per * round(x / per)); return clamp((w * 0.5 - d) / f + 0.5, 0.0, 1.0) * min(w / f, 1.0) * smoothstep(per * 0.9, per * 0.4, f) + w / per * (1.0 - smoothstep(per * 0.9, per * 0.4, f)); }
/// Behind the window: the hot wires, 1.5 mm back; the mesh, 2.5; the segments, 3.5. They slide past each other as you move.
@fragment fn fvfd(i: V) -> @location(0) vec4f {
  let v = normalize(C.eye.xyz - i.p); let n = normalize(i.n); let q = i.p - D[0].xyz; let dark = vec3f(0.012, 0.014, 0.015); let sl = v.xy / max(v.z, 0.12); let a = q.xy - sl * 0.0035; let uv = vec2f(a.x / 0.132 + 0.5, 0.5 - a.y / 0.026); let s = textureSampleGrad(tubes, smp, uv, dpdx(uv), dpdy(uv)); let g = q.xy - sl * 0.0025; let f = q.xy - sl * 0.0015;
  let gx = line(g.x + g.y * 0.577, 0.00042, 0.00004); let gy = line(g.x - g.y * 0.577, 0.00042, 0.00004); let gz = line(g.y, 0.00036, 0.00004); let wire = clamp(line(f.y + 0.0045, 0.0088, 0.00006), 0.0, 1.0);
  if (n.z < 0.7) { return show(lit(i.p, n, dark, 0.0, 0.15, 0.5), i.at); }
  let inside = step(abs(a.x), 0.066) * step(abs(a.y), 0.013); let mesh = (1.0 - (1.0 - gx) * (1.0 - gy) * (1.0 - gz)) * inside; let amb = lit(i.p, n, vec3f(1.0), 0.0, 1.0, 0.0);
  var t = vec3f(0.86); if (D[1].x > 1.5) { t = vec3f(0.07, 0.50, 0.42); } else if (D[1].x > 0.5) { t = vec3f(0.27, 0.29, 0.30); }
  var c = (s.rgb + amb * mix(vec3f(0.02), vec3f(0.50, 0.52, 0.48), s.a) * 0.6) * inside * (1.0 - mesh) + amb * vec3f(0.20, 0.21, 0.22) * mesh; c = mix(c, amb * 0.25 + vec3f(1.0, 0.22, 0.02) * D[0].w, wire * inside);
  // The glow comes back off the glass and lights the mesh from behind.
  c += textureSampleLevel(tubes, smp, uv, 5.0).rgb * 0.035 * inside; let k = 0.04 + 0.96 * pow(1.0 - max(dot(n, v), 0.0), 5.0); let glint = lit(i.p, n, vec3f(0.0), 0.0, 0.12, 0.0); return show(c * t * (1.0 - k) + room(reflect(-v, n)) * k * 0.6 + glint * 0.3, i.at);
}
// ---------- The face: phosphor under glass ----------
struct S { @builtin(position) at: vec4f, @location(0) p: vec3f, @location(1) uv: vec2f, @location(2) n: vec3f }
@vertex fn vface(@builtin(vertex_index) k: u32) -> S { let c = k / 6u; let g = vec2f(f32(c % 24u), f32(c / 24u)) + array<vec2f, 6>(vec2f(0, 0), vec2f(1, 0), vec2f(0, 1), vec2f(0, 1), vec2f(1, 0), vec2f(1, 1))[k % 6u]; let u = g / vec2f(24.0, 18.0); let q = (u - 0.5) * C.size.xy * 1.04 * vec2f(1.0, -1.0); let z = -dot(q, q) / (2.0 * C.size.z); let p = C.tv.xyz + vec3f(q, z - 0.0015); return S(C.vp * vec4f(p, 1.0), p, u, normalize(vec3f(q / C.size.z, 1.0))); }
@fragment fn fface(i: S, @builtin(front_facing) ff: bool) -> @location(0) vec4f {
  let v = normalize(C.eye.xyz - i.p); let dx = dpdx(i.uv); let dy = dpdy(i.uv); if (v.z < 0.0) { return show(lit(i.p, -i.n, vec3f(0.6), 0.8, 0.5, 0.0), i.at); }
  let l = textureSampleGrad(glow, smp, i.uv, dx, dy).rgb + textureSampleGrad(halo, smp, i.uv, dx, dy).rgb; let w = 1.0 / (1.0 + textureSampleGrad(burn, smp, i.uv, dx, dy).rgb); let nv = max(dot(i.n, v), 0.05); let tr = pow(C.opt.z, 1.0 / sqrt(1.0 - (1.0 - nv * nv) / 2.31) - 1.0);
  var c = seen(l * w) * C.size.w * tr * 0.9; let f = 0.043 + 0.957 * pow(1.0 - nv, 5.0); c = c * (1.0 - f) + lit(i.p, i.n, vec3f(0.32) * C.opt.z * C.opt.z * 1.6, 0.0, 1.0, 0.0) * 0.8 * (1.0 - f) + room(reflect(-v, i.n)) * f;
  if (C.lamp.w > 0.0) { let d = normalize(C.lamp.xyz - i.p); c += ggx(i.n, v, d, 0.12, vec3f(0.043)) * C.lamp.w * vec3f(1.0, 0.72, 0.45) * 2.0; } return show(c, i.at);
}
// ---------- Loupe: the phosphor, much nearer ----------
struct Lp { @builtin(position) at: vec4f, @location(0) uv: vec2f }
@group(1) @binding(0) var<uniform> U: vec4f; // center, half size
@vertex fn vloupe(@builtin(vertex_index) k: u32) -> Lp { let p = vec2f(f32((k << 1u) & 2u), f32(k & 2u)); return Lp(vec4f(p * 2.0 - 1.0, 0.0, 1.0), vec2f(p.x - 0.5, 0.5 - p.y) * 2.0); }
@fragment fn floupe(i: Lp) -> @location(0) vec4f { let r = length(i.uv); let u = U.xy + i.uv * U.zw; if (r > 0.985) { return vec4f(0.08, 0.09, 0.1, 1.0); } if (any(abs(u - 0.5) > vec2f(0.5))) { return vec4f(0.0, 0.0, 0.0, 1.0); } let l = textureSampleLevel(glow, smp, u, 0.0).rgb + textureSampleLevel(halo, smp, u, 0.0).rgb; return show(seen(l) * C.size.w * 0.55 * (1.0 - 0.35 * pow(r, 6.0)), i.at); }
