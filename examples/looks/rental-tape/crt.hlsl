// An exported look from the tape bench: NTSC, 241 lines a field, 59.94 fields a second.
// The numbers were measured from the simulation; see look.json. Made by a tool: export again instead of editing.
// Shader model 5. Entry points: vs, ps_tape, ps_tube.
cbuffer Crt : register(b0) { float2 size; float field; float mask_amount; }; // the output's size in pixels; floor(seconds * field rate); 0 to 1
SamplerState smooth_ : register(s0); // linear, clamp to edge
Texture2D picture : register(t0); // pass 1: the game. pass 2: what pass 1 wrote
Texture2D noise_tex : register(t1); // the four data pictures: R8G8B8A8_UNORM, never _SRGB
Texture2D lines_tex : register(t2);
Texture2D warp_tex : register(t3);
Texture2D tint_tex : register(t4);
static const float ROWS = 241.0;
static const float JITTER = 0.058331;
static const float NOISE = 0.91136;
static const float WARP = 0.042131;
static const int LUMA_N = 17;
static const int CHROMA_N = 13;
static const float LUMA_STEP = 0.0025;
static const float CHROMA_STEP = 0.006;
static const float2 GHOST_A = float2(0.0, 0.0);
static const float2 GHOST_B = float2(0.0, 0.0);
static const float LINE_PHASE = 0.5;
static const float FIELD_PHASE = 0.25;
static const float CYCLES = 188.48;
static const float CROSS = 0.0;
static const float CRAWL = 0.0;
static const float4 COLOR_R = float4(1.0504, -0.064296, -0.0023936, 0.0021711);
static const float4 COLOR_G = float4(-0.019158, 1.0453, -0.014405, -0.0060946);
static const float4 COLOR_B = float4(-0.040735, -0.019396, 1.0435, 0.0043985);
static const float GAMMA = 2.2;
static const float LIFT = -0.02;
static const float GAIN = 0.96887;
static const float SPOT = 0.22736;
static const float GROWTH = 0.16298;
static const int MASK = 0;
static const float COLUMNS = 645.16;
static const float ASPECT = 1.3333;
static const float HALO = 0.05451;
static const float HALO_R = 0.078;
static const float BLEND = 0.23296;
static const float LUMA[17] = { 0.0148, -0.00635, -0.016, 0.03575, -0.01506, -0.07298, 0.21049, 0.52829, 0.35002, -0.00817, -0.04933, 0.02971, 0.00516, -0.01285, 0.00535, 0.00274, -0.00158 };
static const float CHROMA[13] = { -0.03708, -0.03762, 0.00294, 0.09248, 0.20298, 0.27725, 0.27213, 0.19321, 0.08867, 0.00849, -0.02604, -0.02466, -0.01274 };
float3 sample_game(float2 uv) { return picture.SampleLevel(smooth_, uv, 0).rgb; }
float3 sample_tape(float2 uv) { return picture.SampleLevel(smooth_, uv, 0).rgb; }
float3 fetch_noise(int x, int y) { return noise_tex.Load(int3(x, y, 0)).rgb; }
float3 fetch_lines(int x, int y) { return lines_tex.Load(int3(x, y, 0)).rgb; }
float3 fetch_warp(int x, int y) { return warp_tex.Load(int3(x, y, 0)).rgb; }
float3 sample_tint(float2 uv, float gun) { return tint_tex.SampleLevel(smooth_, float2(uv.x, (clamp(uv.y, 0.003, 0.997) + gun) / 3.0), 0).rgb; }

float hash1(float x) { return frac(sin(x * 12.9898) * 43758.5453); }
float3 to_yuv(float3 c) { float y = dot(c, float3(0.299, 0.587, 0.114)); return float3(y, 0.492 * (c.z - y), 0.877 * (c.x - y)); }

// Pass 1: what the cable, the tape and the decoder do to the picture. uv has its origin at the top left.
float3 crt_tape(float2 uv, float field) {
  float row = min(floor(uv.y * ROWS), ROWS - 1.0);
  float parity = field - 2.0 * floor(field * 0.5);
  float f8 = field - 8.0 * floor(field / 8.0);
  int pick = int(floor(hash1(field - 4096.0 * floor(field / 4096.0)) * 7.999));
  float3 ln = fetch_lines(pick, int(row));
  float u = uv.x - ((ln.x * 65280.0 + ln.y * 255.0) / 65535.0 * 2.0 - 1.0) * JITTER;
  float v = (row + 0.25 + 0.5 * parity) / ROWS;
  float y = 0.0;
  float2 uvc = float2(0.0, 0.0);
  for (int i = 0; i < LUMA_N; i++) { y += LUMA[i] * to_yuv(sample_game(float2(u - (float(i) - float(LUMA_N / 2)) * LUMA_STEP, v))).x; }
  for (int i = 0; i < CHROMA_N; i++) { uvc += CHROMA[i] * to_yuv(sample_game(float2(u - (float(i) - float(CHROMA_N / 2)) * CHROMA_STEP, v))).yz; }
  y = (y + GHOST_A.y * to_yuv(sample_game(float2(u - GHOST_A.x, v))).x + GHOST_B.y * to_yuv(sample_game(float2(u - GHOST_B.x, v))).x) / (1.0 + GHOST_A.y + GHOST_B.y);
  float ph = 6.2831853 * (LINE_PHASE * row + FIELD_PHASE * f8);
  float at = ph + 6.2831853 * CYCLES * u;
  for (int i = 0; i < 8; i++) { float o = (float(i) - 3.5) * 0.25; float q = to_yuv(sample_game(float2(u + o / CYCLES, v))).x * CROSS * 0.25; float w = at + 6.2831853 * o; uvc += q * float2(sin(w), cos(w)); }
  y += CRAWL * (uvc.x * sin(at) + uvc.y * cos(at));
  float r = y + uvc.y / 0.877;
  float b = y + uvc.x / 0.492;
  float4 c = float4(r, (y - 0.299 * r - 0.114 * b) / 0.587, b, 1.0);
  float3 o = float3(dot(COLOR_R, c), dot(COLOR_G, c), dot(COLOR_B, c));
  int slide = int(floor(hash1(field * 0.37 + 5.0) * 463.0));
  int nx = (int(floor(clamp(uv.x, 0.0, 0.9999) * 512.0)) + slide) % 464;
  float3 nz = fetch_noise(nx + 512 * (pick % 4), int(row) + int(ROWS) * (pick / 4));
  o += (nz - float3(0.50196, 0.50196, 0.50196)) / 0.49804 * NOISE;
  return clamp(o * 0.6 + float3(0.2, 0.2, 0.2), float3(0.0, 0.0, 0.0), float3(1.0, 1.0, 1.0));
}

float3 light_of(float3 v) { return pow(max((v - float3(0.2, 0.2, 0.2)) / 0.6 + float3(LIFT, LIFT, LIFT), float3(0.0, 0.0, 0.0)), float3(GAMMA, GAMMA, GAMMA)); }
float3 warp_at(int x, int y) { return (fetch_warp(x, y) * 65280.0 + fetch_warp(x, y + 49) * 255.0) / 65535.0 * 2.0 - float3(1.0, 1.0, 1.0); }
float3 warp_of(float2 uv, int top) {
  float2 g = clamp(uv, float2(0.0, 0.0), float2(1.0, 1.0)) * float2(63.999, 47.999);
  int x = int(floor(g.x));
  int y = int(floor(g.y)) + top;
  float2 f = frac(g);
  return lerp(lerp(warp_at(x, y), warp_at(x + 1, y), f.x), lerp(warp_at(x, y + 1), warp_at(x + 1, y + 1), f.x), f.y) * WARP;
}
float3 mask_of(float2 uv, float width_px) {
  float3 one = float3(1.0, 1.0, 1.0);
  float2 p = float2(uv.x, uv.y / ASPECT) * COLUMNS;
  float3 m = one;
  if (MASK == 1 || MASK == 0) {
    float3 s = float3(0.5, 0.5, 0.5) + 0.5 * cos(6.2831853 * (float3(p.x, p.x, p.x) - float3(0.16667, 0.5, 0.83333)));
    m = s * s / 0.375;
    if (MASK == 0) { float col = floor(p.x); float g = abs(frac(p.y / 1.25 + 0.5 * (col - 2.0 * floor(col * 0.5))) - 0.5); m = m * smoothstep(0.03, 0.11, g) / 0.86; }
  }
  if (MASK == 2) {
    float3 px = float3(p.x, p.x, p.x) - float3(0.0, 0.5, 1.0);
    float3 py = float3(p.y, p.y, p.y) - float3(0.0, 0.288675, 0.57735);
    m = one + (cos(6.2831853 * (px - 0.57735 * py)) + cos(6.2831853 * 1.1547 * py) + cos(6.2831853 * (px + 0.57735 * py))) / 1.5;
  }
  // Finer than the display can show: let it fade to its average instead of making moire.
  return lerp(one, m, smoothstep(2.0, 4.0, width_px / COLUMNS));
}

// Pass 2: the beam, the mask, the phosphor and the glass. Gives linear light; 1 is the set's own white. size is the picture's size in pixels.
float3 crt_tube(float2 uv, float field, float2 size, float amount) {
  float parity = field - 2.0 * floor(field * 0.5);
  float3 dx = warp_of(uv, 0);
  float3 dy = warp_of(uv, 98);
  float px = ROWS / size.y;
  float3 e = float3(0.0, 0.0, 0.0);
  for (int k = 0; k < 2; k++) {
    float part = parity;
    float share = 1.0 - BLEND;
    if (k == 1) { part = 1.0 - parity; share = BLEND; }
    if (share > 0.0) {
      for (int j = -1; j < 2; j++) {
        float3 l = float3(0.0, 0.0, 0.0);
        float3 q = (float3(uv.y, uv.y, uv.y) + dy) * ROWS - float3(0.25, 0.25, 0.25) - float3(0.5, 0.5, 0.5) * part;
        float3 at = floor(q + float3(0.5, 0.5, 0.5)) + float3(float(j), float(j), float(j));
        float3 ty = (at + float3(0.5, 0.5, 0.5)) / ROWS;
        l = light_of(float3(sample_tape(float2(uv.x + dx.x, ty.x)).x, sample_tape(float2(uv.x + dx.y, ty.y)).y, sample_tape(float2(uv.x + dx.z, ty.z)).z));
        float3 var2 = float3(SPOT * SPOT + 0.16 * px * px, SPOT * SPOT + 0.16 * px * px, SPOT * SPOT + 0.16 * px * px) + l * (GROWTH * GROWTH);
        e += share * l * exp(-0.5 * (q - at) * (q - at) / var2) / (2.5066 * sqrt(var2));
      }
    }
  }
  float3 inx = step(float3(0.0, 0.0, 0.0), float3(uv.x, uv.x, uv.x) + dx) * step(float3(uv.x, uv.x, uv.x) + dx, float3(1.0, 1.0, 1.0));
  float3 iny = step(float3(0.0, 0.0, 0.0), float3(uv.y, uv.y, uv.y) + dy) * step(float3(uv.y, uv.y, uv.y) + dy, float3(1.0, 1.0, 1.0));
  e = e * inx * iny * lerp(float3(1.0, 1.0, 1.0), mask_of(uv, size.x), amount);
  // Light that went sideways in the glass and came out somewhere else.
  float3 h = float3(0.0, 0.0, 0.0);
  for (int k = 0; k < 12; k++) { float a = float(k) * 2.3999632; float d = HALO_R * sqrt((float(k) + 0.5) / 12.0) * 1.6; h += light_of(sample_tape(clamp(uv + float2(dx.y, dy.y) + d * float2(cos(a), sin(a) * ASPECT), float2(0.0, 0.0), float2(1.0, 1.0)))) / 12.0; }
  e = (e * (1.0 - HALO) + h * HALO) * GAIN;
  return e.x * sample_tint(uv, 0.0) + e.y * sample_tint(uv, 1.0) + e.z * sample_tint(uv, 2.0);
}
// Linear light to what a monitor is sent, with a soft top so the mask's bright stripes keep their color.
float3 to_display(float3 c) {
  float3 x = max(c, float3(0.0, 0.0, 0.0));
  float3 over = max(x - float3(0.8, 0.8, 0.8), float3(0.0, 0.0, 0.0));
  x = min(x, float3(0.8, 0.8, 0.8)) + float3(0.2, 0.2, 0.2) * (float3(1.0, 1.0, 1.0) - exp(-5.0 * over));
  return lerp(x * 12.92, 1.055 * pow(max(x, float3(0.00001, 0.00001, 0.00001)), float3(0.416667, 0.416667, 0.416667)) - float3(0.055, 0.055, 0.055), step(float3(0.0031308, 0.0031308, 0.0031308), x));
}

struct V { float4 at : SV_Position; float2 uv : TEXCOORD0; };
V vs(uint i : SV_VertexID) { V o; float2 p = float2((i << 1) & 2, i & 2); o.at = float4(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0, 0.0, 1.0); o.uv = p; return o; }
float4 ps_tape(V v) : SV_Target { return float4(crt_tape(v.uv, field), 1.0); }
float4 ps_tube(V v) : SV_Target { return float4(to_display(crt_tube(v.uv, field, size, mask_amount)), 1.0); }
