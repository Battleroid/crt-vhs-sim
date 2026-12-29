// The host: makes the buffers and pipelines, runs the passes Blood's numbers ask for, and nothing else.
const M = 1 << 20, CH = 86, TLEN = 10528, LLEN = 8 * 32768, SLOT = 177344, SCR = [3840, 2880];
/** How finely the screen is drawn: dots across. Everything else is worked out in full whatever this is. */
export function detail(w) { SCR[0] = w; SCR[1] = w * 3 / 4; }
const enc = new TextEncoder(), dec = new TextDecoder();
export async function text(u) { const r = await fetch(u, { cache: 'no-cache' }); if (!r.ok) throw new Error(`${u}: ${r.status}`); return r.text(); }

export async function openSim(url = 'sim.wasm') {
  const { instance } = await WebAssembly.instantiate(await (await fetch(url, { cache: 'no-cache' })).arrayBuffer(), {}); const x = instance.exports; x.__wasm_call_ctors?.();
  const alloc = (n) => x.blood_alloc(n, 16) >>> 0; const params = JSON.parse(await text('params.json')), at = Object.fromEntries(params.map((p, i) => [p.key, i]));
  const wp = alloc(16384), wn = x.cv_wgsl(wp, 16384), wgsl = dec.decode(new Uint8Array(x.memory.buffer, wp, wn).slice()); const words = (wgsl.match(/:\s*(f32|u32)/g) ?? []).length;
  return { x, alloc, params, at, wgsl, words, v: params.map((p) => p.def), sp: alloc(4096), tp: alloc(TLEN * 4), op: alloc(8 * 256) };
}

export async function openGpu(sim, { seconds = 60 } = {}) {
  const ad = await navigator.gpu?.requestAdapter({ powerPreference: 'high-performance' }); if (!ad) throw new Error('This page needs WebGPU, which this browser does not offer. Open it in a recent Chrome or Edge on a computer with a graphics card.');
  const li = ad.limits, big = Math.min(li.maxStorageBufferBindingSize, li.maxBufferSize); const tracks = Math.max(300, Math.min(Math.floor((big - 1e6) / (SLOT * 4)), Math.round(seconds * 59.94)));
  const feats = ['timestamp-query', 'float32-filterable'].filter((f) => ad.features.has(f)); const bigNeed = Math.max(CH * M * 4, tracks * SLOT * 4 + 65536);
  if (big < CH * M * 4) throw new Error(`This graphics card gives a page ${big >> 20} MB at once and the signals need ${(CH * M * 4) >> 20}.`);
  const device = await ad.requestDevice({ requiredFeatures: feats, requiredLimits: { maxStorageBufferBindingSize: bigNeed, maxBufferSize: bigNeed, maxStorageBuffersPerShaderStage: Math.min(10, li.maxStorageBuffersPerShaderStage), maxColorAttachmentBytesPerSample: Math.min(64, li.maxColorAttachmentBytesPerSample) } });
  // The tape is the big thing. If the card has no room for all of it, a shorter one goes in.
  let n = tracks; for (; n > 300; n = Math.max(300, n >> 1)) { device.pushErrorScope('out-of-memory'); const b = device.createBuffer({ size: n * SLOT * 4 + 65536, usage: 128 }), e = await device.popErrorScope(); b.destroy(); if (!e) break; }
  const g = new Gpu(sim, device, n); await g.make(); return g;
}

class Gpu {
  constructor(sim, device, tracks) {
    Object.assign(this, { sim, device, tracks, faults: [], tape: 0, pos: 0, ready: 0, run: 0, n0: 0, n: 0, lag: {}, ms: {}, deckMode: 0 }); const U = GPUBufferUsage;
    device.addEventListener('uncapturederror', (e) => { if (this.faults.length < 6 && !this.faults.includes(e.error.message)) this.faults.push(e.error.message); console.error(e.error.message); }); device.lost.then((i) => { if (i.reason !== 'destroyed') this.faults.push(`device lost: ${i.message}`); });
    const buf = (size, usage) => device.createBuffer({ size, usage: usage | U.COPY_DST }); this.bufs = { P: buf(1024, U.STORAGE), R: buf(CH * M * 4, U.STORAGE | U.COPY_SRC), T: buf((TLEN + 2064) * 4, U.STORAGE), L: buf(LLEN * 4, U.STORAGE | U.COPY_SRC), tape: buf(((tracks + 63) & ~63) * 4 + tracks * SLOT * 4, U.STORAGE | U.COPY_SRC), W: buf(256 * 128, U.UNIFORM), G: buf(178800 * 4, U.STORAGE | U.COPY_SRC) };
    this.h = sim.x.cv_open(tracks); this.linear = device.createSampler({ magFilter: 'linear', minFilter: 'linear', mipmapFilter: 'linear', maxAnisotropy: 4 }); this.pic = device.createTexture({ size: [960, 540], format: 'rgba8unorm', usage: 0x1f & ~8 });
  }
  async make() {
    const d = this.device, S = GPUShaderStage, ab = this.sim.wgsl; const [common, signal, tube, beam, glass] = await Promise.all(['common', 'signal', 'tube', 'beam', 'glass'].map((n) => text(`wgsl/${n}.wgsl`)));
    const mod = async (label, code) => { const m = d.createShaderModule({ label, code }); const e = (await m.getCompilationInfo()).messages.filter((x) => x.type === 'error'); if (e.length) throw new Error(e.slice(0, 6).map((x) => `${label}:${x.lineNum}:${x.linePos} ${x.message}\n   ${code.split('\n')[x.lineNum - 1].slice(Math.max(0, x.linePos - 70), x.linePos + 60)}`).join('\n')); return m; };
    const ro = { buffer: { type: 'read-only-storage' } }, rw = { buffer: { type: 'storage' } }, C = S.COMPUTE, VF = S.VERTEX | S.FRAGMENT, Fr = S.FRAGMENT, tx = { texture: {} }; const lay = (v, ...e) => d.createBindGroupLayout({ entries: e.map((x, binding) => ({ binding, visibility: v, ...x })) }); const pl = (l) => d.createPipelineLayout({ bindGroupLayouts: [l] });
    this.sigL = lay(C, ro, rw, ro, rw, rw, { buffer: { type: 'uniform', hasDynamicOffset: true } }, tx, { sampler: {} }); const sig = await mod('signal', ab + common + signal); this.pipes = {};
    const entries = [...signal.matchAll(/@compute @workgroup_size\((\d+)\) fn (\w+)/g)]; this.wg = Object.fromEntries(entries.map((m) => [m[2], +m[1]]));
    await Promise.all(entries.map(async ([, , e]) => { this.pipes[e] = await d.createComputePipelineAsync({ label: e, layout: pl(this.sigL), compute: { module: sig, entryPoint: e } }); }));
    this.tubL = lay(C, ro, rw, ro, tx, rw); const tm = await mod('tube', ab + tube); for (const e of ['trace', 'expose', 'mask']) this.pipes[e] = await d.createComputePipelineAsync({ layout: pl(this.tubL), compute: { module: tm, entryPoint: e } });
    const H = 'rgba16float', add = { color: { srcFactor: 'one', dstFactor: 'one' }, alpha: { srcFactor: 'one', dstFactor: 'one' } }; this.beaL = lay(VF, ro, ro, ro, ro, ro); const bm = await mod('beam', ab + beam);
    this.pipes.beam = await d.createRenderPipelineAsync({ layout: pl(this.beaL), vertex: { module: bm, entryPoint: 'vs' }, fragment: { module: bm, entryPoint: 'fs', targets: [0, 0, 0].map(() => ({ format: H, blend: add })) } });
    const gm = await mod('glass', ab + glass); this.glaL = lay(Fr, ro, tx, tx, { sampler: {} }, tx); const full = (e, ...f) => d.createRenderPipelineAsync({ label: e, layout: pl(this.glaL), vertex: { module: gm, entryPoint: 'vs' }, fragment: { module: gm, entryPoint: e, targets: f.map((format) => ({ format })) } });
    this.format = navigator.gpu.getPreferredCanvasFormat(); [this.pipes.age, this.pipes.half, this.pipes.halo, this.pipes.wear, this.pipes.flat, this.pipes.flat8] = await Promise.all([full('age', H, H, H), full('halve', H), full('halo', H), full('wear', 'rgba32float'), full('flat_view', this.format), full('flat_view', 'rgba8unorm')]); const mixA = { srcFactor: 'src-alpha', dstFactor: 'one-minus-src-alpha' }; this.pipes.gather = await d.createRenderPipelineAsync({ layout: pl(this.glaL), vertex: { module: gm, entryPoint: 'vs' }, fragment: { module: gm, entryPoint: 'gather', targets: [{ format: H, blend: { color: mixA, alpha: mixA } }] } }); const names = [...ab.matchAll(/(\w+)\s*:\s*(?:f32|u32)/g)].map((m) => m[1]); this.iSee = names.indexOf('see'); this.iGain = names.indexOf('gain'); this.iRes = names.indexOf('res_w'); this.iTrick = names.indexOf('trick');
    const t = (w, h, format = H, mipLevelCount = 1) => d.createTexture({ size: [w, h], format, mipLevelCount, usage: 0x17 }); this.now = t(...SCR, H, 10); this.lit = t(...SCR); this.A = [t(...SCR), t(...SCR)]; this.B = [t(...SCR), t(...SCR)]; this.haloT = t(240, 180); this.burn = [t(960, 720, 'rgba32float'), t(960, 720, 'rgba32float')]; this.flip = 0; this.nowV = this.now.createView(); this.mips = Array.from({ length: 10 }, (_, i) => this.now.createView({ baseMipLevel: i, mipLevelCount: 1 }));
    const B = (b) => ({ buffer: this.bufs[b] }); const bg = (layout, ...r) => d.createBindGroup({ layout, entries: r.map((resource, binding) => ({ binding, resource })) }); this.bg = bg; this.B_ = B;
    this.setPic(this.pic); this.gTube = bg(this.tubL, B('P'), B('G'), B('T'), this.mips[6], B('L')); this.gBeam = bg(this.beaL, B('P'), B('R'), B('L'), B('G'), B('T'));
    this.gGather = null; const gl = (a, b, c = this.pic.createView()) => bg(this.glaL, B('P'), a, b, this.linear, c); this.gl = gl; this.gGather = gl(this.lit.createView(), this.mips[4]); this.gAge = [0, 1].map((i) => gl(this.A[i].createView(), this.B[i].createView())); this.gMip = this.mips.slice(0, 9).map((m) => gl(m, m)); this.gHalo = gl(this.now.createView({ baseMipLevel: 4 }), this.mips[4]); this.gWear = [0, 1].map((i) => gl(this.burn[i].createView(), this.mips[2])); this.gFlat = [0, 1].map((i) => gl(this.nowV, this.haloT.createView(), this.burn[i].createView()));
    if (d.features.has('timestamp-query')) { this.qs = d.createQuerySet({ type: 'timestamp', count: 8 }); this.qb = d.createBuffer({ size: 64, usage: 0x204 }); this.qr = d.createBuffer({ size: 64, usage: 9 }); }
  }
  setPic(tex) { this.pic = tex; const B = this.B_; this.gSig = this.bg(this.sigL, B('P'), B('R'), B('T'), B('L'), B('tape'), { buffer: this.bufs.W, size: 32 }, tex.createView(), this.linear); }
  set(k, v) { const { x, at } = this.sim; this.sim.v[at[k]] = v; if (k === 'tube') { x.cv_tube(this.h, v, this.sim.op, this.sim.params.length); const o = new Float64Array(x.memory.buffer, this.sim.op, this.sim.params.length); this.sim.v = [...o]; } else x.cv_set(this.h, at[k], v); }
  get(k) { return this.sim.v[this.sim.at[k]]; }
  deck(m) { this.deckMode = m; this.sim.x.cv_deck(this.h, m); }
  look() { const { x, op } = this.sim; x.cv_look(this.h, op, 11); return [...new Float64Array(x.memory.buffer, op, 11)]; }
  up() { const { x, sp, tp, words } = this.sim, m = x.memory.buffer; this.device.queue.writeBuffer(this.bufs.P, 0, m, sp, words * 4); this.device.queue.writeBuffer(this.bufs.T, 0, m, tp, TLEN * 4); this.S = new Uint32Array(m.slice(sp, sp + words * 4)); this.F = new Float32Array(this.S.buffer); }

  /** The passes of one field, in order. A pass is late by what it looks ahead, on top of its inputs' own lateness. */
  plan() {
    const S = this.S, Ln = S[7], list = [], lag = {}, n0 = S[0], n = S[1]; const from = (...c) => Math.max(0, ...c.map((k) => lag[k] ?? 0));
    const put = (e, ins, look, outs, a = {}, eight = false) => { const l = from(...ins) + look; for (const o of outs) lag[o] = l; const start = eight ? S[5] - 2 * l : n0 - l; list.push({ e, start: start >>> 0, count: eight ? S[6] : n, a: a.a ?? 0, b: a.b ?? 0, c: a.c ?? 0, d: a.d ?? 0, f: a.e ?? 0 }); return l; };
    const sync = (s, inp, chn) => { const l0 = put('chunks', [inp], 1100, [`k${s}`], { a: s, b: chn }); const q = { a: s, b: chn }; list.push({ ...list.at(-1), e: 'tips' }, { ...list.at(-1), e: 'slicer' }, { ...list.at(-1), e: 'sweep' }, { ...list.at(-1), e: 'linemap', lines: true }); lag[`ln${s}`] = l0 + 3 * Ln; return l0; };
    const color = (s, src, base) => { const p = list.findLast((x) => x.e === 'linemap' && x.a === s); list.push({ ...p, e: 'burst', b: src, c: base }, { ...p, e: 'apc', lines: false }); };
    const radio = (a, inp, chn) => { put('tx', [inp], 0, [`t${a}`], { a, b: chn }); put('air', [`t${a}`], 34, [`r${a}`], { a }); put('ifstrip', [`r${a}`], 34, [`f${a}`], { a }); put('carrier', [`f${a}`], 1100, [`c${a}`], { a }); list.push({ ...list.at(-1), e: 'agc' }); put('detect', [`c${a}`], 0, [`v${a}`], { a }); };
    const link = S[14], tvTuner = S[15] === 1, copy = S[12] === 5, cam = S[12] === 6, play = S[12] === 1 || S[12] === 3 || copy || cam, vt = S[13] === 1;
    put('picture', [], 0, ['p']); put('encode', ['p'], 34, ['s']); if (vt || link === 3) radio(0, 's', 3);
    if (vt) put('tuned', ['v0'], 0, ['i'], { a: 15, b: 9 }); else put('wire', ['s'], 34, ['i'], { a: 15, b: 3, c: 2, d: 0, e: 1 });
    const record = (inp, ch) => { sync(2, inp, ch); put('recsplit', [inp, 'k2'], 34, ['rs'], { a: ch }); put('recfm', ['rs'], 34, ['fi']); put('fmsum', ['fi'], 1100, ['fp'], {}); list.push({ ...list.at(-1), e: 'fmcarry' }); put('current', ['fp', 'rs'], 1, ['cu'], {}, true); put('magnetize', ['cu'], 9, ['mg'], {}, true); put('lay', ['mg'], this.shaken ? 2725 : 25, ['tp'], { a: 0, b: 1 + this.sim.v[this.sim.at.rec_speed] + (S[9] ? 4 : 0) }, true); list.push({ ...list.at(-1), a: 1 }); }; if (S[12] === 2 || cam) record('i', 15);
    if (play) { put('pickup', [], 0, ['pk'], {}, true); lag.pk = 0; if (S[this.iTrick]) list.push({ ...list.at(-1), e: 'headenv' }, { ...list.at(-1), e: 'headpick' }); put('headout', ['pk'], 17, ['pb'], {}, true); put('demod', ['pb'], 18, ['df']); put('envref', ['df'], 0, ['er']); put('dropout', ['df'], 9, ['yd']); put('lumaout', ['yd'], 34, ['yv']); put('under2base', ['pb'], 34, ['ci']); lag.yv = Math.max(lag.yv, lag.ci); sync(0, 'yv', 39); color(0, 40, 1); put('deckout', ['ln0', 'ci', 'yv'], 0, ['o']); if (copy) record('o', 42); }
    else put('copy2', ['i'], 0, ['o'], { a: 42, b: 15 });
    /* a stopped deck hands on the composite signal it is given, so there the color is still in with the brightness; a tube of one color has none to find */ const sv = link === 1 && !tvTuner && (play || this.mono); if (link === 2) radio(1, 'o', 42);
    if (tvTuner && link === 3) put('tuned', ['v0'], 0, ['t'], { a: 44, b: 9 }); else if (tvTuner && link === 2) put('tuned', ['v1'], 0, ['t'], { a: 44, b: 14 }); else put('wire', ['o'], 34, ['t'], { a: 44, b: 42, c: 8, d: 1, e: link === 1 ? 0 : 1 });
    sync(1, 't', 44); color(1, sv ? 45 : 44, 0); put('split', ['t'], 34 + (S[66] === 2 ? S[149] : 0), ['y'], { a: sv ? 1 : 0 }); put('matrix', ['y', 'ln1'], 34, ['rgb']);
    const lm = list.findLast((x) => x.e === 'linemap' && x.a === 1); lag.rgb = Math.max(lag.rgb, 0); list.push({ ...lm, e: 'cathode' }, { ...lm, e: 'supply', lines: false }); /* the cathodes: three lines behind the sync, on lines that may begin two before its end */ this.endLag = lag.ln1 + 34 + 3 * Ln; this.lags = lag; return list;
  }
  /** Tells the tape what the hand did to the drum in this field, when it is a camcorder's: 256 times how late, us, and how far off the tape stood, um. */
  shake() { const h = this.shaken; if (!h && !this.wasShaken) return; const a = this.hands ??= new Float32Array(2049); if (h) a.set(h, (this.S[53] % 4) * 512); else a.fill(0); a[2048] = h ? 1 : 0; this.wasShaken = !!h; this.device.queue.writeBuffer(this.bufs.T, TLEN * 4, a); }
  block() {
    this.before?.(); const { x, sp, tp } = this.sim, d = this.device; x.cv_block(this.h, sp, 1, tp, TLEN); this.up(); this.shake(); const S = this.S, list = this.plan(); const w = new Uint32Array(list.length * 64);
    list.forEach((p, i) => w.set([p.start, p.count, p.a, p.b, p.c, p.d, p.f, 0], i * 64)); d.queue.writeBuffer(this.bufs.W, 0, w); const c = d.createCommandEncoder(), q = c.beginComputePass(this.qs ? { timestampWrites: { querySet: this.qs, beginningOfPassWriteIndex: 0, endOfPassWriteIndex: 1 } } : {});
    list.forEach((p, i) => { q.setPipeline(this.pipes[p.e]); q.setBindGroup(0, this.gSig, [i * 256]); const g = this.wg[p.e]; const k = g === 1 ? 1 : p.lines ? Math.ceil(420 / g) : g === 16 ? 30 * (S[1] > 300000 ? 2 : 1) : p.e === 'lay' ? Math.ceil((p.count / 4 + 2) / g) : Math.ceil(p.count / g); q.dispatchWorkgroups(k); });
    q.end(); d.queue.submit([c.finish()]); this.ready = (S[0] + S[1] - this.endLag); this.run++;
  }
  /** Goes on by `dt` seconds and leaves the light of that time in `now`. */
  frame(dt, fields = 0) {
    if (!this.S) { this.block(); this.pos = this.ready - 64; } const fs = this.F[18] * 1e6, k = fields ? Math.round(this.S[1] * fields) : Math.round(dt * fs), n = Math.min(k, this.S[1] * 2) & ~1; if (fields) dt = n / fs;
    while (((this.ready - this.pos - n - 8) | 0) < 0) this.block();
    const { x, sp, tp } = this.sim, d = this.device; x.cv_frame(this.h, dt, this.pos >>> 0, n, sp, 1, tp, TLEN); const sh = this.get('shutter') / 1000, ex = this.expo ?? [sh > 0 ? 1 - Math.exp(-dt / sh) : 1, this.S[1] / fs / dt]; new Float32Array(x.memory.buffer, sp, 256).set([ex[0]], this.iSee); new Float32Array(x.memory.buffer, sp, 256).set([ex[1]], this.iGain); new Uint32Array(x.memory.buffer, sp, 256)[this.iRes] = SCR[0]; this.up(); this.pos += n; const c = d.createCommandEncoder();
    let q = c.beginComputePass(); q.setBindGroup(0, this.gTube); q.setPipeline(this.pipes.mask); q.dispatchWorkgroups(5, 7); q.setPipeline(this.pipes.trace); q.dispatchWorkgroups(9, 7, 6); q.setPipeline(this.pipes.expose); q.dispatchWorkgroups(9, 7, 3); q.end();
    const o = this.flip, p = 1 - o; this.flip = p; const at = (view, loadOp = 'clear') => ({ view, loadOp, storeOp: 'store', clearValue: [0, 0, 0, 1] }); const T = [this.lit.createView(), this.A[p].createView(), this.B[p].createView()];
    let r = c.beginRenderPass({ colorAttachments: T.map((v) => at(v)), ...(this.qs ? { timestampWrites: { querySet: this.qs, beginningOfPassWriteIndex: 2, endOfPassWriteIndex: 3 } } : {}) }); r.setPipeline(this.pipes.age); r.setBindGroup(0, this.gAge[o]); r.draw(3); r.setPipeline(this.pipes.beam); r.setBindGroup(0, this.gBeam); r.draw(6, (n >> 1) * (this.mono ? 1 : 3)); r.end();
    r = c.beginRenderPass({ colorAttachments: [at(this.mips[0], 'load')] }); r.setPipeline(this.pipes.gather); r.setBindGroup(0, this.gGather); r.draw(3); r.end();
    for (let i = 1; i < 10; i++) { r = c.beginRenderPass({ colorAttachments: [at(this.mips[i])] }); r.setPipeline(this.pipes.half); r.setBindGroup(0, this.gMip[i - 1]); r.draw(3); r.end(); }
    r = c.beginRenderPass({ colorAttachments: [at(this.haloT.createView())] }); r.setPipeline(this.pipes.halo); r.setBindGroup(0, this.gHalo); r.draw(3); r.end();
    r = c.beginRenderPass({ colorAttachments: [at(this.burn[p].createView())] }); r.setPipeline(this.pipes.wear); r.setBindGroup(0, this.gWear[o]); r.draw(3); r.end();
    if (this.qs && !this.asking) { c.resolveQuerySet(this.qs, 0, 4, this.qb, 0); c.copyBufferToBuffer(this.qb, 0, this.qr, 0, 32); } d.queue.submit([c.finish()]);
    if (this.qs && !this.asking) { this.asking = true; this.qr.mapAsync(1).then(() => { const t = new BigUint64Array(this.qr.getMappedRange()); this.ms = { signal: Number(t[1] - t[0]) / 1e6, beam: Number(t[3] - t[2]) / 1e6 }; this.qr.unmap(); this.asking = false; }).catch(() => {}); }
  }
  get mono() { return this.S && this.S[111] === 3; }
  flat(view, eight = false) { const c = this.device.createCommandEncoder(), r = c.beginRenderPass({ colorAttachments: [{ view, loadOp: 'clear', storeOp: 'store' }] }); r.setPipeline(eight ? this.pipes.flat8 : this.pipes.flat); r.setBindGroup(0, this.gFlat[this.flip]); r.draw(3); r.end(); this.device.queue.submit([c.finish()]); }
  async read(name, at, n, T = Float32Array) { const b = this.device.createBuffer({ size: n * 4, usage: 9 }), c = this.device.createCommandEncoder(); c.copyBufferToBuffer(this.bufs[name], at * 4, b, 0, n * 4); this.device.queue.submit([c.finish()]); await b.mapAsync(1); const o = new T(b.getMappedRange().slice(0)); b.destroy(); return o; }
  /** `n` samples of a channel from `from` samples before what is ready. */
  async chan(ch, back, n) { const s = ((this.ready - back) >>> 0) & (M - 1); if (s + n <= M) return this.read('R', ch * M + s, n); const a = await this.read('R', ch * M + s, M - s), b = await this.read('R', ch * M, n - (M - s)); const o = new Float32Array(n); o.set(a); o.set(b, a.length); return o; }
}
export { M, SLOT, SCR };
