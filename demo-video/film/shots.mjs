// The film's order. `say`: [frame, text], with | for a new line. Times are in frames of the recording, 60 a second.
const B = (n) => Math.round(n * 100.7); // one bar of the simulator's tune
export const SHOTS = [
  { name: 'open', say: [[280, 'Every phosphor dot is there']] },
  { name: 'wear', say: [[20, 'Wear out the tape'], [232, 'Put the tracking off']], dial: (f, notes) => { const v = notes.find((q) => q[1] === 'v' && q[0] === f); if (!v) return null; const [noise, track] = v[2].split(' ').map(Number); const seen = Math.max(0, Math.min(1, (f - 19) / 10, Math.abs(f - 231.5) / 10)).toFixed(3); return f < 20 ? null : f < 232 ? ['Tape noise', noise, 'dB', ((noise + 62) / 26).toFixed(3), seen] : ['Tracking', track, 'µm', (track / 50).toFixed(3), seen]; } },
  { name: 'magnet', say: [[10, 'Hold a magnet to the glass'], [241, 'Degauss it']], hand: 241 },
  { name: 'phone', say: [[10, 'Call the phone beside it']] },
  { name: 'tubes', say: [[0, 'Seven tubes|']], names: 0 },
  { name: 'apart', say: [[16, 'Open the cases'], [96, 'Pull everything apart']] },
  { name: 'drum', say: [[6, 'Follow the tape around the drum']] },
  { name: 'display', say: [[6, 'Read the deck']] },
  { name: 'beam', say: [[40, 'Slow down time to see the beam']] },
  { name: 'toy', n: B(2.5), say: [[6, 'Use the toy computer']], gain: 3 },
  { name: 'own', n: B(2), say: [[6, 'Play your own video']] },
  { name: 'copy', n: B(2), say: [[6, 'Copy the tape three times']] },
  { name: 'walk', n: B(3), say: [[6, 'Take a camcorder|for a walk']] },
  { name: 'digital', n: B(2), say: [[4, 'Switch to|MiniDV']] },
  { name: 'night', n: B(2), say: [[4, 'Night vision']] },
  { name: 'water', say: [[4, 'Walk into|the dream']] },
  { name: 'street', say: [[0, 'Walk into|the dream']] },
  { name: 'game', say: [[4, 'Put the look|on your game|']], names: 0, sound: 'wear', soundFrom: 0 },
  { name: 'tui', n: B(3), say: [[4, 'Put it on any video,|from the terminal']], sound: 'open', soundFrom: 0, gain: -3 },
  { name: 'out', n: B(1), say: [[0, 'The finished|video']], gain: 6 },
  { name: 'off', from: B(.5), say: [] },
];
/** Big words: shot, frame, how long, x, y, size in points on a picture of 960 by 540, text. */
export const SIGNS = [['open', 24, 190, 40, 36, 44, 'CRT and VHS simulator'], ['off', B(1) + 20, 999, 40, 36, 44, 'CRT and VHS simulator'], ['off', B(1) + 34, 999, 42, 92, 20, 'github.com/Battleroid/crt-vhs-sim']];
