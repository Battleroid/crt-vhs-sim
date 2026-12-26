// An exported look from the tape bench: NTSC, 241 lines a field, 59.94 fields a second.
// The numbers were measured from the simulation; see look.json. Made by a tool: export again instead of editing.

struct Crt { size: vec2f, field: f32, mask_amount: f32 } // the output's size in pixels; floor(seconds * field rate); 0 to 1
@group(0) @binding(0) var<uniform> crt: Crt;
@group(0) @binding(1) var smooth_: sampler; // linear, clamp to edge
@group(0) @binding(2) var picture: texture_2d<f32>; // pass 1: the game. pass 2: what pass 1 wrote
@group(0) @binding(3) var noise_tex: texture_2d<f32>; // the four data pictures: rgba8unorm, never -srgb
@group(0) @binding(4) var lines_tex: texture_2d<f32>;
@group(0) @binding(5) var warp_tex: texture_2d<f32>;
@group(0) @binding(6) var tint_tex: texture_2d<f32>;
const ROWS: f32 = 241.0;
const JITTER: f32 = 0.058331;
const NOISE: f32 = 0.91136;
const WARP: f32 = 0.042131;
const LUMA_N: i32 = 17;
const CHROMA_N: i32 = 13;
const LUMA_STEP: f32 = 0.0025;
const CHROMA_STEP: f32 = 0.006;
const GHOST_A: vec2f = vec2f(0.0, 0.0);
const GHOST_B: vec2f = vec2f(0.0, 0.0);
const LINE_PHASE: f32 = 0.5;
const FIELD_PHASE: f32 = 0.25;
const CYCLES: f32 = 188.48;
const CROSS: f32 = 0.0;
const CRAWL: f32 = 0.0;
const COLOR_R: vec4f = vec4f(1.0504, -0.064296, -0.0023936, 0.0021711);
const COLOR_G: vec4f = vec4f(-0.019158, 1.0453, -0.014405, -0.0060946);
const COLOR_B: vec4f = vec4f(-0.040735, -0.019396, 1.0435, 0.0043985);
const GAMMA: f32 = 2.2;
const LIFT: f32 = -0.02;
const GAIN: f32 = 0.96887;
const SPOT: f32 = 0.22736;
const GROWTH: f32 = 0.16298;
const MASK: i32 = 0;
const COLUMNS: f32 = 645.16;
const ASPECT: f32 = 1.3333;
const HALO: f32 = 0.05451;
const HALO_R: f32 = 0.078;
const BLEND: f32 = 0.23296;
const LUMA = array<f32, 17>(0.0148, -0.00635, -0.016, 0.03575, -0.01506, -0.07298, 0.21049, 0.52829, 0.35002, -0.00817, -0.04933, 0.02971, 0.00516, -0.01285, 0.00535, 0.00274, -0.00158);
const CHROMA = array<f32, 13>(-0.03708, -0.03762, 0.00294, 0.09248, 0.20298, 0.27725, 0.27213, 0.19321, 0.08867, 0.00849, -0.02604, -0.02466, -0.01274);
fn sample_game(uv: vec2f) -> vec3f { return textureSampleLevel(picture, smooth_, uv, 0.0).rgb; }
fn sample_tape(uv: vec2f) -> vec3f { return textureSampleLevel(picture, smooth_, uv, 0.0).rgb; }
fn fetch_noise(x: i32, y: i32) -> vec3f { return textureLoad(noise_tex, vec2i(x, y), 0).rgb; }
fn fetch_lines(x: i32, y: i32) -> vec3f { return textureLoad(lines_tex, vec2i(x, y), 0).rgb; }
fn fetch_warp(x: i32, y: i32) -> vec3f { return textureLoad(warp_tex, vec2i(x, y), 0).rgb; }
fn sample_tint(uv: vec2f, gun: f32) -> vec3f { return textureSampleLevel(tint_tex, smooth_, vec2f(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0.0).rgb; }

fn hash1(x: f32) -> f32 { return fract(sin(x * 12.9898) * 43758.5453); }
fn to_yuv(c: vec3f) -> vec3f { var y: f32 = dot(c, vec3f(0.299, 0.587, 0.114)); return vec3f(y, 0.492 * (c.z - y), 0.877 * (c.x - y)); }

// Pass 1: what the cable, the tape and the decoder do to the picture. uv has its origin at the top left.
fn crt_tape(uv: vec2f, field: f32) -> vec3f {
  var row: f32 = min(floor(uv.y * ROWS), ROWS - 1.0);
  var parity: f32 = field - 2.0 * floor(field * 0.5);
  var f8: f32 = field - 8.0 * floor(field / 8.0);
  var pick: i32 = i32(floor(hash1(field - 4096.0 * floor(field / 4096.0)) * 7.999));
  var ln: vec3f = fetch_lines(pick, i32(row));
  var u: f32 = uv.x - ((ln.x * 65280.0 + ln.y * 255.0) / 65535.0 * 2.0 - 1.0) * JITTER;
  var v: f32 = (row + 0.25 + 0.5 * parity) / ROWS;
  var y: f32 = 0.0;
  var uvc: vec2f = vec2f(0.0, 0.0);
  for (var i: i32 = 0; i < LUMA_N; i++) { y += LUMA[i] * to_yuv(sample_game(vec2f(u - (f32(i) - f32(LUMA_N / 2)) * LUMA_STEP, v))).x; }
  for (var i: i32 = 0; i < CHROMA_N; i++) { uvc += CHROMA[i] * to_yuv(sample_game(vec2f(u - (f32(i) - f32(CHROMA_N / 2)) * CHROMA_STEP, v))).yz; }
  y = (y + GHOST_A.y * to_yuv(sample_game(vec2f(u - GHOST_A.x, v))).x + GHOST_B.y * to_yuv(sample_game(vec2f(u - GHOST_B.x, v))).x) / (1.0 + GHOST_A.y + GHOST_B.y);
  var ph: f32 = 6.2831853 * (LINE_PHASE * row + FIELD_PHASE * f8);
  var at: f32 = ph + 6.2831853 * CYCLES * u;
  for (var i: i32 = 0; i < 8; i++) { var o: f32 = (f32(i) - 3.5) * 0.25; var q: f32 = to_yuv(sample_game(vec2f(u + o / CYCLES, v))).x * CROSS * 0.25; var w: f32 = at + 6.2831853 * o; uvc += q * vec2f(sin(w), cos(w)); }
  y += CRAWL * (uvc.x * sin(at) + uvc.y * cos(at));
  var r: f32 = y + uvc.y / 0.877;
  var b: f32 = y + uvc.x / 0.492;
  var c: vec4f = vec4f(r, (y - 0.299 * r - 0.114 * b) / 0.587, b, 1.0);
  var o: vec3f = vec3f(dot(COLOR_R, c), dot(COLOR_G, c), dot(COLOR_B, c));
  var slide: i32 = i32(floor(hash1(field * 0.37 + 5.0) * 463.0));
  var nx: i32 = (i32(floor(clamp(uv.x, 0.0, 0.9999) * 512.0)) + slide) % 464;
  var nz: vec3f = fetch_noise(nx + 512 * (pick % 4), i32(row) + i32(ROWS) * (pick / 4));
  o += (nz - vec3f(0.50196, 0.50196, 0.50196)) / 0.49804 * NOISE;
  return clamp(o * 0.6 + vec3f(0.2, 0.2, 0.2), vec3f(0.0, 0.0, 0.0), vec3f(1.0, 1.0, 1.0));
}

fn light_of(v: vec3f) -> vec3f { return pow(max((v - vec3f(0.2, 0.2, 0.2)) / 0.6 + vec3f(LIFT, LIFT, LIFT), vec3f(0.0, 0.0, 0.0)), vec3f(GAMMA, GAMMA, GAMMA)); }
fn warp_at(x: i32, y: i32) -> vec3f { return (fetch_warp(x, y) * 65280.0 + fetch_warp(x, y + 49) * 255.0) / 65535.0 * 2.0 - vec3f(1.0, 1.0, 1.0); }
fn warp_of(uv: vec2f, top: i32) -> vec3f {
  var g: vec2f = clamp(uv, vec2f(0.0, 0.0), vec2f(1.0, 1.0)) * vec2f(63.999, 47.999);
  var x: i32 = i32(floor(g.x));
  var y: i32 = i32(floor(g.y)) + top;
  var f: vec2f = fract(g);
  return mix(mix(warp_at(x, y), warp_at(x + 1, y), f.x), mix(warp_at(x, y + 1), warp_at(x + 1, y + 1), f.x), f.y) * WARP;
}
fn mask_of(uv: vec2f, width_px: f32) -> vec3f {
  var one: vec3f = vec3f(1.0, 1.0, 1.0);
  var p: vec2f = vec2f(uv.x, uv.y / ASPECT) * COLUMNS;
  var m: vec3f = one;
  if (MASK == 1 || MASK == 0) {
    var s: vec3f = vec3f(0.5, 0.5, 0.5) + 0.5 * cos(6.2831853 * (vec3f(p.x, p.x, p.x) - vec3f(0.16667, 0.5, 0.83333)));
    m = s * s / 0.375;
    if (MASK == 0) { var col: f32 = floor(p.x); var g: f32 = abs(fract(p.y / 1.25 + 0.5 * (col - 2.0 * floor(col * 0.5))) - 0.5); m = m * smoothstep(0.03, 0.11, g) / 0.86; }
  }
  if (MASK == 2) {
    var px: vec3f = vec3f(p.x, p.x, p.x) - vec3f(0.0, 0.5, 1.0);
    var py: vec3f = vec3f(p.y, p.y, p.y) - vec3f(0.0, 0.288675, 0.57735);
    m = one + (cos(6.2831853 * (px - 0.57735 * py)) + cos(6.2831853 * 1.1547 * py) + cos(6.2831853 * (px + 0.57735 * py))) / 1.5;
  }
  // Finer than the display can show: let it fade to its average instead of making moire.
  return mix(one, m, smoothstep(2.0, 4.0, width_px / COLUMNS));
}

// Pass 2: the beam, the mask, the phosphor and the glass. Gives linear light; 1 is the set's own white. size is the picture's size in pixels.
fn crt_tube(uv: vec2f, field: f32, size: vec2f, amount: f32) -> vec3f {
  var parity: f32 = field - 2.0 * floor(field * 0.5);
  var dx: vec3f = warp_of(uv, 0);
  var dy: vec3f = warp_of(uv, 98);
  var px: f32 = ROWS / size.y;
  var e: vec3f = vec3f(0.0, 0.0, 0.0);
  for (var k: i32 = 0; k < 2; k++) {
    var part: f32 = parity;
    var share: f32 = 1.0 - BLEND;
    if (k == 1) { part = 1.0 - parity; share = BLEND; }
    if (share > 0.0) {
      for (var j: i32 = -1; j < 2; j++) {
        var l: vec3f = vec3f(0.0, 0.0, 0.0);
        var q: vec3f = (vec3f(uv.y, uv.y, uv.y) + dy) * ROWS - vec3f(0.25, 0.25, 0.25) - vec3f(0.5, 0.5, 0.5) * part;
        var at: vec3f = floor(q + vec3f(0.5, 0.5, 0.5)) + vec3f(f32(j), f32(j), f32(j));
        var ty: vec3f = (at + vec3f(0.5, 0.5, 0.5)) / ROWS;
        l = light_of(vec3f(sample_tape(vec2f(uv.x + dx.x, ty.x)).x, sample_tape(vec2f(uv.x + dx.y, ty.y)).y, sample_tape(vec2f(uv.x + dx.z, ty.z)).z));
        var var2: vec3f = vec3f(SPOT * SPOT + 0.16 * px * px, SPOT * SPOT + 0.16 * px * px, SPOT * SPOT + 0.16 * px * px) + l * (GROWTH * GROWTH);
        e += share * l * exp(-0.5 * (q - at) * (q - at) / var2) / (2.5066 * sqrt(var2));
      }
    }
  }
  var inx: vec3f = step(vec3f(0.0, 0.0, 0.0), vec3f(uv.x, uv.x, uv.x) + dx) * step(vec3f(uv.x, uv.x, uv.x) + dx, vec3f(1.0, 1.0, 1.0));
  var iny: vec3f = step(vec3f(0.0, 0.0, 0.0), vec3f(uv.y, uv.y, uv.y) + dy) * step(vec3f(uv.y, uv.y, uv.y) + dy, vec3f(1.0, 1.0, 1.0));
  e = e * inx * iny * mix(vec3f(1.0, 1.0, 1.0), mask_of(uv, size.x), amount);
  // Light that went sideways in the glass and came out somewhere else.
  var h: vec3f = vec3f(0.0, 0.0, 0.0);
  for (var k: i32 = 0; k < 12; k++) { var a: f32 = f32(k) * 2.3999632; var d: f32 = HALO_R * sqrt((f32(k) + 0.5) / 12.0) * 1.6; h += light_of(sample_tape(clamp(uv + vec2f(dx.y, dy.y) + d * vec2f(cos(a), sin(a) * ASPECT), vec2f(0.0, 0.0), vec2f(1.0, 1.0)))) / 12.0; }
  e = (e * (1.0 - HALO) + h * HALO) * GAIN;
  return e.x * sample_tint(uv, 0.0) + e.y * sample_tint(uv, 1.0) + e.z * sample_tint(uv, 2.0);
}
// Linear light to what a monitor is sent, with a soft top so the mask's bright stripes keep their color.
fn to_display(c: vec3f) -> vec3f {
  var x: vec3f = max(c, vec3f(0.0, 0.0, 0.0));
  var over: vec3f = max(x - vec3f(0.8, 0.8, 0.8), vec3f(0.0, 0.0, 0.0));
  x = min(x, vec3f(0.8, 0.8, 0.8)) + vec3f(0.2, 0.2, 0.2) * (vec3f(1.0, 1.0, 1.0) - exp(-5.0 * over));
  return mix(x * 12.92, 1.055 * pow(max(x, vec3f(0.00001, 0.00001, 0.00001)), vec3f(0.416667, 0.416667, 0.416667)) - vec3f(0.055, 0.055, 0.055), step(vec3f(0.0031308, 0.0031308, 0.0031308), x));
}

struct V { @builtin(position) at: vec4f, @location(0) uv: vec2f }
@vertex fn vs(@builtin(vertex_index) i: u32) -> V { let p = vec2f(f32((i << 1u) & 2u), f32(i & 2u)); return V(vec4f(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0, 0.0, 1.0), p); }
@fragment fn fs_tape(v: V) -> @location(0) vec4f { return vec4f(crt_tape(v.uv, crt.field), 1.0); }
@fragment fn fs_tube(v: V) -> @location(0) vec4f { return vec4f(to_display(crt_tube(v.uv, crt.field, crt.size, crt.mask_amount)), 1.0); }
