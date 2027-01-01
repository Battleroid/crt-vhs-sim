# flash.py film.mp4: looks for flashing. For every second it counts how often at least a quarter of the picture jumps in brightness one way and then back (a pair of changes of 10 % or more of full brightness is one flash). More than 3 flashes in a second is too many.
import subprocess, sys, numpy as np
W, H, FPS = 64, 36, 60
b = subprocess.run(['ffmpeg', '-v', 'error', '-i', sys.argv[1], '-vf', f'scale={W}:{H}:flags=area', '-pix_fmt', 'gray', '-f', 'rawvideo', '-'], capture_output=True).stdout
a = (np.frombuffer(b, np.uint8).reshape(-1, H * W) / 255.0) ** 2.2
ext = a[0].copy(); way = np.zeros(W * H, int); n = len(a); hit = np.zeros((n, W * H), bool)
lo = a[0].copy(); hi = a[0].copy()
for i in range(1, n):  # turning points of each place's brightness, with 0.1 between them
    lo = np.minimum(lo, a[i]); hi = np.maximum(hi, a[i])
    up = (a[i] - lo >= .1) & (way <= 0) & (lo < .8); dn = (hi - a[i] >= .1) & (way >= 0) & (a[i] < .8)
    hit[i] = up | dn; way[up] = 1; way[dn] = -1; hi[up] = a[i][up]; lo[up] = a[i][up]; lo[dn] = a[i][dn]; hi[dn] = a[i][dn]
worst = []
for s in range(0, n - FPS + 1, 6):
    c = hit[s:s + FPS].sum(0) / 2; worst.append((float(np.sort(c)[-(W * H) // 4]), s / FPS))
bad = [(t, f) for f, t in worst if f > 3]; print(f'{n} frames; most flashes in a second over a quarter of the picture: {max(worst)[0]:.1f} at {max(worst)[1]:.1f} s; seconds with more than 3:', [round(t, 1) for t, _ in bad])
