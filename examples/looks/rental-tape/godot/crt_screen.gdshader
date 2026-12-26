// An exported look from the tape bench: NTSC, 241 lines a field, 59.94 fields a second.
// The numbers were measured from the simulation; see look.json. Made by a tool: export again instead of editing.
// Pass 2, on a TV in a 3D scene. Put it on the screen's mesh; its UVs must run 0 to 1 across the picture.
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D tape : filter_linear, repeat_disable; // the SubViewport of pass 1
uniform sampler2D warp_tex : filter_nearest, repeat_disable;
uniform sampler2D tint_tex : filter_linear, repeat_disable;
uniform float mask_amount : hint_range(0.0, 1.0) = 0.5;
const float ROWS = 241.0;
const float WARP = 0.042131;
const float GAMMA = 2.2;
const float LIFT = -0.02;
const float GAIN = 0.96887;
const float SPOT = 0.22736;
const float GROWTH = 0.16298;
const int MASK = 0;
const float COLUMNS = 645.16;
const float ASPECT = 1.3333;
const float HALO = 0.05451;
const float HALO_R = 0.078;
const float BLEND = 0.23296;
const float FIELD_RATE = 59.94;
vec3 sample_tape(vec2 uv) { return textureLod(tape, uv, 0.0).rgb; }
vec3 fetch_warp(int x, int y) { return texelFetch(warp_tex, ivec2(x, y), 0).rgb; }
vec3 sample_tint(vec2 uv, float gun) { return textureLod(tint_tex, vec2(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0.0).rgb; }
uniform float brightness = 1.5;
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

void fragment() { ALBEDO = vec3(0.02); ROUGHNESS = 0.15; EMISSION = crt_tube(UV, floor(TIME * FIELD_RATE), 1.0 / max(fwidth(UV), vec2(0.00001)), mask_amount) * brightness; }
