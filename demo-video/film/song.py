# The film's song, written for it: 143 beats a minute, a bar for every 100.7 frames, so that the cuts fall on bars and half bars.
# Everything is made here from sines. Over it: the phone in the TV's speaker, the degauss coil, and the switch, as the simulator made them.
import json, subprocess, sys, wave, re
import numpy as np
V = 'A:/Projects/crt-video/'; SR = 48000; BAR = 100.7 / 60; BEAT = BAR / 4
film = json.load(open(V + 'build/starts.json')); at = film['start']; LEN = film['end'] * 800; rng = np.random.default_rng(5)
buses = {k: np.zeros((LEN + SR * 4, 2)) for k in ['drums', 'bass', 'pad', 'arp', 'lead', 'fx']}; cache = {}
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def put(bus, t, x, gain=1., pan=0.):
    i = int(round(t * SR)); b = buses[bus]
    if i >= len(b): return
    x = x[:len(b) - i]; g = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * 1.414 * gain
    b[i:i + len(x)] += x[:, None] * g if x.ndim == 1 else x * gain
def env(n, a, d, s, r, hold):
    t = np.arange(n) / SR; e = np.minimum(1, t / a) * (s + (1 - s) * np.exp(-np.maximum(0, t - a) / d)); return e * np.clip(1 - (t - hold) / r, 0, 1) ** 2
def tone(m, hold, kind, cut, close=.2, floor=300, a=.004, d=.2, s=.5, r=.1, det=0.):
    """A note whose overtones are shut off by a falling filter. kind: saw, square."""
    key = (m, round(hold, 4), kind, cut, close, floor, a, d, s, r, det)
    if key in cache: return cache[key]
    n = int((hold + r) * SR); t = np.arange(n) / SR; c = floor + (cut - floor) * np.exp(-t / close); out = np.zeros(n)
    for cents in ([0] if not det else [-det, 0, det]):
        f = hz(m + cents / 100); ph = 2 * np.pi * f * t + rng.uniform(0, 6.28) * bool(det)
        for k in range(1, int(min(11000, cut * 2.5) / f) + 1):
            if kind == 'square' and k % 2 == 0: continue
            out += np.sin(k * ph) / k / (1 + (k * f / c) ** 4) ** .5
    out *= env(n, a, d, s, r, hold) / (3 if det else 1); cache[key] = out; return out
# Drums
def kick():
    t = np.arange(int(.32 * SR)) / SR; return np.sin(2 * np.pi * (48 * t + 105 * .028 * (1 - np.exp(-t / .028)))) * np.exp(-t / .11) * np.minimum(1, t / .001)
def band(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X * np.exp(-(lo / np.maximum(f, 1)) ** 4) * np.exp(-(f / hi) ** 4), len(x))
def snare():
    n = int(.26 * SR); t = np.arange(n) / SR; return .55 * np.sin(2 * np.pi * (185 * t + 2 * (1 - np.exp(-t / .02)))) * np.exp(-t / .06) + 1.1 * band(rng.normal(size=n), 900, 7000) * np.exp(-t / .07)
def hat(d):
    n = int(d * 5 * SR); t = np.arange(n) / SR; return band(rng.normal(size=n), 6500, 12000) * np.exp(-t / d)
def tom(m):
    t = np.arange(int(.35 * SR)) / SR; f = hz(m); return np.sin(2 * np.pi * (f * t + f * .6 * .04 * (1 - np.exp(-t / .04)))) * np.exp(-t / .13)
K, S, H, O = kick(), snare(), hat(.018), hat(.07)
# Harmony: A minor, F, C, G, a bar each.
ROOT = [45, 41, 48, 43]; CH = [[57, 64, 67, 71, 72], [57, 60, 64, 65, 72], [55, 60, 64, 67, 71], [55, 59, 62, 67, 69]]
TUNE = {0: [(0, 1.5, 76), (1.5, .5, 74), (2, 1, 72), (3, 1, 76)], 1: [(0, 1.5, 81), (1.5, .5, 79), (2, 1.5, 76), (3.5, .5, 72)], 2: [(0, 1.5, 79), (1.5, .5, 76), (2, 1, 74), (3, 1, 76)], 3: [(0, 2, 74), (2.5, .5, 71), (3, .5, 72), (3.5, .5, 74)],
        4: [(0, 1.5, 76), (1.5, .5, 74), (2, 1, 72), (3, 1, 76)], 5: [(0, 1, 81), (1, 1, 84), (2, 1.5, 83), (3.5, .5, 81)], 6: [(0, 1.5, 79), (1.5, .5, 81), (2, 1, 79), (3, 1, 76)], 7: [(0, 1.5, 79), (1.5, .5, 78 - 2), (2, 2, 74)]}
OFF = at['off'] / 60 / BAR + 1  # the bar where the set is switched off
def on(b, *spans): return any(x <= b + 1e-6 < y for x, y in spans)
FULL = [(4, 11.5), (14, 25.5), (30, 34), (46, OFF)]; HALF = [(34, 41)]; CHIP = [(44, 46)]; LIGHT = [(11.5, 14)]; BUILD = [(28.5, 30)]
TUNES = [(8, 11.5), (14, 18), (19, 22), (30, 34), (48, OFF)]; SOFT = [(36, 41)]
for q in range(int(OFF * 16)):  # sixteenths
    b = q / 16; s = q % 16; t = b * BAR; sw = .006 * (q % 2)
    chord, root = CH[int(b) % 4], ROOT[int(b) % 4]
    busy = on(b, *FULL); half = on(b, *HALF); chip = on(b, *CHIP); light = on(b, *LIGHT); build = on(b, *BUILD)
    # drums
    if (busy or chip) and s % 4 == 0: put('drums', t, K, .95)
    if light and s in (0, 8): put('drums', t, K, .85)
    if half and s in (0, 10): put('drums', t, K, .85)
    if (busy or chip) and s in (4, 12): put('drums', t, S, .58)
    if half and s == 8: put('drums', t, S, .42)
    if build: put('drums', t, S, .1 + .3 * (b - 28.5) / 1.5) if (s % 2 == 0 or b > 29.5) else None
    if busy and s % 4 == 2: put('drums', t, O, .3, .25)
    if (busy or half or chip or light) and s % 2 == 0: put('drums', t + sw, H, .26 if s % 4 else .15, -.25)
    for edge in (8, 14, 19, 34, 46):  # a fill into a new part
        if edge - .25 <= b < edge: put('drums', t, tom([57, 52, 50, 45][int((b - edge + .25) * 16)]), .55, [-.5, -.2, .2, .5][int((b - edge + .25) * 16)])
    # bass: eighths that leave room for the kick
    if busy or chip or light:
        if s % 2 == 0: put('bass', t, tone(root - 12 + (12 if s in (6, 14) else 0), BEAT * .42, 'saw', 1100, .09, 160, d=.15, s=.6, r=.05), .52 if s % 4 else .42)
    elif half and s in (0, 6, 10): put('bass', t, tone(root - 12, BEAT * (1.3 if s == 0 else .8), 'saw', 600, .2, 140, s=.7, r=.1), .6)
    elif on(b, (2, 4)) and s % 2 == 0: put('bass', t, tone(root - 12, BEAT * .42, 'saw', 500, .09, 140, d=.15, s=.6, r=.05), .3 + .12 * (b - 2))
    # arpeggio
    notes = [chord[i] + 12 for i in (0, 2, 3, 4, 3, 2, 1, 2)]; m = notes[q % 8]
    if chip or on(b, (27.5, 30)): put('arp', t, tone(m, BEAT * .2, 'square', 4500, .1, 900, d=.08, s=.4, r=.04), .2, .3 * (-1) ** q)
    elif on(b, (0, 4), (4, 25.5), (30, 41), (46, OFF)):
        bright = 700 + 500 * min(b, 4) if b < 4 else 2900; put('arp', t, tone(m, BEAT * .2, 'saw', round(bright, -2), .09, 350, d=.1, s=.35, r=.09), .17 if b >= 4 else .24, .45 * (-1) ** q)
    elif on(b, (41, 44)) and s % 4 == 0: put('arp', t, tone(m, BEAT * .9, 'square', 1400, .3, 300, d=.4, s=.2, r=.4), .2, .5 * (-1) ** (q // 4))
for b in range(int(np.ceil(OFF))):  # pads, a chord a bar
    hold = (min(b + 1, OFF) - b) * BAR; quiet = on(b + .5, (25.5, 30)); dream = on(b + .5, (41, 44))
    for i, m in enumerate(CH[b % 4]): put('pad', b * BAR, tone(m, hold, 'saw', 2000 if not quiet else 900, 1.2, 500, a=.12, d=1.5, s=.8, r=.35, det=9), .15 if not dream else .2, (-.6, .5, -.2, .6, -.5)[i])
def sing(spans, kind, gain, cut, up=0):
    for b in range(int(OFF) + 1):
        for o, d, m in TUNE[b % 8]:
            p = b + o / 4
            if on(p, *spans): put('lead', p * BAR, tone(m + up, d * BEAT * .92, kind, cut, .35, 1100, a=.012, d=.4, s=.7, r=.12, det=6 if kind == 'saw' else 0), gain)
sing(TUNES, 'saw', .36, 5000); sing(SOFT, 'square', .15, 1600); sing(CHIP, 'square', .2, 5000)
# Into the beam: one low note that bends down as time slows. Into the close-up and the chorus: a rise.
t = np.arange(int(2 * BAR * SR)) / SR; f = 55 * 2 ** (-t / t[-1] * .0) ; bend = 220 * 2 ** (-np.minimum(1, t / (BAR * .9)) * 2); put('fx', 25.5 * BAR, np.sin(2 * np.pi * np.cumsum(bend) / SR) * np.exp(-t / 1.1) * np.minimum(1, t / .01), .4)
for e, n in ((4, 1), (30, 1)):
    t = np.arange(int(n * BAR * SR)) / SR; u = t / t[-1]; put('fx', (e - n) * BAR, sum(np.sin(2 * np.pi * np.cumsum(hz(57 + k + 12 * u)) / SR) for k in (0, 7)) * u ** 2 * np.minimum(1, (1 - u) * 60), .1)
for i, m in enumerate([45, 57, 64, 69, 71, 76]): put('fx', OFF * BAR + .12, tone(m, .5, 'saw', 1600, .5, 300, a=.01, d=.5, s=.2, r=1.9, det=7), .13, (-.3, .3, -.5, .5, -.2, .2)[i])  # after the switch: one last chord
# The pads and the arpeggio give way to each kick.
duck = np.ones(LEN + SR * 4)
for q in range(int(OFF * 16)):
    b = q / 16
    if ((on(b, *FULL) or on(b, *CHIP)) and q % 4 == 0) or (on(b, *HALF) and q % 16 in (0, 10)):
        i = int(b * BAR * SR); n = int(.26 * SR); duck[i:i + n] = np.minimum(duck[i:i + n], .35 + .65 * np.arange(n) / n)
for k, w in (('pad', 1), ('arp', .6), ('bass', .7)): buses[k] *= (1 - w + w * duck)[:, None]
# Echo and room
def echo(x, beats, back, times): return sum(np.roll(np.pad(x, ((0, 0), (0, 0))), int(beats * BEAT * SR) * k, 0)[:, ::(-1) ** k] * back ** k * (np.arange(len(x)) >= int(beats * BEAT * SR) * k)[:, None] for k in range(1, times + 1))
def room(x, long):
    n = int(long * 2.2 * SR); t = np.arange(n) / SR; out = np.zeros_like(x); N = len(x) + n
    for c in (0, 1): ir = band(rng.normal(size=n), 250, 5000) * np.exp(-t / long * 2.3) * np.minimum(1, t / .012); ir /= np.sqrt((ir ** 2).sum()); out[:, c] = np.fft.irfft(np.fft.rfft(x[:, c], N) * np.fft.rfft(ir, N), N)[:len(x)]
    return out
buses['lead'] += echo(buses['lead'], .75, .38, 4); buses['arp'] += echo(buses['arp'], .75, .35, 3)
send = .30 * buses['lead'] + .28 * buses['arp'] + .30 * buses['pad'] + .05 * buses['drums'] + .4 * buses['fx']; song = sum(buses.values()) + room(send, 1.5)
# The switch takes the song with it, all but the last chord.
o = int(OFF * BAR * SR); last = buses['fx'].copy(); last[:o] = 0; last += room(last, 1.8) * .4; fade = np.ones(len(song)); n = int(.03 * SR); fade[o:o + n] = np.linspace(1, 0, n); fade[o + n:] = 0; song = song * fade[:, None] + last * (1 - fade)[:, None]
song = song[:LEN]; song /= np.sqrt(np.mean(song[int(8 * BAR * SR):int(25 * BAR * SR)] ** 2)) / .12
# What the TV does by itself
def take(name, a, b, level, duck_to=1.):
    """Frames a to b of a quiet recording, at a level in dB over its loud part, with the song held down under it."""
    p = subprocess.run(['ffmpeg', '-v', 'error', '-i', V + f'quiet/{name}.wav', '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout; x = np.frombuffer(p, 'f4').reshape(-1, 2).astype(float)[a * 800:b * 800].copy()
    r = np.minimum(1, np.arange(len(x)) / 240); x *= (r * r[::-1])[:, None]; x *= 10 ** (level / 20) / max(1e-6, np.sqrt(np.mean(x ** 2, 1).reshape(-1)[:len(x) // 800 * 800].reshape(-1, 800).mean(1).max()))
    return x
def over(shot, x, take_frame, frm, hold):
    i = (at[shot] + take_frame - frm) * 800; n = min(len(x), LEN - i); g = np.ones(LEN); e = int(.04 * SR); g[i:i + n] = hold; g[max(0, i - e):i] = np.linspace(1, hold, e)[-min(e, i):]; g[i + n:i + n + e] = np.linspace(hold, 1, e)[:max(0, LEN - i - n)]; song[:] *= g[:, None]; song[i:i + n] += x[:n]
over('phone', take('phone', 30, 252, -21), 30, 0, .62); over('magnet', take('magnet', 240, 352, -16), 240, 0, .75); over('off', take('off', 149, 165, -22), 149, 50, 1.)
q = int(.5 * SR); song[-q:] *= np.linspace(1, 0, q)[:, None]
pcm = V + 'build/sound.f32'; song.astype('<f4').tofile(pcm); raw = ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', pcm]
def lufs(src): return float(re.findall(r'I:\s+(-[\d.]+) LUFS', subprocess.run(['ffmpeg', '-hide_banner', *src, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr)[-1])
L = lufs(raw); subprocess.run(['ffmpeg', '-v', 'error', '-y', *raw, '-af', f'volume={-18 - L:.2f}dB,alimiter=limit=0.7:level=0:attack=3:release=80', '-c:a', 'pcm_s16le', V + 'build/sim.wav'], check=True); print('song', round(LEN / SR, 2), 's,', L, 'LUFS, off at bar', round(OFF, 2), '; now', lufs(['-i', V + 'build/sim.wav']))
np.savez(V + 'build/buses.npz', **{k: np.sqrt((v[:LEN] ** 2).mean(1)[:LEN // 4000 * 4000].reshape(-1, 4000).mean(1)) for k, v in buses.items()})
