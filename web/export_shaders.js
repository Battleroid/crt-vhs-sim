// The shaders of an exported look. One body, written so that it reads as GLSL, is turned into WGSL, HLSL and Godot's language.
const n = (v) => { const s = String(+(+v).toPrecision(6)); return /[.e]/.test(s) ? s : `${s}.0`; };

const BODY = `
float hash1(float x) { return fract(sin(x * 12.9898) * 43758.5453); }
vec3 to_yuv(vec3 c) { float y = dot(c, vec3(0.299, 0.587, 0.114)); return vec3(y, 0.492 * (c.z - y), 0.877 * (c.x - y)); }

// Pass 1: what the cable, the tape and the decoder do to the picture. uv has its origin at the top left.
vec3 crt_tape(vec2 uv, float field) {
  float row = min(floor(uv.y * ROWS), ROWS - 1.0);
  float parity = field - 2.0 * floor(field * 0.5);
  float f8 = field - 8.0 * floor(field / 8.0);
  int pick = int(floor(hash1(field - 4096.0 * floor(field / 4096.0)) * 7.999));
  vec3 ln = fetch_lines(pick, int(row));
  float u = uv.x - ((ln.x * 65280.0 + ln.y * 255.0) / 65535.0 * 2.0 - 1.0) * JITTER;
  float v = (row + 0.25 + 0.5 * parity) / ROWS;
  float y = 0.0;
  vec2 uvc = vec2(0.0, 0.0);
  for (int i = 0; i < LUMA_N; i++) { y += LUMA[i] * to_yuv(sample_game(vec2(u - (float(i) - float(LUMA_N / 2)) * LUMA_STEP, v))).x; }
  for (int i = 0; i < CHROMA_N; i++) { uvc += CHROMA[i] * to_yuv(sample_game(vec2(u - (float(i) - float(CHROMA_N / 2)) * CHROMA_STEP, v))).yz; }
  y = (y + GHOST_A.y * to_yuv(sample_game(vec2(u - GHOST_A.x, v))).x + GHOST_B.y * to_yuv(sample_game(vec2(u - GHOST_B.x, v))).x) / (1.0 + GHOST_A.y + GHOST_B.y);
  float ph = 6.2831853 * (LINE_PHASE * row + FIELD_PHASE * f8);
  float at = ph + 6.2831853 * CYCLES * u;
  for (int i = 0; i < 8; i++) { float o = (float(i) - 3.5) * 0.25; float q = to_yuv(sample_game(vec2(u + o / CYCLES, v))).x * CROSS * 0.25; float w = at + 6.2831853 * o; uvc += q * vec2(sin(w), cos(w)); }
  y += CRAWL * (uvc.x * sin(at) + uvc.y * cos(at));
  float r = y + uvc.y / 0.877;
  float b = y + uvc.x / 0.492;
  vec4 c = vec4(r, (y - 0.299 * r - 0.114 * b) / 0.587, b, 1.0);
  vec3 o = vec3(dot(COLOR_R, c), dot(COLOR_G, c), dot(COLOR_B, c));
  int slide = int(floor(hash1(field * 0.37 + 5.0) * 463.0));
  int nx = (int(floor(clamp(uv.x, 0.0, 0.9999) * 512.0)) + slide) % 464;
  vec3 nz = fetch_noise(nx + 512 * (pick % 4), int(row) + int(ROWS) * (pick / 4));
  o += (nz - vec3(0.50196, 0.50196, 0.50196)) / 0.49804 * NOISE;
  return clamp(o * 0.6 + vec3(0.2, 0.2, 0.2), vec3(0.0, 0.0, 0.0), vec3(1.0, 1.0, 1.0));
}

vec3 light_of(vec3 v) { return pow(max((v - vec3(0.2, 0.2, 0.2)) / 0.6 + vec3(LIFT, LIFT, LIFT), vec3(0.0, 0.0, 0.0)), vec3(GAMMA, GAMMA, GAMMA)); }
vec3 warp_at(int x, int y) { return (fetch_warp(x, y) * 65280.0 + fetch_warp(x, y + 49) * 255.0) / 65535.0 * 2.0 - vec3(1.0, 1.0, 1.0); }
vec3 warp_of(vec2 uv, int top) {
  vec2 g = clamp(uv, vec2(0.0, 0.0), vec2(1.0, 1.0)) * vec2(63.999, 47.999);
  int x = int(floor(g.x));
  int y = int(floor(g.y)) + top;
  vec2 f = fract(g);
  return mix(mix(warp_at(x, y), warp_at(x + 1, y), f.x), mix(warp_at(x, y + 1), warp_at(x + 1, y + 1), f.x), f.y) * WARP;
}
vec3 mask_of(vec2 uv, float width_px) {
  vec3 one = vec3(1.0, 1.0, 1.0);
  vec2 p = vec2(uv.x, uv.y / ASPECT) * COLUMNS;
  vec3 m = one;
  if (MASK == 1 || MASK == 0) {
    vec3 s = vec3(0.5, 0.5, 0.5) + 0.5 * cos(6.2831853 * (vec3(p.x, p.x, p.x) - vec3(0.16667, 0.5, 0.83333)));
    m = s * s / 0.375;
    if (MASK == 0) { float col = floor(p.x); float g = abs(fract(p.y / 1.25 + 0.5 * (col - 2.0 * floor(col * 0.5))) - 0.5); m = m * smoothstep(0.03, 0.11, g) / 0.86; }
  }
  if (MASK == 2) {
    vec3 px = vec3(p.x, p.x, p.x) - vec3(0.0, 0.5, 1.0);
    vec3 py = vec3(p.y, p.y, p.y) - vec3(0.0, 0.288675, 0.57735);
    m = one + (cos(6.2831853 * (px - 0.57735 * py)) + cos(6.2831853 * 1.1547 * py) + cos(6.2831853 * (px + 0.57735 * py))) / 1.5;
  }
  // Finer than the display can show: let it fade to its average instead of making moire.
  return mix(one, m, smoothstep(2.0, 4.0, width_px / COLUMNS));
}

// Pass 2: the beam, the mask, the phosphor and the glass. Gives linear light; 1 is the set's own white. size is the picture's size in pixels.
vec3 crt_tube(vec2 uv, float field, vec2 size, float amount) {
  float parity = field - 2.0 * floor(field * 0.5);
  vec3 dx = warp_of(uv, 0);
  vec3 dy = warp_of(uv, 98);
  float px = ROWS / size.y;
  vec3 e = vec3(0.0, 0.0, 0.0);
  for (int k = 0; k < 2; k++) {
    float part = parity;
    float share = 1.0 - BLEND;
    if (k == 1) { part = 1.0 - parity; share = BLEND; }
    if (share > 0.0) {
      for (int j = -1; j < 2; j++) {
        vec3 l = vec3(0.0, 0.0, 0.0);
        vec3 q = (vec3(uv.y, uv.y, uv.y) + dy) * ROWS - vec3(0.25, 0.25, 0.25) - vec3(0.5, 0.5, 0.5) * part;
        vec3 at = floor(q + vec3(0.5, 0.5, 0.5)) + vec3(float(j), float(j), float(j));
        vec3 ty = (at + vec3(0.5, 0.5, 0.5)) / ROWS;
        l = light_of(vec3(sample_tape(vec2(uv.x + dx.x, ty.x)).x, sample_tape(vec2(uv.x + dx.y, ty.y)).y, sample_tape(vec2(uv.x + dx.z, ty.z)).z));
        vec3 var2 = vec3(SPOT * SPOT + 0.16 * px * px, SPOT * SPOT + 0.16 * px * px, SPOT * SPOT + 0.16 * px * px) + l * (GROWTH * GROWTH);
        e += share * l * exp(-0.5 * (q - at) * (q - at) / var2) / (2.5066 * sqrt(var2));
      }
    }
  }
  vec3 inx = step(vec3(0.0, 0.0, 0.0), vec3(uv.x, uv.x, uv.x) + dx) * step(vec3(uv.x, uv.x, uv.x) + dx, vec3(1.0, 1.0, 1.0));
  vec3 iny = step(vec3(0.0, 0.0, 0.0), vec3(uv.y, uv.y, uv.y) + dy) * step(vec3(uv.y, uv.y, uv.y) + dy, vec3(1.0, 1.0, 1.0));
  e = e * inx * iny * mix(vec3(1.0, 1.0, 1.0), mask_of(uv, size.x), amount);
  // Light that went sideways in the glass and came out somewhere else.
  vec3 h = vec3(0.0, 0.0, 0.0);
  for (int k = 0; k < 12; k++) { float a = float(k) * 2.3999632; float d = HALO_R * sqrt((float(k) + 0.5) / 12.0) * 1.6; h += light_of(sample_tape(clamp(uv + vec2(dx.y, dy.y) + d * vec2(cos(a), sin(a) * ASPECT), vec2(0.0, 0.0), vec2(1.0, 1.0)))) / 12.0; }
  e = (e * (1.0 - HALO) + h * HALO) * GAIN;
  return e.x * sample_tint(uv, 0.0) + e.y * sample_tint(uv, 1.0) + e.z * sample_tint(uv, 2.0);
}
// Linear light to what a monitor is sent, with a soft top so the mask's bright stripes keep their color.
vec3 to_display(vec3 c) {
  vec3 x = max(c, vec3(0.0, 0.0, 0.0));
  vec3 over = max(x - vec3(0.8, 0.8, 0.8), vec3(0.0, 0.0, 0.0));
  x = min(x, vec3(0.8, 0.8, 0.8)) + vec3(0.2, 0.2, 0.2) * (vec3(1.0, 1.0, 1.0) - exp(-5.0 * over));
  return mix(x * 12.92, 1.055 * pow(max(x, vec3(0.00001, 0.00001, 0.00001)), vec3(0.416667, 0.416667, 0.416667)) - vec3(0.055, 0.055, 0.055), step(vec3(0.0031308, 0.0031308, 0.0031308), x));
}
`;

function constants(k) {
  const pal = k.standard === 'PAL', f = (name, v) => ['float', name, n(v)], i = (name, v) => ['int', name, String(v)], vec = (name, a) => [`vec${a.length}`, name, a.map(n)];
  return [f('ROWS', k.rows), f('JITTER', k.jitter_range), f('NOISE', k.noise_range), f('WARP', k.warp_range), i('LUMA_N', k.luma_taps.length), i('CHROMA_N', k.chroma_taps.length), f('LUMA_STEP', k.luma_step), f('CHROMA_STEP', k.chroma_step), vec('GHOST_A', k.ghosts[0]), vec('GHOST_B', k.ghosts[1]), f('LINE_PHASE', pal ? .75 : .5), f('FIELD_PHASE', pal ? .375 : .25), f('CYCLES', k.carrier_cycles), f('CROSS', k.cross_color), f('CRAWL', k.dot_crawl), vec('COLOR_R', k.color[0]), vec('COLOR_G', k.color[1]), vec('COLOR_B', k.color[2]), f('GAMMA', k.gamma), f('LIFT', k.lift), f('GAIN', k.gain), f('SPOT', k.spot), f('GROWTH', k.spot_growth), i('MASK', ['slot', 'grille', 'dots', 'none'].indexOf(k.mask)), f('COLUMNS', k.mask_columns), f('ASPECT', k.aspect), f('HALO', k.halo), f('HALO_R', k.halo_radius), f('BLEND', k.field_blend), ['arr', 'LUMA', k.luma_taps.map(n)], ['arr', 'CHROMA', k.chroma_taps.map(n)]];
}
const cGlsl = (k) => constants(k).map(([t, a, v]) => (t === 'arr' ? `const float ${a}[${v.length}] = float[${v.length}](${v.join(', ')});` : `const ${t} ${a} = ${Array.isArray(v) ? `${t}(${v.join(', ')})` : v};`)).join('\n');
const toHlsl = (s) => s.replace(/\bvec([234])\b/g, 'float$1').replace(/\bmix\(/g, 'lerp(').replace(/\bfract\(/g, 'frac(');
const toWgsl = (s) => s.replace(/^(float|vec[234]|int) (\w+)\(([^)]*)\) \{/gm, (_, t, name, a) => `fn ${name}(${a.split(', ').map((x) => { const [q, m] = x.split(' '); return `${m}: ${q}`; }).join(', ')}) -> ${t} {`).replace(/\b(float|vec[234]|int) (\w+) = /g, 'var $2: $1 = ').replace(/\bfloat\b/g, 'f32').replace(/\bint\b/g, 'i32').replace(/\bvec([234])\b/g, 'vec$1f');
const head = (k, c) => `${c} An exported look from the tape bench: ${k.standard}, ${k.rows} lines a field, ${k.field_rate} fields a second.\n${c} The numbers were measured from the simulation; see look.json. Made by a tool: export again instead of editing.\n`;

export const wgsl = (k) => `${head(k, '//')}
struct Crt { size: vec2f, field: f32, mask_amount: f32 } // the output's size in pixels; floor(seconds * field rate); 0 to 1
@group(0) @binding(0) var<uniform> crt: Crt;
@group(0) @binding(1) var smooth_: sampler; // linear, clamp to edge
@group(0) @binding(2) var picture: texture_2d<f32>; // pass 1: the game. pass 2: what pass 1 wrote
@group(0) @binding(3) var noise_tex: texture_2d<f32>; // the four data pictures: rgba8unorm, never -srgb
@group(0) @binding(4) var lines_tex: texture_2d<f32>;
@group(0) @binding(5) var warp_tex: texture_2d<f32>;
@group(0) @binding(6) var tint_tex: texture_2d<f32>;
${constants(k).map(([t, a, v]) => (t === 'arr' ? `const ${a} = array<f32, ${v.length}>(${v.join(', ')});` : `const ${a}: ${toWgsl(t)} = ${Array.isArray(v) ? `${toWgsl(t)}(${v.join(', ')})` : v};`)).join('\n')}
fn sample_game(uv: vec2f) -> vec3f { return textureSampleLevel(picture, smooth_, uv, 0.0).rgb; }
fn sample_tape(uv: vec2f) -> vec3f { return textureSampleLevel(picture, smooth_, uv, 0.0).rgb; }
fn fetch_noise(x: i32, y: i32) -> vec3f { return textureLoad(noise_tex, vec2i(x, y), 0).rgb; }
fn fetch_lines(x: i32, y: i32) -> vec3f { return textureLoad(lines_tex, vec2i(x, y), 0).rgb; }
fn fetch_warp(x: i32, y: i32) -> vec3f { return textureLoad(warp_tex, vec2i(x, y), 0).rgb; }
fn sample_tint(uv: vec2f, gun: f32) -> vec3f { return textureSampleLevel(tint_tex, smooth_, vec2f(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0.0).rgb; }
${toWgsl(BODY)}
struct V { @builtin(position) at: vec4f, @location(0) uv: vec2f }
@vertex fn vs(@builtin(vertex_index) i: u32) -> V { let p = vec2f(f32((i << 1u) & 2u), f32(i & 2u)); return V(vec4f(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0, 0.0, 1.0), p); }
@fragment fn fs_tape(v: V) -> @location(0) vec4f { return vec4f(crt_tape(v.uv, crt.field), 1.0); }
@fragment fn fs_tube(v: V) -> @location(0) vec4f { return vec4f(to_display(crt_tube(v.uv, crt.field, crt.size, crt.mask_amount)), 1.0); }
`;

export const glsl = (k) => `${head(k, '//')}// OpenGL 3.3. Put "#version 330 core" and one of these before it: "#define CRT_VERTEX", "#define CRT_TAPE", "#define CRT_TUBE".
#ifdef CRT_VERTEX
out vec2 v_uv; // draw 3 vertices with no buffers; uv has its origin at the top left
void main() { vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2)); v_uv = p; gl_Position = vec4(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0, 0.0, 1.0); }
#else
in vec2 v_uv;
out vec4 o_color;
uniform sampler2D picture; // pass 1: the game, drawn the usual way up. pass 2: what pass 1 wrote. Linear, clamp to edge
uniform sampler2D noise_tex; // the four data pictures: GL_RGBA8, never sRGB, first row of the file first
uniform sampler2D lines_tex;
uniform sampler2D warp_tex;
uniform sampler2D tint_tex;
uniform vec2 size; // the output's size in pixels
uniform float field; // floor(seconds * field rate)
uniform float mask_amount; // 0 to 1
${cGlsl(k)}
vec3 sample_game(vec2 uv) { return textureLod(picture, vec2(uv.x, 1.0 - uv.y), 0.0).rgb; }
vec3 sample_tape(vec2 uv) { return textureLod(picture, vec2(uv.x, 1.0 - uv.y), 0.0).rgb; }
vec3 fetch_noise(int x, int y) { return texelFetch(noise_tex, ivec2(x, y), 0).rgb; }
vec3 fetch_lines(int x, int y) { return texelFetch(lines_tex, ivec2(x, y), 0).rgb; }
vec3 fetch_warp(int x, int y) { return texelFetch(warp_tex, ivec2(x, y), 0).rgb; }
vec3 sample_tint(vec2 uv, float gun) { return textureLod(tint_tex, vec2(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0.0).rgb; }
${BODY}
#ifdef CRT_TAPE
void main() { o_color = vec4(crt_tape(v_uv, field), 1.0); }
#else
void main() { o_color = vec4(to_display(crt_tube(v_uv, field, size, mask_amount)), 1.0); }
#endif
#endif
`;

export const hlsl = (k) => `${head(k, '//')}// Shader model 5. Entry points: vs, ps_tape, ps_tube.
cbuffer Crt : register(b0) { float2 size; float field; float mask_amount; }; // the output's size in pixels; floor(seconds * field rate); 0 to 1
SamplerState smooth_ : register(s0); // linear, clamp to edge
Texture2D picture : register(t0); // pass 1: the game. pass 2: what pass 1 wrote
Texture2D noise_tex : register(t1); // the four data pictures: R8G8B8A8_UNORM, never _SRGB
Texture2D lines_tex : register(t2);
Texture2D warp_tex : register(t3);
Texture2D tint_tex : register(t4);
${constants(k).map(([t, a, v]) => (t === 'arr' ? `static const float ${a}[${v.length}] = { ${v.join(', ')} };` : `static const ${toHlsl(t)} ${a} = ${Array.isArray(v) ? `${toHlsl(t)}(${v.join(', ')})` : v};`)).join('\n')}
float3 sample_game(float2 uv) { return picture.SampleLevel(smooth_, uv, 0).rgb; }
float3 sample_tape(float2 uv) { return picture.SampleLevel(smooth_, uv, 0).rgb; }
float3 fetch_noise(int x, int y) { return noise_tex.Load(int3(x, y, 0)).rgb; }
float3 fetch_lines(int x, int y) { return lines_tex.Load(int3(x, y, 0)).rgb; }
float3 fetch_warp(int x, int y) { return warp_tex.Load(int3(x, y, 0)).rgb; }
float3 sample_tint(float2 uv, float gun) { return tint_tex.SampleLevel(smooth_, float2(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0).rgb; }
${toHlsl(BODY)}
struct V { float4 at : SV_Position; float2 uv : TEXCOORD0; };
V vs(uint i : SV_VertexID) { V o; float2 p = float2((i << 1) & 2, i & 2); o.at = float4(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0, 0.0, 1.0); o.uv = p; return o; }
float4 ps_tape(V v) : SV_Target { return float4(crt_tape(v.uv, field), 1.0); }
float4 ps_tube(V v) : SV_Target { return float4(to_display(crt_tube(v.uv, field, size, mask_amount)), 1.0); }
`;

const BODY_TAPE = BODY.slice(0, BODY.indexOf('vec3 light_of(')), BODY_TUBE = BODY.slice(BODY.indexOf('vec3 light_of('));
const gd = (k, mine) => constants(k).filter(([, a]) => new RegExp(`\\b${a}\\b`).test(mine)).map(([t, a, v]) => (t === 'arr' ? `const float ${a}[${v.length}] = float[${v.length}](${v.join(', ')});` : `const ${t} ${a} = ${Array.isArray(v) ? `${t}(${v.join(', ')})` : v};`)).join('\n');
export const godotTape = (k) => `${head(k, '//')}// Pass 1. Put it on a ColorRect that fills a SubViewport of about 768 x ${k.rows}.
shader_type canvas_item;
uniform sampler2D game : filter_linear, repeat_disable; // the game's SubViewport
uniform sampler2D noise_tex : filter_nearest, repeat_disable;
uniform sampler2D lines_tex : filter_nearest, repeat_disable;
${gd(k, BODY_TAPE)}
const float FIELD_RATE = ${n(k.field_rate)};
vec3 sample_game(vec2 uv) { return textureLod(game, uv, 0.0).rgb; }
vec3 fetch_noise(int x, int y) { return texelFetch(noise_tex, ivec2(x, y), 0).rgb; }
vec3 fetch_lines(int x, int y) { return texelFetch(lines_tex, ivec2(x, y), 0).rgb; }
${BODY_TAPE}
void fragment() { COLOR = vec4(crt_tape(UV, floor(TIME * FIELD_RATE)), 1.0); }
`;
const godotHead = (k) => `uniform sampler2D tape : filter_linear, repeat_disable; // the SubViewport of pass 1
uniform sampler2D warp_tex : filter_nearest, repeat_disable;
uniform sampler2D tint_tex : filter_linear, repeat_disable;
uniform float mask_amount : hint_range(0.0, 1.0) = 0.5;
${gd(k, BODY_TUBE)}
const float FIELD_RATE = ${n(k.field_rate)};
vec3 sample_tape(vec2 uv) { return textureLod(tape, uv, 0.0).rgb; }
vec3 fetch_warp(int x, int y) { return texelFetch(warp_tex, ivec2(x, y), 0).rgb; }
vec3 sample_tint(vec2 uv, float gun) { return textureLod(tint_tex, vec2(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0.0).rgb; }
`;
export const godotTube = (k) => `${head(k, '//')}// Pass 2, on the screen. Put it on a ${n(k.aspect)} : 1 ColorRect.
shader_type canvas_item;
${godotHead(k)}${BODY_TUBE}
void fragment() { COLOR = vec4(to_display(crt_tube(UV, floor(TIME * FIELD_RATE), 1.0 / fwidth(UV), mask_amount)), 1.0); }
`;
export const godotScreen = (k) => `${head(k, '//')}// Pass 2, on a TV in a 3D scene. Put it on the screen's mesh; its UVs must run 0 to 1 across the picture.
shader_type spatial;
render_mode specular_schlick_ggx;
${godotHead(k)}uniform float brightness = 1.5;
${BODY_TUBE}
void fragment() { ALBEDO = vec3(0.02); ROUGHNESS = 0.15; EMISSION = crt_tube(UV, floor(TIME * FIELD_RATE), 1.0 / max(fwidth(UV), vec2(0.00001)), mask_amount) * brightness; }
`;

export const readme = (k, notes) => `# A look from the tape bench

Two shader passes and four small data pictures that reproduce how the bench was set when this was exported.

| File | What it is |
|---|---|
| \`crt.wgsl\` / \`crt.glsl\` / \`crt.hlsl\` | Both passes, for WebGPU, OpenGL 3.3 and Direct3D 11 or later |
| \`godot/\` | Both passes for Godot 4, on screen (\`crt_tube\`) or on a TV in a 3D scene (\`crt_screen\`) |
| \`noise.png\` | Eight fields of the noise and interference |
| \`lines.png\` | How far each line of those fields is pushed sideways |
| \`warp.png\` | Where each of the three beams lands: geometry and convergence |
| \`tint.png\` | The color each beam makes across the screen: phosphor, purity, falloff |
| \`look.json\` | Every number, and the bench's settings |
| \`preview.html\` | Open it in Chrome or Edge to see the look |

## Using it

1. Draw the game to a texture, as you would show it (sRGB values, not linear).
2. **Tape pass:** draw a full-screen triangle into an RGBA8 target of about 768 x ${k.rows}, reading the game.
3. **Tube pass:** draw to the screen at ${n(k.aspect)} : 1, reading the target of step 2.

Both take \`field\` = floor(seconds x ${k.field_rate}). \`mask_amount\` sets how strongly the shadow mask shows. Load the four pictures as plain RGBA8, never as sRGB, without mipmaps or compression.

## What is kept and what is not

Kept: sharpness, ringing, color smear, reflections, dot crawl, cross color, noise, line jitter, picture shape, convergence, purity, brightness curve, line width, mask and halation.

Not kept: anything that depends on what happened before or on the picture as a whole, such as the picture swelling with brightness, long phosphor trails, and sync loss that follows the picture. The shaders make no sound, but look.json keeps how the sound was set, for the crt-look program. A look is a snapshot, so changing settings means exporting again.
${notes.length ? `\n## Notes on this one\n\n${notes.map((x) => `- ${x}`).join('\n')}\n` : ''}`;

export const preview = (k, pics) => `<!doctype html><html lang="en"><meta charset="utf-8"><title>Look preview</title>
<style>html,body{margin:0;height:100%;background:#181a1a;color:#dde3e2;font:16px system-ui}canvas{display:block;margin:auto;height:92vh;aspect-ratio:${n(k.aspect)};max-width:100vw}p{margin:8px;text-align:center}</style>
<canvas id="c"></canvas><p><label>Show a picture of your own <input type="file" accept="image/*"></label> <label>Mask <input id="m" type="range" min="0" max="1" step=".01" value=".5"></label></p>
<script type="module">
const LOOK = ${JSON.stringify({ rows: k.rows, rate: k.field_rate })}, PICS = ${JSON.stringify(pics)}, CODE = ${JSON.stringify(wgsl(k)).replaceAll('</', '<\\/')};
const c = document.querySelector('#c'), a = await navigator.gpu?.requestAdapter(); if (!a) { document.body.textContent = 'This preview needs WebGPU: open it in Chrome or Edge.'; throw 0; } const d = await a.requestDevice(), x = c.getContext('webgpu'), format = navigator.gpu.getPreferredCanvasFormat(); x.configure({ device: d, format });
const load = async (u) => { const b = await createImageBitmap(await (await fetch(u)).blob(), { colorSpaceConversion: 'none', premultiplyAlpha: 'none' }), t = d.createTexture({ size: [b.width, b.height], format: 'rgba8unorm', usage: 22 }); d.queue.copyExternalImageToTexture({ source: b }, { texture: t }, [b.width, b.height]); return t.createView(); }; const data = []; for (const n of ['noise', 'lines', 'warp', 'tint']) data.push(await load(PICS[n]));
const m = d.createShaderModule({ code: CODE }), bgl = d.createBindGroupLayout({ entries: [{ binding: 0, visibility: 2, buffer: {} }, { binding: 1, visibility: 2, sampler: {} }, ...[2, 3, 4, 5, 6].map((binding) => ({ binding, visibility: 2, texture: {} }))] }), layout = d.createPipelineLayout({ bindGroupLayouts: [bgl] }), pipe = (e, f) => d.createRenderPipeline({ layout, vertex: { module: m }, fragment: { module: m, entryPoint: e, targets: [{ format: f }] } }), p1 = pipe('fs_tape', 'rgba8unorm'), p2 = pipe('fs_tube', format), s = d.createSampler({ magFilter: 'linear', minFilter: 'linear' });
const game = d.createTexture({ size: [960, 720], format: 'rgba8unorm', usage: 22 }), mid = d.createTexture({ size: [768, LOOK.rows], format: 'rgba8unorm', usage: 20 }), ub = d.createBuffer({ size: 16, usage: 72 }), bind = (v) => d.createBindGroup({ layout: bgl, entries: [{ binding: 0, resource: { buffer: ub } }, { binding: 1, resource: s }, ...[v, ...data].map((resource, i) => ({ binding: i + 2, resource }))] }), g1 = bind(game.createView()), g2 = bind(mid.createView());
const o = new OffscreenCanvas(960, 720), q = o.getContext('2d'); let own = null; document.querySelector('input').onchange = async (e) => { own = await createImageBitmap(e.target.files[0]); };
const scene = (t) => { if (own) { q.drawImage(own, 0, 0, 960, 720); return; } q.fillStyle = '#203a5c'; q.fillRect(0, 0, 960, 720); q.fillStyle = '#4c8f4a'; q.fillRect(0, 560, 960, 160); for (let i = 0; i < 9; i++) { q.fillStyle = i % 2 ? '#c8553d' : '#e8c547'; q.fillRect(((i * 140 - t * 90) % 1260 + 1260) % 1260 - 150, 430 - (i % 3) * 90, 100, 36); } q.fillStyle = '#fff'; q.beginPath(); q.arc(300, 520 - Math.abs(Math.sin(t * 3)) * 180, 36, 0, 7); q.fill(); q.font = '700 44px system-ui'; q.fillText('SCORE ' + String(Math.floor(t * 100)).padStart(6, '0'), 60, 100); };
const T0 = performance.now(); globalThis.draw = (t) => { const w = Math.round(c.clientWidth * devicePixelRatio), h = Math.round(c.clientHeight * devicePixelRatio); if (c.width !== w || c.height !== h) { c.width = w; c.height = h; } scene(t); d.queue.copyExternalImageToTexture({ source: o }, { texture: game }, [960, 720]); d.queue.writeBuffer(ub, 0, new Float32Array([w, h, Math.floor(t * LOOK.rate), +document.querySelector('#m').value])); const e = d.createCommandEncoder(); for (const [view, p, g] of [[mid.createView(), p1, g1], [x.getCurrentTexture().createView(), p2, g2]]) { const r = e.beginRenderPass({ colorAttachments: [{ view, loadOp: 'clear', storeOp: 'store' }] }); r.setPipeline(p); r.setBindGroup(0, g); r.draw(3); r.end(); } d.queue.submit([e.finish()]); };
const loop = () => { draw((performance.now() - T0) / 1000); requestAnimationFrame(loop); }; loop(); globalThis.up = 'ok';
</script></html>
`;
