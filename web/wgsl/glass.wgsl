// Between frames: what the phosphor still gives off, its picture made smaller, and the light that wanders in the glass.
@group(0) @binding(0) var<storage, read> P: Sim;
@group(0) @binding(1) var ta: texture_2d<f32>;
@group(0) @binding(2) var tb: texture_2d<f32>;
@group(0) @binding(3) var smp: sampler;
struct V { @builtin(position) at: vec4f, @location(0) uv: vec2f }
@vertex fn vs(@builtin(vertex_index) i: u32) -> V { let p = vec2f(f32((i << 1u) & 2u), f32(i & 2u)); return V(vec4f(p * 2.0 - 1.0, 0.0, 1.0), vec2f(p.x, 1.0 - p.y)); }
struct F { @location(0) now: vec4f, @location(1) a: vec4f, @location(2) b: vec4f }
fn pick(r: vec3f, w: vec3f, g: vec3f) -> vec3f { if (P.phos == 1u) { return w; } if (P.phos == 2u) { return g; } return r; }
@fragment fn age(v: V) -> F { let p = vec2u(v.at.xy); let a = textureLoad(ta, p, 0).rgb; let b = textureLoad(tb, p, 0).rgb; let ea = exp(-P.dt / (pick(vec3f(0.0009, 0.00022, 0.00016), vec3f(0.0002), vec3f(0.0006)) * P.decay)); let eb = exp(-P.dt / (pick(vec3f(0.0026, 0.007, 0.006), vec3f(0.006), vec3f(0.045)) * P.decay)); return F(vec4f(a * (1.0 - ea) + b * (1.0 - eb), 1.0), vec4f(a * ea, 1.0), vec4f(b * eb, 1.0)); }
/// The eye, or a camera: light as a rate, gathered over the exposure time by the blending.
@fragment fn gather(v: V) -> @location(0) vec4f { return vec4f(textureLoad(ta, vec2u(v.at.xy), 0).rgb * P.gain, P.see); }
@fragment fn halve(v: V) -> @location(0) vec4f { let e = 0.75 / vec2f(textureDimensions(ta)); return (textureSampleLevel(ta, smp, v.uv + e, 0.0) + textureSampleLevel(ta, smp, v.uv - e, 0.0) + textureSampleLevel(ta, smp, v.uv + e * vec2f(1.0, -1.0), 0.0) + textureSampleLevel(ta, smp, v.uv + e * vec2f(-1.0, 1.0), 0.0)) * 0.25; }
@fragment fn halo(v: V) -> @location(0) vec4f {
  // Light leaves the phosphor every way. Past the critical angle the front of the glass sends it back, to land 2 t tan(a) off and scatter
  // out: a ring that starts at 2 t tan(41 deg). Below it 4% comes back. Electrons bouncing off the mask add a wide faint haze.
  let sz = vec2f(P.w, P.h) * 1.04; let n = 1.52; let t = P.glass_t; let tc = 0.8724; var s = vec3f(0); var ws = 0.0; let r0 = 2.0 * t * tc;
  for (var k = 0u; k < 96u; k++) { let u = (f32(k) + 0.5) / 96.0; let ang = f32(k) * 2.3999632; let ca2 = 1.0 - (0.433 + 0.567 * u * 0.97); let ta2 = sqrt((1.0 - ca2) / ca2); let r = 2.0 * t * ta2; let ab = pow(P.glass_tr, (1.0 / sqrt(ca2)) * 2.0); s += textureSampleLevel(ta, smp, v.uv + r * vec2f(cos(ang), sin(ang)) / sz, 0.0).rgb * ab; ws += 1.0; }
  var h = vec3f(0); for (var k = 0u; k < 48u; k++) { let u = (f32(k) + 0.5) / 48.0; let ang = f32(k) * 2.3999632 + 1.0; h += textureSampleLevel(ta, smp, v.uv + sqrt(u) * 0.12 * vec2f(cos(ang), sin(ang) * 1.33), 2.0).rgb; }
  return vec4f(s / ws * 0.567 * 0.5 + h / 48.0 * 0.03, 1.0);
}
@group(0) @binding(4) var tc: texture_2d<f32>;
@fragment fn wear(v: V) -> @location(0) vec4f { return textureSampleLevel(ta, smp, v.uv, 0.0) + vec4f(textureSampleLevel(tb, smp, v.uv, 0.0).rgb * P.dt * P.burn * 2e-9, 0.0); }
fn seen(c: vec3f) -> vec3f { // the phosphors' own colors, in linear sRGB
  if (P.phos == 1u) { return c.g * vec3f(0.82, 0.98, 1.25); } if (P.phos == 2u) { return c.g * vec3f(0.12, 1.15, 0.28); }
  return mat3x3f(0.9395, 0.0178, -0.0016, 0.0502, 0.9658, -0.0044, 0.0103, 0.0164, 1.006) * c;
}
fn film(c: vec3f) -> vec3f { let x = max(c, vec3f(0)); let k = max(x.r, max(x.g, x.b)); let m = k / (1.0 + max(k - 0.75, 0.0)); let y = x * (m / max(k, 1e-5)); return select(1.055 * pow(y, vec3f(1.0 / 2.4)) - 0.055, y * 12.92, y < vec3f(0.0031308)); }
@fragment fn flat_view(v: V) -> @location(0) vec4f { let uv = (v.uv - 0.5) / 1.04 + 0.5; let l = textureSample(ta, smp, uv).rgb + textureSample(tb, smp, uv).rgb; let w = 1.0 / (1.0 + textureSample(tc, smp, uv).rgb); return vec4f(film(seen(l * w) * P.exposure * 0.9 + vec3f(0.00002) * P.room), 1.0); }
