// The glowing powder of the deck's display: each dot of its glass, by the segment it belongs to. Alpha: how much powder there is, lit or not.
@group(0) @binding(0) var pic: texture_2d<f32>;
@group(0) @binding(1) var<storage, read> lum: array<f32>;
@vertex fn vs(@builtin(vertex_index) i: u32) -> @builtin(position) vec4f { return vec4f(f32((i << 1u) & 2u) * 2.0 - 1.0, f32(i & 2u) * 2.0 - 1.0, 0.0, 1.0); }
// Zinc oxide shines broadly about 505 nm: a green on the blue side, a little outside what a screen can show. The red powder gives a third as much.
@fragment fn light(@builtin(position) at: vec4f) -> @location(0) vec4f { let t = textureLoad(pic, vec2i(at.xy), 0); let l = lum[u32(t.g * 255.0 + 0.5) + 256u * u32(t.a * 255.0 + 0.5)] * t.r; return vec4f(select(vec3f(0.0, 1.32, 0.76), vec3f(1.15, 0.08, 0.0), t.b > 0.5) * l, t.r); }
@fragment fn halve(@builtin(position) at: vec4f) -> @location(0) vec4f { let q = vec2i(at.xy) * 2; let m = vec2i(textureDimensions(pic)) - 1; return 0.25 * (textureLoad(pic, min(q, m), 0) + textureLoad(pic, min(q + vec2i(1, 0), m), 0) + textureLoad(pic, min(q + vec2i(0, 1), m), 0) + textureLoad(pic, min(q + 1, m), 0)); }
