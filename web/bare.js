// The place itself, with no camera in between: what the camcorder is pointed at, straight from the light there. The shaders are at "No camera" in wgsl/mall.wgsl.
const DRAW = `@group(0) @binding(0) var pic: texture_2d<f32>; @group(0) @binding(1) var smp: sampler; @group(0) @binding(2) var<storage, read> aux: array<f32>;
struct V { @builtin(position) p: vec4f, @location(0) uv: vec2f } @vertex fn vs(@builtin(vertex_index) i: u32) -> V { let q = vec2f(f32((i << 1u) & 2u), f32(i & 2u)); return V(vec4f(q * 2.0 - 1.0, 0.0, 1.0), vec2f(q.x, 1.0 - q.y)); }
@fragment fn fs(v: V) -> @location(0) vec4f { let c = textureSampleLevel(pic, smp, v.uv, 0.0).rgb * aux[9201]; let q = select(c, 1.0 - 0.3 * exp((0.7 - c) / 0.3), c > vec3f(0.7)); return vec4f(select(1.055 * pow(max(q, vec3f(1e-6)), vec3f(1.0 / 2.4)) - 0.055, q * 12.92, q < vec3f(0.0031308)), 1.0); }`;
export class Bare {
  constructor(mall) { Object.assign(this, { m: mall, d: mall.g.device, n: 0, last: null, pose: null }); }
  async open() {
    const { m, d } = this, module = d.createShaderModule({ label: 'bare', code: DRAW }), layout = this.layout = d.createBindGroupLayout({ entries: [{ texture: {} }, { sampler: {} }, { buffer: { type: 'read-only-storage' } }].map((e, binding) => ({ binding, visibility: 2, ...e })) });
    try { [this.pipes, this.face] = await Promise.all([m.make(['sight', 'adapt', 'settle']), d.createRenderPipelineAsync({ layout: d.createPipelineLayout({ bindGroupLayouts: [layout] }), vertex: { module, entryPoint: 'vs' }, fragment: { module, entryPoint: 'fs', targets: [{ format: m.g.format }] } })]); } catch (e) { this.wrong = e; }
  }
  /** `w`: dots across, 4:3. */
  shape(w) {
    if (this.w === w) return; const { m, d } = this, h = w * 3 / 4; this.film?.destroy(); for (const t of this.tex ?? []) t.destroy(); Object.assign(this, { w, h, n: 0 }); this.film = d.createBuffer({ size: w * h * 16, usage: 0x80 }); this.tex = [0, 1].map(() => d.createTexture({ size: [w, h], format: 'rgba16float', usage: 0x1c }));
    this.groups = [0, 1].map((i) => m.bind(this.film, this.tex[1 - i], this.tex[i])); this.faces = this.tex.map((t) => d.createBindGroup({ layout: this.layout, entries: [t.createView(), m.g.linear, { buffer: m.b.aux }].map((resource, binding) => ({ binding, resource })) }));
  }
  /** Draws it. Rays are sent once for each field, however often this is called. Gives false while the shaders are being built. */
  draw(view, w = 1440) {
    if (this.wrong) throw this.wrong; this.building ??= this.open(); if (!this.face) return false; this.shape(w); const { m, d, pipes, h } = this, u = m.u, c = d.createCommandEncoder();
    if (this.last !== u[5] || !this.n) {
      const now = [0, 1, 2, 3].map((r) => [0, 1, 2].map((k) => (u[(36 + r) * 4 + k] + u[(40 + r) * 4 + k]) / 2)), wide = u[6] / u[224], was = this.pose; if (!was || Math.hypot(...now[0].map((v, k) => v - was.now[0][k])) > 1) this.n = 0; const { now: p, wide: z } = was ?? { now, wide }; this.n++; this.last = u[5]; this.pose = { now, wide };
      d.queue.writeBuffer(m.b.u, 960, Float32Array.of(...p[0], z, ...p[1], w, ...p[2], h, ...p[3], Math.max(1 / this.n, .06))); const q = c.beginComputePass(); q.setBindGroup(0, this.groups[this.n & 1], [0]); for (const [e, ...n] of [['sight', w / 8, Math.ceil(h / 8)], ['adapt', 1], ['settle', w / 8, Math.ceil(h / 8)]]) { q.setPipeline(pipes[e]); q.dispatchWorkgroups(...n); } q.end();
    }
    const r = c.beginRenderPass({ colorAttachments: [{ view, loadOp: 'clear', storeOp: 'store' }] }); r.setPipeline(this.face); r.setBindGroup(0, this.faces[this.n & 1]); r.draw(3); r.end(); d.queue.submit([c.finish()]); return true;
  }
}
