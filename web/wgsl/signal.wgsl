// ---------- Source: the program's picture at each sample, then the encoder ----------
fn bars(u: f32, v: f32) -> vec3f {
  let i = u32(clamp(u, 0.0, 0.9999) * 7.0); let hi = array<vec3f, 7>(vec3f(1), vec3f(1, 1, 0), vec3f(0, 1, 1), vec3f(0, 1, 0), vec3f(1, 0, 1), vec3f(1, 0, 0), vec3f(0, 0, 1));
  if (v < 0.67) { return hi[i] * 0.75; }
  if (v < 0.75) { let k = 6u - i; return select(hi[k] * 0.75, vec3f(0), (i & 1u) == 1u); }
  let x = u * 7.0;
  if (x < 1.25) { return vec3f(0.0, 0.0759, 0.2316); } if (x < 2.5) { return vec3f(1); } if (x < 3.75) { return vec3f(0.1235, 0.0, 0.2583); }
  if (x > 5.0 && x < 5.333) { return vec3f(-0.04); } if (x > 5.666 && x < 6.0) { return vec3f(0.04); }
  return vec3f(0);
}
fn card(u: f32, v: f32) -> vec3f {
  let t = f32(P.block) * P.secs;
  switch (P.pattern) {
    case 0u: { return bars(u, v); }
    case 1u: { let f = array<f32, 6>(0.5, 1.0, 2.0, 3.0, 3.58, 4.2); if (u < 0.1) { return vec3f(1.0); } let x = (u - 0.12) / 0.88 * 6.0; if (x < 0.0) { return vec3f(0.5); } let k = u32(x); if (fract(x) > 0.86) { return vec3f(0.5); } return vec3f(0.5 + 0.35 * sin(TAU * f[min(k, 5u)] * u * 52.66)); }
    case 2u: { let g = abs(fract(vec2f(u * 16.0, v * 12.0) + 0.5) - 0.5) / vec2f(16.0, 12.0); let c = length((vec2f(u, v) - 0.5) * vec2f(4.0, 3.0)); return vec3f(select(0.0, 1.0, g.x < 0.0014 || g.y < 0.0024 || abs(c - 1.3) < 0.008)); }
    case 3u: { // a sunset with a car's worth of motion
      let sky = mix(vec3f(0.95, 0.45, 0.35), vec3f(0.16, 0.12, 0.42), smoothstep(0.62, 0.0, v)); let sun = vec2f(0.5 + 0.12 * sin(t * 0.3), 0.42); let d = length((vec2f(u, v) - sun) * vec2f(1.333, 1.0));
      var c = sky; if (d < 0.17 && fract(v * 22.0) > (v - 0.3) * 2.2) { c = mix(vec3f(1.0, 0.85, 0.3), vec3f(1.0, 0.25, 0.5), (v - 0.25) * 3.0); }
      if (v > 0.6) { let z = 0.4 / (v - 0.585); let gx = abs(fract((u - 0.5) * z * 5.0) - 0.5); let gz = abs(fract(z * 2.0 + t * 1.6) - 0.5); let w = 0.02 * z; c = vec3f(0.05, 0.02, 0.12) + vec3f(0.1, 0.85, 0.95) * (smoothstep(0.5 - w, 0.5, gx) + smoothstep(0.42, 0.5, gz)) * clamp(1.6 / z, 0.0, 1.0); }
      let b = vec2f(fract(t * 0.21), 0.3 + 0.18 * abs(sin(t * 2.4))); if (length((vec2f(u, v) - b) * vec2f(1.333, 1.0)) < 0.045) { c = vec3f(0.95, 0.95, 0.9); }
      return c; }
    case 4u: { return vec3f(1); }
    case 5u: { return vec3f(0); }
    case 6u: { if (v > 0.5) { return vec3f(select(0.0, 1.0, u > 0.55 && u < 0.9)); } let x = (u - 0.25) * 52.66; return vec3f(select(0.0, 1.0, u > 0.55 && u < 0.9) + select(0.0, pow(cos(x * 6.2832 * 1.0), 2.0), abs(x) < 0.25)); }
    default: { let q = (vec2f(u, v) - 0.5) * vec2f(1.333, 1.0); return vec3f(0.5 + 0.5 * cos(520.0 * dot(q, q) * 0.8 + t * 2.0)); }
  }
}
const ACT0 = 9.4; const FRONT = 1.5; // us from sync's leading edge to the picture; and of front porch
@compute @workgroup_size(256) fn picture(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let r = raster(n); let half = P.lines / 2u; let fld = select(0u, 1u, r.x > half || (r.x == half && r.y >= P.line_n / 2u));
  let first = select(21u, 23u, P.pal == 1u); let ln = r.x - fld * (half + 1u) + select(0u, 0u, fld == 0u); let u = (f32(r.y) - us(ACT0)) / (f32(P.line_n) - us(ACT0 + FRONT));
  var c = vec3f(0); let rows = f32(half - first) * 2.0; let row = (f32(i32(ln) - i32(first)) * 2.0 + f32(fld));
  if (row >= 0.0 && u > -0.01 && u < 1.01 && ln < half) { let v = (row + 0.5) / rows; if (P.src == 1u) { c = textureSampleLevel(pic, smp, vec2f(u, v), 0.0).rgb; c *= step(0.0, u) * step(u, 1.0); } else { c = card(u, v); c *= step(0.0, u) * step(u, 1.0); } }
  let y = dot(c, vec3f(0.299, 0.587, 0.114)); wr(PY, n, y); wr(PU, n, 0.492 * (c.b - y)); wr(PV, n, 0.877 * (c.r - y));
}
fn edge(x: f32) -> f32 { return smoothstep(-1.6, 1.6, x); }
fn pulse(x: f32, w: f32) -> f32 { return edge(x) - edge(x - w); }
@compute @workgroup_size(256) fn encode(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let r = raster(n); let x = f32(r.y); let ll = f32(P.line_n);
  // Half lines from the field's start say which kind of sync this is.
  let k = r.x * P.line_n + r.y; let f1 = P.frame_n / 2u; let fk = select(k, k - f1, k >= f1); let hl = P.line_n / 2u; let hn = fk / hl; let hx = f32(fk % hl); let eq = select(6u, 5u, P.pal == 1u);
  var sync = 0.0; let burst_ok = hn >= eq * 3u;
  if (hn >= eq * 3u) { sync = pulse(x, us(4.7)) + pulse(x - ll, us(4.7)); } else if (hn >= eq && hn < eq * 2u) { sync = pulse(hx, f32(hl) - us(4.7)) + edge(hx - f32(hl)); } else { sync = pulse(hx, us(2.35)) + edge(hx - f32(hl)); }
  let th = scph(n); let odd = P.pal == 1u && (r.x & 1u) == 1u; let sw = select(1.0, -1.0, odd);
  let setup = select(0.075, 0.0, P.pal == 1u); let live = step(us(ACT0), x) * step(x, ll - us(FRONT)) * f32(hn >= 41u);
  let y = fir(PY, 0u, n); let uv = vec2f(fir(PU, 1u, n), fir(PV, 1u, n)); let lvl = select(0.714, 0.7, P.pal == 1u);
  let bx = select(us(5.3), us(5.6), P.pal == 1u); let bw = select(us(2.514), us(2.25), P.pal == 1u); let be = pulse(x - bx, bw) * f32(burst_ok);
  var c = (uv.x * sin(th) + sw * uv.y * cos(th)) * (lvl * (1.0 - setup));
  if (P.pal == 1u) { c += be * 0.15 * 0.7071 * (-sin(th) + sw * cos(th)); } else { c += -be * 0.1429 * sin(th); }
  wr(SY, n, (y * (1.0 - setup) + setup * live) * lvl - sync * select(0.2857, 0.3, P.pal == 1u)); wr(SC, n, c);
}
// ---------- A cable: a = output pair, b = input pair, c = filter, d = victim, e = 1: both on one wire ----------
@compute @workgroup_size(256) fn wire(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let s = stray(W.d, n).x + 1.2e-4 * gauss(n * 2u + W.d).x;
  if (W.e == 1u) { var v = 0.0; for (var k = 0u; k < 64u; k++) { let m = n + 32u - k; v += T[W.c * FIR + k] * (rd(W.b, m) + rd(W.b + 1u, m)); } wr(W.a, n, v + s); wr(W.a + 1u, n, 0.0); }
  else { let y = fir(W.b, W.c, n); let c = fir(W.b + 1u, W.c, n); wr(W.a, n, y + s + 0.006 * c); wr(W.a + 1u, n, c + s * 0.7 + 0.006 * y); }
}
@compute @workgroup_size(256) fn copy2(@builtin(global_invocation_id) id: vec3u) { if (id.x >= W.count) { return; } let n = W.start + id.x; wr(W.a, n, rd(W.b, n)); wr(W.a + 1u, n, select(rd(W.b + 1u, n), 0.0, W.e == 1u)); }

// ---------- Television channel. a = instance (0 off air, 1 the deck's modulator), b = input pair ----------
@compute @workgroup_size(256) fn tx(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let v = rd(W.b, n) + rd(W.b + 1u, n); let env = clamp(0.75 - v / 0.714 * 0.625, 0.02, 1.1);
  let up = select(4.5, 5.5, P.pal == 1u) / P.fs; let r = rel(n); let ph = TAU * fract(f32(r % 4096) * up + f32(r / 4096) * fract(4096.0 * up)); let snd = 0.18 * cis(ph + 3.0 * sin(TAU * f32(r) * 4e-4 / P.fs));
  let o = RF + 5u * W.a; wr(o, n, env + snd.x); wr(o + 1u, n, snd.y);
}
@compute @workgroup_size(256) fn air(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let o = RF + 5u * W.a; var z = cfir(o, o + 1u, 9u + W.a, n); let g = gauss(pcg(n) + W.a * 99u);
  if (W.a == 0u) {
    let a = n - u32(P.g1_d); let b = n - u32(P.g2_d); // a reflection comes later and turned
    z += P.g1 * cmul(cis(P.g1_d * 9.7), vec2f(rd(o, a), rd(o + 1u, a))) + P.g2 * cmul(cis(P.g2_d * 5.3), vec2f(rd(o, b), rd(o + 1u, b)));
    let q = n + 300123u; let r = f32(rel(n)); z += P.co * (0.45 + 0.35 * step(us(4.7), f32((q * 1u) % (P.line_n + 1u)))) * cis(TAU * fract(r * P.co_f + f32(P.block % 4096u) * fract(P.co_f * f32(P.n))));
    z = z * P.rf_level + stray(2u, n) * 1000.0 + P.rf_noise * g;
  } else { z = z * 1.2 + stray(1u, n) * 30.0 + P.rf_noise * g; }
  wr(o + 2u, n, z.x); wr(o + 3u, n, z.y);
}
@compute @workgroup_size(256) fn ifstrip(@builtin(global_invocation_id) id: vec3u) { // over the sent pair, which is done with
  if (id.x >= W.count) { return; } let n = W.start + id.x; let o = RF + 5u * W.a; let z = cfir(o + 2u, o + 3u, 11u + W.a, n); wr(64u + 2u * W.a, n, z.x); wr(65u + 2u * W.a, n, z.y);
}
// Carrier of each 512 samples, then one loop over them: the detector's phase lock and the gain control.
@compute @workgroup_size(16) fn carrier(@builtin(global_invocation_id) id: vec3u) {
  let c = (W.start >> 9u) + id.x; if (id.x > (W.count >> 9u) + 1u) { return; } var s = vec2f(0); var pk = 0.0; for (var i = 0u; i < 512u; i++) { let n = (c << 9u) + i; let z = vec2f(rd(64u + 2u * W.a, n), rd(65u + 2u * W.a, n)); s += z; pk = max(pk, length(z)); }
  let o = (3u + W.a) * LS + LCH + (c & 2047u) * 4u; L[o] = s.x / 512.0; L[o + 1u] = s.y / 512.0; L[o + 2u] = pk;
}
@compute @workgroup_size(1) fn agc() { // k reaches the chunk the next block starts with
  let h = (3u + W.a) * LS; let c0 = W.start >> 9u; let k = (W.count >> 9u) + 2u; var ph = L[h]; var fr = L[h + 1u]; var g = max(L[h + 2u], 1e-3);
  for (var i = 0u; i < k; i++) { let o = h + LCH + ((c0 + i) & 2047u) * 4u; if (((c0 + i) << 9u) == ((W.start + W.count) & ~511u)) { L[h] = ph; L[h + 1u] = fr; L[h + 2u] = g; }
    let z = vec2f(L[o], L[o + 1u]); let e = wrapa(atan2(z.y, z.x) - ph); fr = clamp(fr + 0.02 * e, -0.6, 0.6); ph = wrapa(ph + fr + 0.3 * e);
    g = clamp(g * (1.0 + P.agc * clamp(1.0 - g * L[o + 2u], -0.9, 0.9)), 0.3, 1200.0);
    L[o + 2u] = ph; L[o + 3u] = g; }
}
@compute @workgroup_size(256) fn detect(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let h = (3u + W.a) * LS + LCH; let m = n - 256u; let c = m >> 9u; let f = f32(m & 511u) / 512.0; let p = h + (c & 2047u) * 4u; let q = h + ((c + 1u) & 2047u) * 4u;
  let ph = L[p + 2u] + wrapa(L[q + 2u] - L[p + 2u]) * f; let g = mix(L[p + 3u], L[q + 3u], f); let z = vec2f(rd(64u + 2u * W.a, n), rd(65u + 2u * W.a, n)) * g;
  let e = select(cmul(z, cis(-ph)).x, length(z), P.det == 1u); wr(RF + 5u * W.a + 4u, n, (0.75 - min(e, 1.4)) / 0.625 * 0.714);
}
@compute @workgroup_size(256) fn tuned(@builtin(global_invocation_id) id: vec3u) { if (id.x >= W.count) { return; } let n = W.start + id.x; wr(W.a, n, rd(W.b, n)); wr(W.a + 1u, n, 0.0); }

// ---------- Sync. a = slot (0 deck playing, 1 TV, 2 deck recording), b = its video ----------
@compute @workgroup_size(16) fn chunks(@builtin(global_invocation_id) id: vec3u) { // the lowest 16-sample mean in each 512
  let c = (W.start >> 9u) + id.x; if (id.x > (W.count >> 9u) + 1u) { return; } var lo = 9.0; var hi = -9.0; for (var i = 0u; i < 32u; i++) { var s = 0.0; for (var j = 0u; j < 16u; j++) { s += rd(W.b, (c << 9u) + i * 16u + j); } s /= 16.0; lo = min(lo, s); hi = max(hi, s); }
  L[W.a * LS + LCH + (c & 2047u) * 4u] = lo; L[W.a * LS + LCH + (c & 2047u) * 4u + 1u] = hi;
}
@compute @workgroup_size(1) fn tips() { // the separator's capacitor: quick to charge on the tips, slow to leak
  let h = W.a * LS; let c0 = W.start >> 9u; let k = (W.count >> 9u) + 2u; var tip = L[h + 8u]; let amp = select(0.2857, L[h + 9u], L[h + 9u] > 0.02);
  for (var i = 0u; i < k; i++) { let o = h + LCH + ((c0 + i) & 2047u) * 4u; if (((c0 + i) << 9u) == ((W.start + W.count) & ~511u)) { L[h + 8u] = tip; } let lo = L[o]; tip += (lo - tip) * select(0.012, 0.5, lo < tip); L[o + 3u] = tip + amp * P.slice; }
}
@compute @workgroup_size(16) fn slicer(@builtin(global_invocation_id) id: vec3u) {
  let c = (W.start >> 9u) + id.x; if (id.x > (W.count >> 9u) + 1u) { return; } let o = W.a * LS + LCH + (c & 2047u) * 4u; let sl = L[o + 3u]; var s = 0.0; var m = 0.0; let n0 = c << 9u;
  for (var j = 0u; j < 7u; j++) { m += rd(W.b, n0 + j - 4u); }
  for (var i = 0u; i < 512u; i++) { let n = n0 + i; m += rd(W.b, n + 3u); wr(SP + W.a, n, s); s += clamp((sl - m * 0.125) / 0.04 + 0.5, 0.0, 1.0); m -= rd(W.b, n - 4u); }
  L[o + 2u] = s;
}
fn mean(c: u32, a: u32, k: u32) -> f32 { var s = 0.0; for (var i = 0u; i < k; i++) { s += rd(c, a + i); } return s / f32(k); }
// The horizontal and vertical oscillators, line by line.
@compute @workgroup_size(1) fn sweep() {
  let h = W.a * LS; let end = W.start + W.count; var at = bitcast<u32>(L[h]); var fr = L[h + 1u]; var per = L[h + 2u]; var vp = L[h + 3u]; var vi = L[h + 4u]; var ln = bitcast<u32>(L[h + 5u]); var blk = L[h + 6u]; var amp = L[h + 9u];
  let nom = P.h_free; let tv = W.a == 1u; if (per < 100.0 || bitcast<i32>(end - at) > 900000 || bitcast<i32>(end - at) < -4000) { per = nom; at = W.start; fr = 0.0; amp = 0.2857; blk = 0.0; vp = 0.0; }
  if (P.block < 2u) { amp = 0.2857; }
  let w = us(4.7); let iw = u32(w); let kp = select(0.35, P.afc_p, tv); let ki = select(0.03, P.afc_i, tv); let first = ln; var g = 0u; var cu = L[h + 17u];
  while (bitcast<i32>(end - at) > i32(2u * P.line_n) && g < 420u) {
    g++; let z = at; let lft = min(sums(W.a, z - 300u, z), w); let raw = sums(W.a, z + iw, z + iw + 290u); let e = select(min(raw, w) - lft, 0.0, raw > 120.0);
    let seen = sums(W.a, z, z + iw) > 0.7 * w;
    // A pulse is one only if it is as short as they are. With its level set too high the slicer takes all of the blanking for sync, and on a white picture it would never let go.
    let up = sums(W.a, z - 150u, z + iw + 150u) < 1.5 * w; if (!(seen && up)) { amp += 0.004 * (0.2857 - amp); }
    if (seen) { let b = mean(W.b, z + u32(us(8.0)), 14u); let t = mean(W.b, z + u32(us(1.2)), 32u); blk += 0.12 * (b - blk); if (up) { amp += 0.02 * (clamp(b - t, 0.03, 1.2) - amp); } }
    else { blk += 0.01 * (mean(W.b, z + u32(us(8.0)), 14u) - blk); }
    let d1 = sums(W.a, z + us4(5.6), z + us4(5.6) + 300u) / 300.0; let d2 = sums(W.a, z + P.line_n / 2u + us4(5.6), z + P.line_n / 2u + us4(5.6) + 300u) / 300.0;
    let o = h + LH + (ln & 1023u) * 16u; L[o] = bitcast<f32>(at); L[o + 1u] = fr; L[o + 3u] = vp; L[o + 5u] = blk; L[o + 6u] = 0.2857 / max(amp, 0.03); L[o + 4u] = 9.0;
    vi = vi * 0.45 + d1; if ((vi > 0.95 && vp > 0.7 * P.v_free) || vp >= P.v_free) { L[o + 4u] = 0.0; vp = 0.0; vi = 0.0; } vp += 0.5;
    vi = vi * 0.45 + d2; if ((vi > 0.95 && vp > 0.7 * P.v_free) || vp >= P.v_free) { L[o + 4u] = 0.5; vp = 0.0; vi = 0.0; } vp += 0.5;
    // Pulled to the set's own rate where there is nothing to follow.
    per = clamp(per + ki * e + (nom - per) * 0.002, nom * 0.94, nom * 1.06); let nx = fr + per + kp * e; L[o + 2u] = nx - fr; let ip = floor(nx); 
    if (!tv) { // The deck brings color back up by the lines it reads, 40 turns of the carrier to each: so off speed the hue holds
      let df = P.fu * (f32(P.line_n) / per - 1.0); L[o + 13u] = cu; L[o + 14u] = df; cu = fract(cu + df * nx); }
    at += u32(ip); fr = nx - ip; ln++;
  }
  L[h] = bitcast<f32>(at); L[h + 1u] = fr; L[h + 2u] = per; L[h + 3u] = vp; L[h + 4u] = vi; L[h + 5u] = bitcast<f32>(ln); L[h + 6u] = blk; L[h + 9u] = amp; L[h + 10u] = bitcast<f32>(first); L[h + 11u] = bitcast<f32>(ln - first); L[h + 17u] = cu;
}
/// Color off the tape at n, on line o, with the tape's own speed taken out.
fn steady(o: u32, n: u32) -> vec2f { return cmul(vec2f(rd(CI, n), rd(CQ, n)), cis(-TAU * fract(L[o + 13u] + L[o + 14u] * f32(bitcast<i32>(n - bitcast<u32>(L[o])))))); }
fn us4(x: f32) -> u32 { return u32(us(x)); }
@compute @workgroup_size(4) fn linemap(@builtin(global_invocation_id) id: vec3u) {
  let h = W.a * LS; if (id.x >= bitcast<u32>(L[h + 11u])) { return; } let ln = bitcast<u32>(L[h + 10u]) + id.x; let o = h + LH + (ln & 1023u) * 16u; let a = bitcast<u32>(L[o]); let k = u32(L[o + 1u] + L[o + 2u]);
  for (var i = 0u; i < k; i++) { wr(LN + W.a, a + i, bitcast<f32>(ln)); }
}
// The burst of each line, against the crystal. c = 1: it is at baseband already, in CI and CQ.
/// A playing deck steps its quarter turns by the sync it reads off the tape, so they fall where the recording's did, however late that comes.
fn step_of(line: u32) -> f32 {
  let r = bitcast<i32>(line * 2u - P.n80); let ln = u32(r + i32(P.line_n) + i32(P.frame_at) * 2 + i32(P.frame_n) * 2) / (P.line_n * 2u); let hd = (under(line * 2u + P.line_n).scan & 1u) ^ select(0u, 1u, other(line * 2u + P.line_n));
  return f32((select(select(3u, 1u, hd == 0u), select(3u, 0u, hd == 0u), P.pal == 1u) * ln) & 3u) * 1.5707963;
}
@compute @workgroup_size(8) fn burst(@builtin(global_invocation_id) id: vec3u) {
  let h = W.a * LS; if (id.x >= bitcast<u32>(L[h + 11u])) { return; } let ln = bitcast<u32>(L[h + 10u]) + id.x; let o = h + LH + (ln & 1023u) * 16u; let a = bitcast<u32>(L[o]) + us4(5.45); var z = vec2f(0); let k = 32u;
  for (var i = 0u; i < k; i++) { let n = a + i; if (W.c == 1u) { z += steady(o, n); } else { z += rd(W.b, n) * cis(-scph(n)) * 2.0; } }
  if (W.c == 1u) { let q = step_of(bitcast<u32>(L[o])); L[o + 7u] = q; z = cmul(z, cis(-q)); }
  L[o + 8u] = z.x / f32(k); L[o + 9u] = z.y / f32(k);
}
@compute @workgroup_size(1) fn apc() {
  let h = W.a * LS; let first = bitcast<u32>(L[h + 10u]); let k = min(bitcast<u32>(L[h + 11u]), 420u); var ph = L[h + 12u]; var fr = L[h + 13u]; var am = L[h + 14u]; let deck = W.a == 0u;
  for (var i = 0u; i < k; i++) { let o = h + LH + ((first + i) & 1023u) * 16u; let z = vec2f(L[o + 8u], L[o + 9u]); let m = length(z); var e = 0.0; if (m > 0.004) { e = wrapa(atan2(z.y, z.x) - ph); }
    let vb = L[o + 3u] > 9.0 || L[o + 4u] > 1.0; // no burst in the vertical interval
    var sw = 1.0; if (P.pal == 1u && m > 0.004) { // The burst swings 45 degrees either way from line to line. Two together point the true way; which side this one is on tells the switch.
      let q = h + LH + ((first + i + 1023u) & 1023u) * 16u; let c = z + vec2f(L[q + 8u], L[q + 9u]); if (length(c) > 0.004) { let mid = atan2(c.y, c.x); sw = select(1.0, -1.0, wrapa(atan2(z.y, z.x) - mid) > 0.0); e = wrapa(mid - ph); } }
    if (vb) { if (deck) { ph = wrapa(ph + P.vcr_apc * e); } else { fr = clamp(fr + P.apc_i * e, -0.5, 0.5); ph = wrapa(ph + fr + P.apc_p * e); } am += 0.08 * (m * cos(e) - am); }
    L[o + 10u] = ph; L[o + 11u] = max(am, 0.0); L[o + 12u] = sw; }
  L[h + 12u] = ph; L[h + 13u] = fr; L[h + 14u] = am;
}

// ---------- The deck, recording ----------
@compute @workgroup_size(256) fn recsplit(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let o = 2u * LS; let blk = L[o + 6u]; let g = 0.2857 / max(L[o + 9u], 0.03); let iy = W.a; let ic = W.a + 1u; wr(YS, n, (fir(iy, 36u, n) - blk) * g);
  var z = vec2f(0); for (var k = 0u; k < 64u; k++) { let m = n + 32u - k; z += T[4u * FIR + k] * (rd(iy, m) + rd(ic, m)) * cis(-scph(m)); } z *= 2.0 * g; wr(RI, n, z.x); wr(RQ, n, z.y);
}
@compute @workgroup_size(256) fn recfm(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let v = clamp(firl(YS, 3u, n), -0.2857 - P.dclip, -0.2857 + P.wclip); wr(FI, n, (P.fm0 + (v + 0.2857) * P.fmk) / P.fs);
}
// The oscillator's phase is the running sum of its frequency: within chunks at once, then across them.
@compute @workgroup_size(16) fn fmsum(@builtin(global_invocation_id) id: vec3u) { let c = (W.start >> 9u) + id.x; if (id.x > (W.count >> 9u) + 1u) { return; } var s = 0.0; for (var i = 0u; i < 512u; i++) { let n = (c << 9u) + i; wr(FP, n, s); s = fract(s + rd(FI, n)); } L[5u * LS + LCH + (c & 2047u) * 4u] = s; }
@compute @workgroup_size(1) fn fmcarry() { let h = 5u * LS; let c0 = W.start >> 9u; let k = (W.count >> 9u) + 2u; var s = L[h]; for (var i = 0u; i < k; i++) { let o = h + LCH + ((c0 + i) & 2047u) * 4u; if (((c0 + i) << 9u) == ((W.start + W.count) & ~511u)) { L[h] = s; } L[o + 1u] = s; s = fract(s + L[o]); } }
/// Which head and which of the block's scans a sample is under, and how far into it (8fsc).
struct At { q: i32, scan: u32 }
fn under(n8: u32) -> At { let q = bitcast<i32>(n8 - P.n80) + i32(P.sw * 2.0); if (q < 0) { return At(q + i32(P.n8), P.scan - 1u); } if (q >= i32(P.n8)) { return At(q - i32(P.n8), P.scan + 1u); } return At(q, P.scan); }
/// The color-under carrier: its quarter turn a line goes one way for one head and the other for the other.
fn uph(n8: u32) -> f32 {
  let a = under(n8); let r = bitcast<i32>(n8 - P.n80); let ln = u32(r + 20 + i32(P.frame_at) * 2 + i32(P.frame_n) * 2) / (P.line_n * 2u); let hd = a.scan & 1u;
  let turn = select(select(3u, 1u, hd == 0u), select(3u, 0u, hd == 0u), P.pal == 1u) * ln; return TAU * fract(P.fu0 + f32(r) * 0.5 * P.fu + f32(turn & 3u) * 0.25);
}
@compute @workgroup_size(256) fn current(@builtin(global_invocation_id) id: vec3u) { // the field in the head's gap, Oe
  if (id.x >= W.count) { return; } let m = W.start + id.x; let n = m >> 1u; let hf = f32(m & 1u) * 0.5; let c = n >> 9u; let ph = L[5u * LS + LCH + (c & 2047u) * 4u + 1u] + rd(FP, n) + rd(FI, n) * hf;
  let z = mix(vec2f(rd(RI, n), rd(RQ, n)), vec2f(rd(RI, n + 1u), rd(RQ, n + 1u)), hf); let u = uph(m); wr8(REC8, m, P.rec_y * cos(TAU * ph) + P.rec_c * 2.5 * (z.x * cos(u) - z.y * sin(u)));
}
fn cur(t: f32, m: u32) -> f32 { let i = floor(t); let f = t - i; let k = m + u32(i32(i)); let a = rd8(REC8, k - 1u); let b = rd8(REC8, k); let c = rd8(REC8, k + 1u); let d = rd8(REC8, k + 2u); return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a))); }
@compute @workgroup_size(256) fn magnetize(@builtin(global_invocation_id) id: vec3u) {
  // Each speck of tape rides through the gap's field (Karlqvist), and 16 kinds of particle in each of 4 depths flip as it passes their two
  // thresholds: a Preisach model. What they are as they leave is what is recorded.
  // Done twice a sample, or the fifth harmonic of the carrier would fold back into it.
  if (id.x >= W.count) { return; } let m = W.start + id.x; for (var ha = 0u; ha < 2u; ha++) { let g = P.rec_gap * 0.5; let depth = vec4f(0.06, 0.235, 0.575, 1.4) + 0.03 + hand(m, 1u); /* a camera that is knocked throws the tape off its drum, and the field does not reach it */
  let sc = P.hc * (1.0 - P.sq) * 1.3; let su = P.hc * (1.0 - P.sq) * 0.9; let zc = vec4f(-1.15, -0.32, 0.32, 1.15); let hc = P.hc + sc * zc;
  var s0 = mat4x4f(1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, -1, -1, 1, -1, 1); var s1 = s0; var s2 = s0; var s3 = s0;
  for (var i = 0u; i < 28u; i++) {
    let x = (f32(i) - 13.5) * 0.1; let h0 = cur(x / P.dxu + 0.5 * f32(ha), m); let k = (atan((g + x) / depth) + atan((g - x) / depth)) * (h0 / 3.14159265);
    for (var j = 0u; j < 4u; j++) { let up = hc + su * zc[j]; let dn = -hc + su * zc[j];
      s0[j] = select(select(s0[j], vec4f(-1), vec4f(k.x) < dn), vec4f(1), vec4f(k.x) > up); s1[j] = select(select(s1[j], vec4f(-1), vec4f(k.y) < dn), vec4f(1), vec4f(k.y) > up);
      s2[j] = select(select(s2[j], vec4f(-1), vec4f(k.z) < dn), vec4f(1), vec4f(k.z) > up); s3[j] = select(select(s3[j], vec4f(-1), vec4f(k.w) < dn), vec4f(1), vec4f(k.w) > up); }
  }
  let o = vec4f(1); let b = MAG8 + 8u * ha; wr8(b, m, dot(s0 * o, o) / 16.0 * P.sq); wr8(b + 2u, m, dot(s1 * o, o) / 16.0 * P.sq); wr8(b + 4u, m, dot(s2 * o, o) / 16.0 * P.sq); wr8(b + 6u, m, dot(s3 * o, o) / 16.0 * P.sq); }
}
const SLOT = 177344u;
/// What a camcorder's drum and tape did under the hand, at m: 0 how late the drum is, us; 1 how far the tape stands off, um. Nothing in a deck on a shelf.
const HN = 10528u;
fn hand(n8: u32, k: u32) -> f32 { if (T[HN + 2048u] < 0.5) { return 0.0; } let t = f32(bitcast<i32>(n8 - P.n80)) / f32(P.n8) * 256.0; let i = i32(floor(t)); let b = i32(P.scan % 4u) * 256; return mix(T[HN + u32((b + i) & 1023) * 2u + k], T[HN + u32(min(b + i + 1, b + 255) & 1023) * 2u + k], t - f32(i)); }
/// The same in samples. The servo has lost it past 150 us: it slips on to the next pulse.
fn late8(m: u32) -> f32 { let l = hand(m, 0u); return (l - 300.0 * floor(l / 300.0 + 0.5)) * P.fs * 2.0; }
fn info() -> u32 { return (P.tracks + 63u) & ~63u; }
@compute @workgroup_size(128) fn lay(@builtin(global_invocation_id) id: vec3u) { // onto the tape. a = 1: the end of the track before
  let q0 = bitcast<i32>(W.start - P.n80) + i32(P.sw * 2.0) + i32(W.a * P.n8); let w0 = max(q0, 0) / 4; let w1 = min(q0 + i32(W.count), i32(P.n8)) / 4; let w = w0 + i32(id.x); if (w > w1 || w1 <= 0) { return; }
  let tr = P.rec_track - W.a; if (tr >= P.tracks) { return; } var out = vec4f(0);
  for (var j = 0; j < 4; j++) { let m0 = u32(w * 4 + j - i32(W.a * P.n8) - i32(P.sw * 2.0)) + P.n80; let d = late8(m0) * 2.0; /* a late head meets this place on the tape later: in half samples */ let fr = d - floor(d); var s = 0.0; for (var e = 0; e < select(1, 2, fr > 0.001); e++) { let di = i32(floor(d)) + e; let m = m0 + u32(di >> 1u); let h = u32(di & 1); let g = select(1.0 - fr, fr, e == 1); for (var l = 0u; l < 4u; l++) { for (var k = 0u; k < 48u; k++) { let q = m + 24u - k; s += g * (T[(16u + l) * FIR + 2u * k] * rd8(MAG8 + 2u * l + 8u * h, q) + T[(16u + l) * FIR + 2u * k + 1u] * rd8(MAG8 + 8u - 8u * h + 2u * l, q - 1u + h)); } } } out[j] = s; }
  tape[info() + tr * SLOT + u32(w)] = pack4x8snorm(out * 0.8);
  if (id.x == 0u) { tape[tr] = W.b; }
}

// ---------- The deck, playing ----------
fn knot(n8: u32, k: u32) -> f32 { let g = f32(P.n8) / 256.0; let t = f32(bitcast<i32>(n8 - P.n80)) / g; let i = i32(floor(t)); let f = t - f32(i); let b = i32(P.scan % 4u) * 256; let v = vec4f(T[KN + u32((b + i - 1) & 1023) * 4u + k], T[KN + u32((b + i) & 1023) * 4u + k], T[KN + u32(min(b + i + 1, b + 255) & 1023) * 4u + k], T[KN + u32(min(b + i + 2, b + 255) & 1023) * 4u + k]);
  return v.y + 0.5 * f * (v.z - v.x + f * (2.0 * v.x - 5.0 * v.y + 4.0 * v.z - v.w + f * (3.0 * (v.y - v.z) + v.w - v.x))); }
fn flux(tr: i32, i: i32) -> f32 { // one sample of a track; past its end the next one carries on, for both heads wrote there
  var t = tr; var q = i; let n8 = i32(P.n8); if (q < 0) { q += n8; t -= 1; } if (q >= n8) { q -= n8; t += 1; } if (t < 0 || t >= i32(P.tracks) || q < 0 || q >= n8) { return 0.0; }
  if (tape[t] == 0u) { return 0.0; } let w = tape[info() + u32(t) * SLOT + (u32(q) >> 2u)]; return unpack4x8snorm(w)[u32(q) & 3u];
}
/// Debris, mold and creases lift the tape off the head: um at a place on the tape (along the track, um; across the tape, um).
fn bumps(al: f32, ac: f32) -> f32 {
  var d = 0.0; let cell = vec2f(900.0, 220.0); let g = vec2f(al, ac) / cell; let g0 = floor(g); let p = P.debris * cell.x * cell.y * 1e-8;
  for (var y = -1; y <= 1; y++) { for (var x = -1; x <= 1; x++) { let c = g0 + vec2f(f32(x), f32(y)); let h = pcg((u32(i32(c.x)) * 92821u) ^ pcg(u32(i32(c.y)) + 17u)); if (u01(h) < p) { let h2 = pcg(h); let at = (c + vec2f(u01(h2), u01(pcg(h2)))) * cell; let r = 40.0 + 260.0 * pow(u01(pcg(h2 ^ 5u)), 3.0); let q = (vec2f(al, ac) - at) / vec2f(r * 2.5, r); d = max(d, P.debris_h * exp(-dot(q, q))); } } }
  if (P.mold > 0.0) { let q = vec2f(al, ac) / vec2f(9000.0, 5000.0); d += P.mold * smoothstep(0.55, 0.85, vnoise(q)) * (0.6 + 0.4 * vnoise(q * 9.0)); }
  return d;
}
fn vnoise(p: vec2f) -> f32 { let i = floor(p); let f = fract(p); let u = f * f * (3.0 - 2.0 * f); let h = vec4f(u01(vh(i)), u01(vh(i + vec2f(1, 0))), u01(vh(i + vec2f(0, 1))), u01(vh(i + vec2f(1, 1)))); return mix(mix(h.x, h.y, u.x), mix(h.z, h.w, u.x), u.y); }
fn vh(i: vec2f) -> u32 { return pcg((u32(i32(i.x)) * 7919u) ^ pcg(u32(i32(i.y)) + 3u)); }
/// What a head gives at m. two: the other one on the same side of the drum, of the other azimuth.
fn gapout(m: u32, two: bool) -> f32 {
  // The gap is a line across the tape, set at its azimuth. 32 pieces of it each pick up what is under them.
  let a = under(m); let sc = SN + (a.scan % 8u) * 8u; let s = f32(a.q) / f32(P.n8); let hb = ((a.scan & 1u) == 1u) != two; let pit = max(T[sc + 7u], 5.0);
  let wd = select(select(P.wa, P.wb, hb), P.w2, two); let tn = select(P.az_a, P.az_b, hb); let across = T[sc + 1u] + T[sc + 2u] * s + knot(m, 0u); let k0 = i32(T[sc]);
  /* neighboring tracks start one and a half lines apart in SP and half a line in EP, which with the half line between fields is whole: their lines fall in step. In LP a quarter is over, and a delay takes it up */ let late = knot(m, 1u) + T[sc + 4u] * s + T[sc + 5u] - select(0.0, fract(T[sc + 3u] / f32(P.line_n * 2u) + 0.5) * f32(P.line_n * 2u), two); let uc = across / pit; var v = 0.0; let step = wd / 32.0;
  for (var j = 0u; j < 32u; j++) {
    let w = across + (f32(j) - 15.5) * step; let kk = floor(w / pit + 0.5); let rem = w - kk * pit; let k = k0 + i32(kk); let ta = select(P.az_t, -P.az_t, ((k & 1) == 1));
    let x = late + (uc - kk) * T[sc + 3u] + ((w - across) * tn - rem * ta) / P.dxu; let i = floor(x); let f = x - i; let q = a.q + i32(i);
    let y0 = flux(k, q - 1); let y1 = flux(k, q); let y2 = flux(k, q + 1); let y3 = flux(k, q + 2); v += y1 + 0.5 * f * (y2 - y0 + f * (2.0 * y0 - 5.0 * y1 + 4.0 * y2 - y3 + f * (3.0 * (y1 - y2) + y3 - y0)));
  }
  // The particles are where they are: the same place on the tape hisses the same each time.
  let spot = pcg((u32(k0 + i32(floor(uc + 0.5))) * 65537u) ^ pcg(u32(a.q + i32(late)))); let ns = gauss(spot).x * P.tnoise * sqrt(wd / 58.0) * 1.8;
  return (v / 32.0 * P.heat + ns) * wd / 58.0;
}
@compute @workgroup_size(256) fn pickup(@builtin(global_invocation_id) id: vec3u) { if (id.x >= W.count) { return; } let m = W.start + id.x; wr8(PK8, m, gapout(m, false)); if (P.trick == 1u) { wr8(PQ8, m, gapout(m, true)); } }
@compute @workgroup_size(16) fn headenv(@builtin(global_invocation_id) id: vec3u) { // how loud each head of the pair is, by the 1024 samples
  let c = (W.start >> 10u) - 1u + id.x; if (c >= ((W.start + W.count) >> 10u)) { return; } var a = 0.0; var b = 0.0; for (var i = 0u; i < 1024u; i += 5u) { let x = rd8(PK8, (c << 10u) + i); let y = rd8(PQ8, (c << 10u) + i); a += x * x; b += y * y; } let o = 6u * LS + LCH + (c & 2047u) * 4u; L[o] = a; L[o + 1u] = b;
}
@compute @workgroup_size(1) fn headpick() { // and which it takes: the one it has, until the other is clearly louder or the drum has turned to the next pair
  let h = 6u * LS; var now = L[h + 16u] > 0.5; for (var c = (W.start >> 10u) - 1u; c < ((W.start + W.count) >> 10u); c++) { let o = h + LCH + (c & 2047u) * 4u; let a = L[o]; let b = L[o + 1u]; if (under(c << 10u).scan != under((c - 1u) << 10u).scan) { now = b > a; } else if (now) { now = b * 1.5 > a; } else { now = b > a * 1.5; } L[o + 2u] = select(0.0, 1.0, now); } L[h + 16u] = select(0.0, 1.0, now);
}
@compute @workgroup_size(256) fn headout(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let m = W.start + id.x; let a = under(m); let sc = SN + (a.scan % 8u) * 8u; let hb = (a.scan & 1u) == 1u; let s = f32(a.q) / f32(P.n8);
  let ac = (T[sc] + 0.0) * T[sc + 7u] + T[sc + 1u] + T[sc + 2u] * s; var d = P.wear + select(P.clog_a, P.clog_b, hb) + max(knot(m, 2u), 0.0) + bumps(f32(a.q) * P.dxu, ac) + 0.02;
  if (P.crease > 0.0) { let z = (s - P.crease_pos) * 60.0; d += P.crease * exp(-z * z) * (0.7 + 0.3 * vnoise(vec2f(ac * 0.002, 3.0))); }
  let t = clamp(sqrt(d / 0.01), 0.0, 14.999); let i = u32(t); let f = t - f32(i); let ch = select(PK8, PQ8, other(m)); let o = (20u + i) * FIR; var v = 0.0; let far = select(1.0, exp(-(d - 2.25) * 3.0), d > 2.25);
  for (var k = 0u; k < 64u; k++) { v += mix(T[o + k], T[o + FIR + k], f) * rd8(ch, m + 32u - k); }
  wr8(PB8, m, v * far * 2.2 * P.laced + P.pnoise * gauss(pcg(m) ^ P.rnd).x + stray(3u, m >> 1u).x);
}
fn ana(m: u32) -> vec2f { var z = vec2f(0); for (var k = 0u; k < 64u; k++) { z += vec2f(T[5u * FIR + 2u * k], T[5u * FIR + 2u * k + 1u]) * rd8(PB8, m + 32u - k); } return z; }
@compute @workgroup_size(256) fn demod(@builtin(global_invocation_id) id: vec3u) { // limiter and discriminator: only the turning of the phase counts
  if (id.x >= W.count) { return; } let n = W.start + id.x; let a = ana(2u * n - 1u); let b = ana(2u * n); let c = ana(2u * n + 1u); let x = cmul(b, vec2f(a.x, -a.y)); let y = cmul(c, vec2f(b.x, -b.y));
  let f = (atan2(x.y, x.x) + atan2(y.y, y.x)) / TAU * P.fs; wr(DF, n, (f - P.fm0) / P.fmk - 0.2857); wr(EN, n, 2.0 * length(b));
}
@compute @workgroup_size(1) fn envref() { let h = 6u * LS; var s = 0.0; for (var i = 0u; i < 256u; i++) { s += rd(EN, W.start + i * (W.count / 256u)); } s /= 256.0; L[h] = mix(L[h], s, select(0.05, 0.5, s > L[h])); }
@compute @workgroup_size(256) fn dropout(@builtin(global_invocation_id) id: vec3u) { // a lost line is filled from the last good one above
  if (id.x >= W.count) { return; } var n = W.start + id.x; let o = n; let th = P.doc * L[6u * LS]; for (var i = 0u; i < 24u; i++) { if (min(rd(EN, n), min(rd(EN, n - 8u), rd(EN, n + 8u))) >= th) { break; } n -= P.line_n; } wr(YD, o, clamp(rd(DF, n), -2.0, 4.0));
}
@compute @workgroup_size(256) fn lumaout(@builtin(global_invocation_id) id: vec3u) { if (id.x >= W.count) { return; } let n = W.start + id.x; wr(YV, n, clamp(firl(YD, 6u, n), -0.6, 1.4)); }
@compute @workgroup_size(256) fn under2base(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; var z = vec2f(0); let c = 2u * n; for (var k = 0u; k < 128u; k++) { let m = c + 64u - k; z += T[7u * FIR + k] * rd8(PB8, m) * cis(-TAU * fract(P.fu0 + f32(bitcast<i32>(m - P.n80)) * 0.5 * P.fu)); } wr(CI, n, 2.0 * z.x); wr(CQ, n, 2.0 * z.y);
}
@compute @workgroup_size(256) fn deckout(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let o = lineat(0u, n); let am = L[o + 11u]; var z = cmul(steady(o, n), cis(1.5708 - L[o + 10u] - L[o + 7u]));
  if (P.comb > 0.5) { let m = n - P.line_n * select(1u, 2u, P.pal == 1u); let p = lineat(0u, m); z = 0.5 * (z + cmul(steady(p, m), cis(1.5708 - L[p + 10u] - L[p + 7u]))); }
  let g = select(0.0, min(0.1429 / max(am, 1e-4), 12.0), am > 0.003); let w = cmul(z * g, cis(scph(n))); wr(OY, n, rd(YV, n)); wr(OC, n, clamp(w.x, -0.6, 0.6));
}

// ---------- The TV ----------
@compute @workgroup_size(256) fn split(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; if (W.a == 1u) { wr(YY, n, rd(TY, n)); wr(CC, n, rd(TC, n)); return; } var c = 0.0; let d = P.comb_d;
  for (var k = 0u; k < 64u; k++) { let m = n + 32u - k; var x = rd(TY, m); if (P.tv_comb == 1u) { x = 0.5 * (x - rd(TY, m - d)); } else if (P.tv_comb == 2u) { x = 0.5 * x - 0.25 * (rd(TY, m - d) + rd(TY, m + d)); } c += T[15u * FIR + k] * x; }
  wr(CC, n, c); wr(YY, n, rd(TY, n) - c);
}
@compute @workgroup_size(256) fn matrix(@builtin(global_invocation_id) id: vec3u) {
  if (id.x >= W.count) { return; } let n = W.start + id.x; let o = lineat(1u, n); let lv = select(0.714, 0.7, P.pal == 1u); let su = select(0.075, 0.0, P.pal == 1u); var y = 0.0; var z = vec2f(0); var zd = vec2f(0);
  for (var k = 0u; k < 64u; k++) { let m = n + 32u - k; y += T[13u * FIR + k] * rd(YY, m); let e = cis(-scph(m)); z += T[14u * FIR + k] * rd(CC, m) * e; if (P.pal == 1u) { let q = m - P.line_n; zd += T[14u * FIR + k] * rd(CC, q) * cis(-scph(q)); } }
  y = ((y - L[o + 5u]) / lv - su) / (1.0 - su); let am = L[o + 11u]; let on = am > P.killer * 0.1429; let t = cis(1.5708 - L[o + 10u] + P.tint);
  z = cmul(z, t); var u = -z.y; var v = z.x; // V - jU
  if (P.pal == 1u) { let sw = L[o + 12u]; zd = cmul(zd, t); u = 0.5 * (u - zd.y); v = 0.5 * sw * (v - zd.x); }
  let g = select(0.0, P.color * min(0.1429 / max(am, 0.004), 6.0) / (lv * (1.0 - su)), on); u *= g; v *= g; if (P.mask == 3u) { u = 0.0; v = 0.0; }
  wr(BR, n, y + v / 0.877); wr(BB, n, y + u / 0.492); wr(BG, n, y - 0.3946 * u - 0.5806 * v);
}
/// The picture amplifier needs a line whole, colors and all, and those run up to three lines behind the sync: so do the cathodes.
const BACK = 3u;
@compute @workgroup_size(8) fn cathode(@builtin(global_invocation_id) id: vec3u) {
  // Each gun's cathode follows its amplifier, no faster than that can slew; the current is a triode's, up to what the cathode can give.
  let h = LS; if (id.x >= bitcast<u32>(L[h + 11u])) { return; } let ln = bitcast<u32>(L[h + 10u]) + id.x - BACK; let o = h + LH + (ln & 1023u) * 16u; let a = bitcast<u32>(L[o]); let k = u32(L[o + 1u] + L[o + 2u]); let abl = select(1.0, L[h + 20u], L[h + 20u] > 0.0);
  var v = vec3f(0); var sum = 0.0; let per = L[o + 2u]; let vp = L[o + 3u]; let vr = L[o + 4u]; let mx = max(vec3f(P.mr, P.mg, P.mb), vec3f(1e-6)); let kk = vec3f(P.kr, P.kg, P.kb); let lim = P.slew / P.vamp;
  for (var i = 0u; i < k; i++) {
    let n = a + i; let ph = (f32(i) - L[o + 1u]) / per; var w = vec3f(rd(BR, n), rd(BG, n), rd(BB, n)) * P.contrast * abl + P.bright * 0.5; let vv = select(vp + ph, ph - vr, ph >= vr);
    let blank = P.power > 0.5 && (ph < 0.135 || ph > 0.985 || vv < 13.0); if (blank) { w = vec3f(-1.0); } /* a phone beside the set gets into this amplifier, behind the black level clamp */ if (P.phone > 0.0 && !blank && sending(n)) { w += vec3f(P.phone * 2.5); } if (P.power < 0.5) { w = vec3f(0.0); }
    v += clamp(w - v, vec3f(-lim), vec3f(lim)); let dr = max(v + P.cut / P.vamp, vec3f(0)); var c = kk * pow(dr, vec3f(2.4)); c = c / pow(1.0 + pow(c / mx, vec3f(3.0)), vec3f(0.3333)); if (P.gas > 0.0) { c *= 1.0 - P.gas * 0.8 * u01(pcg(n >> 4u)); }
    if (P.mask == 3u) { c = vec3f(0.0, c.g, 0.0); } wr(IR, n, c.r); wr(IG, n, c.g); wr(IB, n, c.b); sum += c.r + c.g + c.b;
  }
  L[o + 13u] = sum / f32(max(k, 1u));
}
@compute @workgroup_size(1) fn supply() { // the anode's charge, line by line, and the slow hand of the beam limiter
  let h = LS; let first = bitcast<u32>(L[h + 10u]) - BACK; let k = min(bitcast<u32>(L[h + 11u]), 420u); var kv = L[h + 21u]; if (P.block < 2u) { kv = P.hv_nom; } var av = L[h + 22u]; var ab = L[h + 20u]; if (ab <= 0.0) { ab = 1.0; } let dt = f32(P.line_n) / P.fs * 1e-3;
  for (var i = 0u; i < k; i++) { let o = h + LH + ((first + i) & 1023u) * 16u; let ma = L[o + 13u]; let rip = 1.0 - P.ripple * (0.5 + 0.5 * sin(TAU * fract(f32(first + i) * 120.0 * dt * 1e-3))); let inn = max(P.hv_set * rip - kv, 0.0) / max(P.hv_r, 0.02);
    kv = max(kv + (inn - ma - kv / 500.0) * dt / P.hv_c, 0.0); av += (ma - av) * 0.004; let want = select(1.0, P.abl / max(av, 1e-3), av > P.abl); ab += clamp(want * ab - ab, -0.2, 0.2) * 0.004 + (1.0 - ab) * 0.0004; ab = clamp(ab, 0.15, 1.0); L[o + 14u] = kv; L[o + 15u] = rip; }
  L[h + 20u] = ab; L[h + 21u] = kv; L[h + 22u] = av;
}
