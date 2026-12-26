// An exported look from the tape bench: NTSC, 241 lines a field, 59.94 fields a second.
// The numbers were measured from the simulation; see look.json. Made by a tool: export again instead of editing.
// Pass 1. Put it on a ColorRect that fills a SubViewport of about 768 x 241.
shader_type canvas_item;
uniform sampler2D game : filter_linear, repeat_disable; // the game's SubViewport
uniform sampler2D noise_tex : filter_nearest, repeat_disable;
uniform sampler2D lines_tex : filter_nearest, repeat_disable;
const float ROWS = 241.0;
const float JITTER = 0.058331;
const float NOISE = 0.91136;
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
const float LUMA[17] = float[17](0.0148, -0.00635, -0.016, 0.03575, -0.01506, -0.07298, 0.21049, 0.52829, 0.35002, -0.00817, -0.04933, 0.02971, 0.00516, -0.01285, 0.00535, 0.00274, -0.00158);
const float CHROMA[13] = float[13](-0.03708, -0.03762, 0.00294, 0.09248, 0.20298, 0.27725, 0.27213, 0.19321, 0.08867, 0.00849, -0.02604, -0.02466, -0.01274);
const float FIELD_RATE = 59.94;
vec3 sample_game(vec2 uv) { return textureLod(game, uv, 0.0).rgb; }
vec3 fetch_noise(int x, int y) { return texelFetch(noise_tex, ivec2(x, y), 0).rgb; }
vec3 fetch_lines(int x, int y) { return texelFetch(lines_tex, ivec2(x, y), 0).rgb; }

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


void fragment() { COLOR = vec4(crt_tape(UV, floor(TIME * FIELD_RATE)), 1.0); }
