// The plain way in: pick something to look at, make it better or worse, touch a few things. Every control here only moves the same
// physical values that the full bench shows.
const el = (t, p = {}, ...k) => { const e = Object.assign(document.createElement(t), p); e.append(...k); return e; };

/** What to look at: a setup, a picture of it, and which few controls make sense there. */
export const PICKS = [
  ['clean', 'A clean picture', 'Clean video', ['wear', 'tracking', 'cable', 'heads']],
  ['rental', 'A worn-out rental', 'Rental tape, played 300 times', ['wear', 'tracking', 'cable', 'heads']],
  ['weak', 'Bad reception', 'Far from the transmitter', ['signal', 'aim'], { tx_level: 33 }],
  ['magnet', 'A magnet on the screen', 'Magnet on the glass', ['pull']],
  ['old', 'A color TV from 1965', 'Convergence drifted, 1965', ['colors', 'wear']],
  ['computer', 'A computer you can use', 'Computer terminal', ['glow', 'cable']],
];
// Each slider: its name, its two ends, and what it moves: value, where it starts, where it ends, and how far along it begins.
const SLIDES = {
  wear: ['Tape', 'New', 'Ruined', [['tape_noise', -42, -31], ['debris', 1, 90], ['debris_h', 1.8, 3], ['head_wear', 0, .12], ['stretch', 0, 700, .2], ['crease', 0, 7, .5], ['tape_mold', 0, 2.6, .7]]],
  tracking: ['Tracking', 'Right', 'Way off', [['tracking', 0, 34]]],
  cable: ['Cable to the TV', 'Good', 'Falling apart', [['c2_shield', 1, 85], ['c2_contact', .05, 60, .3], ['c2_term', 75, 700, .6], ['ground_loop', 0, 130, .2]]],
  signal: ['Signal', 'Strong', 'Almost gone', [['tx_level', 66, 16]]],
  aim: ['Antenna', 'Aimed right', 'Aimed wrong', [['ant_az', 0, 90]]],
  pull: ['Magnet', 'Weak', 'Strong', [['magnet', .2, 8]]],
  colors: ['Colors line up', 'Yes', 'Not at all', [['conv_4', 0, 2.4], ['conv_6', 0, -1.6], ['conv_dyn', 100, 0], ['conv_2', 0, 1.2]]],
  bright: ['Brightness', 'Dark', 'Bright', [['bright', -.3, .3]]], color: ['Color', 'None', 'Too much', [['color', 0, 2]]], volume: ['Volume', 'Off', 'Loud', [['a_volume', 0, 1]]],
};
const GLOW = [[2, 'Green', '#4dff70'], [3, 'Amber', '#ffb01f'], [1, 'White', '#e9f2ff'], [4, 'Blue', '#5b8dff'], [5, 'Slow green', '#2fd45b']];

export function easy(b) {
  const root = document.querySelector('#easy'), { get, put, say } = b; let shows = [], now = null;
  const slide = (k) => {
    const [name, lo, hi, set] = SLIDES[k], p0 = set[0], id = `e_${k}`, r = el('input', { type: 'range', id, min: 0, max: 1, step: .005 }), box = el('div', { className: 'ease' }, el('label', { htmlFor: id, textContent: name }), r, el('span', { textContent: lo }), el('span', { textContent: hi })); let mine = false;
    r.oninput = () => { const u = +r.value; mine = true; for (const [q, a, z, from = 0] of set) put(q, a + (z - a) * Math.max(0, (u - from) / (1 - from))); mine = false; }; shows.push(() => { if (!mine) r.value = Math.max(0, Math.min(1, (get(p0[0]) - p0[1]) / (p0[2] - p0[1]))); }); return box;
  };
  const glow = () => { const s = el('div', { className: 'glow' }); s.setAttribute('role', 'radiogroup'); s.setAttribute('aria-label', 'Color of the letters'); for (const [v, name, c] of GLOW) { const e = el('button', {}, el('i'), name); e.firstChild.style.background = c; e.setAttribute('role', 'radio'); e.onclick = () => { put('phosphor', v); refresh(); }; shows.push(() => e.setAttribute('aria-checked', (get('phosphor') || 2) === v)); s.append(e); } return el('div', { className: 'ease' }, el('label', { textContent: 'Color of the letters' }), s); };
  const heads = () => { const s = el('div', { className: 'seg' }); s.setAttribute('role', 'radiogroup'); s.setAttribute('aria-label', 'The deck has'); ['Two heads', 'Four heads'].forEach((name, v) => { const e = el('button', { textContent: name }); e.setAttribute('role', 'radio'); e.onclick = () => { put('heads', v); refresh(); }; shows.push(() => e.setAttribute('aria-checked', get('heads') === v)); s.append(e); }); return el('div', { className: 'ease' }, el('label', { textContent: 'The deck has' }), s, el('p', { textContent: 'Pause to see what the extra pair is for.' })); };
  const refresh = () => { for (const f of shows) f(); };
  const act = (t, f, on) => { const e = el('button', { textContent: t }); e.onclick = async () => { await f(e); refresh(); }; if (on) shows.push(() => { const v = on(); e.setAttribute('aria-pressed', !!v); if (typeof v === 'string') e.textContent = v; else if (v === false) e.textContent = t; }); return e; };
  function show() {
    shows = []; const pick = PICKS.find(([k]) => k === now), tiles = el('div', { className: 'tiles' }, ...PICKS.map(([k, name]) => { const e = el('button', {}, el('img', { src: `easy/${k}.jpg`, alt: '', width: 154, height: 104 }), name); e.setAttribute('aria-pressed', k === now); e.dataset.pick = k; e.onclick = () => choose(k); return e; }));
    const frame = el('div', { className: 'framing' }); frame.dataset.id = 'easy'; const bits = pick[3].map((k) => (k === 'glow' ? glow() : k === 'heads' ? heads() : slide(k))), mono = now === 'computer';
    root.replaceChildren(el('header', {}, el('h1', { textContent: 'Pick something to look at' })), el('div', { className: 'body' }, tiles, frame,
      el('h2', { textContent: 'Make it better or worse' }), ...bits, slide('bright'), ...(mono ? [] : [slide('color')]), slide('volume'),
      el('h2', { textContent: 'Do something' }), el('div', { className: 'acts' }, act('Sound on', () => b.sound(), () => (b.sounding() ? 'Sound off' : false)), act('Deck noise off', () => put('a_deck', get('a_deck') ? 0 : 1), () => (get('a_deck') ? false : 'Deck noise on')), act('Call the phone', () => b.phone(), () => (get('i_gsm') > 0 ? 'Hang up' : false)), ...(pick[3].includes('heads') ? [act('Pause', () => b.deck('pause'), () => (b.paused() ? 'Play' : false)), act('Copy the tape', () => b.copyTape())] : []), act('Look closer', () => { near = !near; b.go(near ? 'Screen' : 'Bench'); }, () => (near ? 'Step back' : false)), ...(mono ? [] : [act('Play my own video', () => b.program('file'))]), act('Take a camcorder for a walk', () => b.goOut()), act('Surprise me', surprise), act('Fix everything', () => choose(now))),
      el('p', { textContent: mono ? 'Click the screen and type. Click anywhere else to stop.' : 'You can also grab things on the table and drag them: the magnets, the phone, the cable plugs.' })),
    el('footer', {}, el('button', { id: 'full', textContent: 'Show all the controls', onclick: () => mode(false) }), ' ', el('button', { textContent: 'Reset all', onclick: () => b.resetAll() }))); b.framing(); refresh();
  }
  let near = false, busy = false, next = null; // picked while the last pick was still being set up
  async function choose(k, more) { if (busy) { next = [k, more]; return; } busy = true; root.setAttribute('aria-busy', true); now = k; show(); try { await b.setup(PICKS.find(([q]) => q === k)[2]); /* a magnet leaves its mark on the mask after it is gone */ b.degauss(); for (const [q, v] of Object.entries(PICKS.find(([p]) => p === k)[4] ?? {})) put(q, v); await more?.(); if (k === 'computer' || near) { near = true; b.go('Screen'); } } catch (e) { say(e.message); } finally { busy = false; root.removeAttribute('aria-busy'); refresh(); } if (next) { const n = next; next = null; return choose(...n); } if (k === 'computer') b.type(true); }
  /** Anything but the computer, with something gone wrong that was not wrong before. */
  const surprise = () => { const r = Math.random, some = PICKS.filter(([k]) => k !== 'computer' && k !== now), [k, , , ks] = some[r() * some.length | 0]; return choose(k, () => { for (const q of ks) if (SLIDES[q]) for (const [p, a, z, from = 0] of SLIDES[q][3]) { const u = .15 + r() * .6; put(p, a + (z - a) * Math.max(0, (u - from) / (1 - from))); } }); };
  function mode(on) { document.body.classList.toggle('easy', on); try { localStorage.setItem('controls', on ? 'easy' : 'all'); } catch { /* then it is forgotten */ } if (on) { now ??= 'clean'; show(); } else b.full(); }
  return { mode, choose, refresh, reset: () => { near = false; return choose('clean'); }, get on() { return document.body.classList.contains('easy'); }, set now(k) { now = k; } };
}
