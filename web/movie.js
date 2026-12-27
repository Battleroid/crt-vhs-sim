// Writes an MP4: the browser's own encoders squeeze picture and sound, and this puts what they give into a file.
const u8 = (...a) => Uint8Array.from(a), be = (n, v) => { const o = new Uint8Array(n); for (let i = n - 1; i >= 0; i--) { o[i] = v % 256; v = Math.floor(v / 256); } return o; }, w = (v) => be(4, v), h = (v) => be(2, v), txt = (s) => new TextEncoder().encode(s), z = (n) => new Uint8Array(n);
const cat = (a) => { const o = new Uint8Array(a.reduce((s, x) => s + x.length, 0)); let at = 0; for (const x of a) { o.set(x, at); at += x.length; } return o; }, box = (t, ...a) => { const d = cat(a); return cat([w(d.length + 8), txt(t), d]); }, full = (t, v, f, ...a) => box(t, u8(v), be(3, f), ...a), list = (a, n = 4) => { const o = new Uint8Array(a.length * n), d = new DataView(o.buffer); a.forEach((v, i) => (n === 8 ? d.setBigUint64(i * 8, BigInt(v)) : d.setUint32(i * 4, v))); return o; };
const ONE = [w(65536), z(12), w(65536), z(12), w(0x40000000)], KIND = { bt709: 1, smpte170m: 6, bt470bg: 5, 'iec61966-2-1': 13, rgb: 0 };
const VIDEO = ['avc1.64002a', 'avc1.4d402a', 'avc1.42e02a', 'vp09.00.42.08'], SOUND = ['mp4a.40.2', 'opus'];

export class Movie {
  /** `rate`: pictures a second, as two numbers, the first over the second. */
  static async open(width, height, rate) {
    if (!globalThis.VideoEncoder || !globalThis.AudioEncoder) throw new Error('This browser cannot make video files. A current Chrome or Edge can.');
    const m = new Movie(), fps = rate[0] / rate[1]; let v = null, a = null; for (const hardwareAcceleration of ['no-preference', 'prefer-software']) for (const codec of VIDEO) { const c = { codec, width, height, framerate: fps, bitrate: 20e6, hardwareAcceleration, ...(codec.startsWith('avc') ? { avc: { format: 'avc' } } : {}) }; if (!v && (await VideoEncoder.isConfigSupported(c).catch(() => null))?.supported) v = c; }
    for (const codec of SOUND) { const c = { codec, sampleRate: 48000, numberOfChannels: 2, bitrate: 192000 }; if (!a && (await AudioEncoder.isConfigSupported(c).catch(() => null))?.supported) a = c; } if (!v || !a) throw new Error('This browser has no encoder for video files. A current Chrome or Edge has.');
    Object.assign(m, { width, height, rate, v: { c: v, sizes: [], at: [], keys: [] }, a: { c: a, sizes: [], at: [], step: a.codec === 'opus' ? 960 : 1024 }, parts: [], blobs: [], loose: 0, size: 0, n: 0, heard: 0 });
    const take = (t) => (chunk, meta) => { if (meta?.decoderConfig) t.d = meta.decoderConfig; const b = new Uint8Array(chunk.byteLength); chunk.copyTo(b); if (t.keys && chunk.type === 'key') t.keys.push(t.sizes.length + 1); t.at.push(m.size); t.sizes.push(b.length); m.size += b.length; m.loose += b.length; m.parts.push(b); if (m.loose > 3e7) { m.blobs.push(new Blob(m.parts)); m.parts = []; m.loose = 0; } }, error = (e) => { m.failed ??= e; };
    m.ve = new VideoEncoder({ output: take(m.v), error }); m.ve.configure(v); m.ae = new AudioEncoder({ output: take(m.a), error }); m.ae.configure(a); return m;
  }
  /** One more picture, and room for the next. */
  async picture(canvas) {
    if (this.failed) throw this.failed; const t = (n) => Math.round(n * 1e6 * this.rate[1] / this.rate[0]), f = new VideoFrame(canvas, { timestamp: t(this.n), duration: t(this.n + 1) - t(this.n), alpha: 'discard' }); this.ve.encode(f, { keyFrame: this.n % 120 === 0 }); f.close(); this.n++;
    while (this.ve.encodeQueueSize > 6 && !this.failed) await new Promise((ok) => { const k = setTimeout(ok, 50); this.ve.addEventListener('dequeue', () => { clearTimeout(k); ok(); }, { once: true }); });
  }
  /** How many moments of sound go with the pictures so far, past what is in. */
  get owed() { return Math.floor(this.n * 48000 * this.rate[1] / this.rate[0]) - this.heard; }
  sound(s) { const n = s.length / 2, d = new AudioData({ format: 'f32', sampleRate: 48000, numberOfFrames: n, numberOfChannels: 2, timestamp: Math.round(this.heard / .048), data: s }); this.ae.encode(d); d.close(); this.heard += n; }
  close() { for (const e of [this.ve, this.ae]) if (e.state !== 'closed') e.close(); }
  async finish() {
    await Promise.all([this.ve.flush(), this.ae.flush()]); this.close(); if (this.failed) throw this.failed; const { v, a, width: W, height: H } = this, [ts, step] = this.rate, long = Math.round(this.n * step / ts * 1000);
    const head = box('ftyp', txt('isom'), w(512), txt('isomiso2mp41')), start = head.length + 16, data = (x) => new Uint8Array(x.d.description?.slice?.(0) ?? x.d.description?.buffer ?? 0);
    const table = (t, entry, delta) => box('stbl', full('stsd', 0, 0, w(1), entry), full('stts', 0, 0, w(1), w(t.sizes.length), w(delta)), ...(t.keys ? [full('stss', 0, 0, w(t.keys.length), list(t.keys))] : []), full('stsc', 0, 0, w(1), w(1), w(1), w(1)), full('stsz', 0, 0, w(0), w(t.sizes.length), list(t.sizes)), full('co64', 0, 0, w(t.at.length), list(t.at.map((x) => x + start), 8)));
    const s = v.d.colorSpace ?? {}, colr = box('colr', txt('nclx'), h(KIND[s.primaries] ?? 1), h(KIND[s.transfer] ?? 1), h(KIND[s.matrix] ?? 1), u8(s.fullRange ? 128 : 0)), avc = v.c.codec.startsWith('avc');
    const look = box(avc ? 'avc1' : 'vp09', z(6), h(1), z(16), h(W), h(H), w(0x480000), w(0x480000), z(4), h(1), z(32), h(24), h(65535), avc ? box('avcC', data(v)) : full('vpcC', 1, 0, u8(0, 42, 0x82 | (s.fullRange ? 1 : 0), KIND[s.primaries] ?? 1, KIND[s.transfer] ?? 1, KIND[s.matrix] ?? 1), h(0)), colr, box('pasp', w(1), w(1)));
    const tag = (t, ...d) => { const b = cat(d); return cat([u8(t, 128, 128, 128, b.length), b]); }, opus = a.c.codec === 'opus'; const hear = box(opus ? 'Opus' : 'mp4a', z(6), h(1), z(8), h(2), h(16), z(4), w(48000 * 65536), opus ? box('dOps', u8(0, 2), h(312), w(48000), h(0), u8(0)) : full('esds', 0, 0, tag(3, h(1), u8(0), tag(4, u8(64, 21), be(3, 6144), w(256000), w(192000), tag(5, data(a))), tag(6, u8(2)))));
    const trak = (id, t, kind, name, scale, n, delta, media, entry, size, skip) => box('trak', full('tkhd', 0, 3, z(8), w(id), z(4), w(long), z(8), h(0), h(0), h(kind === 'soun' ? 256 : 0), h(0), ...ONE, w(size[0] * 65536), w(size[1] * 65536)), box('edts', full('elst', 0, 0, w(1), w(long), w(skip), h(1), h(0))), box('mdia', full('mdhd', 0, 0, z(8), w(scale), w(n * delta), h(0x55c4), h(0)), full('hdlr', 0, 0, z(4), txt(kind), z(12), txt(name), u8(0)), box('minf', media, box('dinf', full('dref', 0, 0, w(1), full('url ', 0, 1))), table(t, entry, delta))));
    const moov = box('moov', full('mvhd', 0, 0, z(8), w(1000), w(long), w(65536), h(256), z(10), ...ONE, z(24), w(3)), trak(1, v, 'vide', 'Picture', ts, v.sizes.length, step, full('vmhd', 0, 1, z(8)), look, [W, H], 0), trak(2, a, 'soun', 'Sound', 48000, a.sizes.length, a.step, full('smhd', 0, 0, z(4)), hear, [0, 0], opus ? 312 : Movie.PRIME));
    return new Blob([head, w(1), txt('mdat'), be(8, this.size + 16), ...this.blobs, ...this.parts, moov], { type: 'video/mp4' });
  }
  /** What AAC puts ahead of the sound, which a player leaves out. */
  static PRIME = 0;
}
