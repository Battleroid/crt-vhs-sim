// An exported look for a WebGPU game. Copy this file and the export's folder into your own.
//   const look = await Look.load(device, 'looks/rental-tape/', canvasFormat);
//   look.draw(encoder, gameTextureView, canvasView, width, height, seconds);
const picture = async (d, url) => { const r = await fetch(url); if (!r.ok) throw new Error(`${url}: ${r.status}`); const b = await createImageBitmap(await r.blob(), { colorSpaceConversion: 'none', premultiplyAlpha: 'none' }), t = d.createTexture({ size: [b.width, b.height], format: 'rgba8unorm', usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.COPY_DST | GPUTextureUsage.RENDER_ATTACHMENT }); d.queue.copyExternalImageToTexture({ source: b }, { texture: t }, [b.width, b.height]); return t.createView(); };
export class Look {
  static async load(d, dir, format) {
    const l = new Look(), get = async (f) => { const r = await fetch(dir + f); if (!r.ok) throw new Error(`${dir}${f}: ${r.status}`); return r; }; l.d = d; l.numbers = await (await get('look.json')).json(); const module = d.createShaderModule({ code: await (await get('crt.wgsl')).text() });
    l.data = await Promise.all(['noise', 'lines', 'warp', 'tint'].map((n) => picture(d, `${dir}${n}.png`)));
    l.layout = d.createBindGroupLayout({ entries: [{ binding: 0, visibility: GPUShaderStage.FRAGMENT, buffer: {} }, { binding: 1, visibility: GPUShaderStage.FRAGMENT, sampler: {} }, ...[2, 3, 4, 5, 6].map((binding) => ({ binding, visibility: GPUShaderStage.FRAGMENT, texture: {} }))] }); const layout = d.createPipelineLayout({ bindGroupLayouts: [l.layout] });
    const pipe = (entryPoint, f) => d.createRenderPipeline({ layout, vertex: { module }, fragment: { module, entryPoint, targets: [{ format: f }] } }); l.tape = pipe('fs_tape', 'rgba8unorm'); l.tube = pipe('fs_tube', format);
    l.sampler = d.createSampler({ magFilter: 'linear', minFilter: 'linear' }); l.uniforms = d.createBuffer({ size: 16, usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST }); l.between = d.createTexture({ size: [768, l.numbers.rows], format: 'rgba8unorm', usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.RENDER_ATTACHMENT }).createView(); l.second = l.bind(l.between); return l;
  }
  bind(view) { return this.d.createBindGroup({ layout: this.layout, entries: [{ binding: 0, resource: { buffer: this.uniforms } }, { binding: 1, resource: this.sampler }, ...[view, ...this.data].map((resource, i) => ({ binding: i + 2, resource }))] }); }
  draw(encoder, game, screen, width, height, seconds, mask = .5) {
    if (this.from !== game) { this.from = game; this.first = this.bind(game); } this.d.queue.writeBuffer(this.uniforms, 0, new Float32Array([width, height, Math.floor(seconds * this.numbers.field_rate), mask]));
    for (const [view, pipe, group] of [[this.between, this.tape, this.first], [screen, this.tube, this.second]]) { const p = encoder.beginRenderPass({ colorAttachments: [{ view, loadOp: 'clear', storeOp: 'store' }] }); p.setPipeline(pipe); p.setBindGroup(0, group); p.draw(3); p.end(); }
  }
}
