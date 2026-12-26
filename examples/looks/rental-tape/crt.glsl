// An exported look from the tape bench: NTSC, 241 lines a field, 59.94 fields a second.
// The numbers were measured from the simulation; see look.json. Made by a tool: export again instead of editing.
// OpenGL 3.3. Put "#version 330 core" and one of these before it: "#define CRT_VERTEX", "#define CRT_TAPE", "#define CRT_TUBE".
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
const float ROWS = 241.0;
const float JITTER = 0.058331;
const float NOISE = 0.91136;
const float WARP = 0.042131;
const int LUMA_N = 17;
const int CHROMA_N = 13;
const float LUMA_STEP = 0.0025;
const float CHROMA_STEP = 0.006;
const vec2 GHOST_A = vec2(0.0, 0.0);
const vec2 GHOST_B = vec2(0.0, 0.0);
const float LINE_PHASE = 0.5;
const float FIELD_PHASE = 0.25;
const float CYCLES = 188.48;
const float CROSS = 0.0;
const float CRAWL = 0.0;
const vec4 COLOR_R = vec4(1.0504, -0.064296, -0.0023936, 0.0021711);
const vec4 COLOR_G = vec4(-0.019158, 1.0453, -0.014405, -0.0060946);
const vec4 COLOR_B = vec4(-0.040735, -0.019396, 1.0435, 0.0043985);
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
const float LUMA[17] = float[17](0.0148, -0.00635, -0.016, 0.03575, -0.01506, -0.07298, 0.21049, 0.52829, 0.35002, -0.00817, -0.04933, 0.02971, 0.00516, -0.01285, 0.00535, 0.00274, -0.00158);
const float CHROMA[13] = float[13](-0.03708, -0.03762, 0.00294, 0.09248, 0.20298, 0.27725, 0.27213, 0.19321, 0.08867, 0.00849, -0.02604, -0.02466, -0.01274);
vec3 sample_game(vec2 uv) { return textureLod(picture, vec2(uv.x, 1.0 - uv.y), 0.0).rgb; }
vec3 sample_tape(vec2 uv) { return textureLod(picture, vec2(uv.x, 1.0 - uv.y), 0.0).rgb; }
vec3 fetch_noise(int x, int y) { return texelFetch(noise_tex, ivec2(x, y), 0).rgb; }
vec3 fetch_lines(int x, int y) { return texelFetch(lines_tex, ivec2(x, y), 0).rgb; }
vec3 fetch_warp(int x, int y) { return texelFetch(warp_tex, ivec2(x, y), 0).rgb; }
vec3 sample_tint(vec2 uv, float gun) { return textureLod(tint_tex, vec2(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0.0).rgb; }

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

#ifdef CRT_TAPE
void main() { o_color = vec4(crt_tape(v_uv, field), 1.0); }
#else
void main() { o_color = vec4(to_display(crt_tube(v_uv, field, size, mask_amount)), 1.0); }
#endif
#endif
