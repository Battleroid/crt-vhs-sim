// Ready-made states of the bench. Each only sets physical values and where things stand; what you see and hear follows from them.
// `tape`: the program is recorded again under these values first. `at`: where a loose thing is held, from the middle of the screen, m.
// A terminal's own circuits: brightness alone on its wire, with room for sharp letters, and all of the picture on the glass.
const TERMINAL = { vcr_link: 1, enc_y_bw: 6, vid_bw: 20, width: .94, height: .94 };
/** The bench at its best: a quiet tape, a deck in perfect order with four heads, brightness and color on wires of their own. What is left is what VHS and a tube are. */
export const CLEAN = 'Clean video';
export const SETUPS = {
  [CLEAN]: { set: { tape_noise: -62, debris: 0, head_wear: 0, vcr_preamp_nf: .1, drum_err: 0, capstan_ecc: 0, reel_drag: 0, heads: 1, vcr_link: 1, tv_comb: 2, b_ripple: 0, a_track: 1 } },
  'New tape, good cable': {},
  'Rental tape, played 300 times': { set: { tape_noise: -37, debris: 30, debris_h: 2.2, coercivity: 620, tape_heat: 18, stretch: 260, head_wear: .07, tracking: 8, reel_drag: 30, drum_err: .5, back_tension: .22, crease: 1.2, crease_pos: 8 } },
  'Six hours on one tape (EP)': { tape: { rec_speed: 2 } },
  'Fourth copy of a copy': { copies: 4 },
  'Paused, two heads': { pause: true },
  'Paused, four heads': { set: { heads: 1 }, pause: true },
  'Tracking off': { set: { tracking: 27 } },
  'Bent entry guide': { set: { guide_in: 34, guide_out: -6 } },
  'One head clogged': { set: { clog_b: 2.2 } },
  'Chewed tape edge': { set: { crease: 9, crease_pos: 22, debris: 25, stretch: 700, reel_drag: 45 } },
  'Weak pinch roller': { set: { pinch_force: 1.5, servo_lock: 1, back_tension: .42 } },
  'Moldy basement tape': { set: { tape_mold: 3.4, debris: 90, tape_noise: -34, head_wear: .08 } },
  'Recorded too hard, played on a worn head': { tape: { rec_y: 4600, rec_c: 1100 }, set: { head_wear: .22, vcr_sharp: 8 } },
  'Far from the transmitter': { deck: 0, set: { vcr_link: 3, tv_input: 1, tx_level: 27, ant_az: 38 } },
  'Between tall buildings': { deck: 0, set: { vcr_link: 3, tv_input: 1, tx_level: 64, ghost1: -9, ghost1_us: 1.3, ghost2: -15, ghost2_us: 3.4 } },
  'Another station on the channel': { deck: 0, set: { vcr_link: 3, tv_input: 1, tx_level: 52, cochannel: -22, cochannel_off: 10.2 } },
  'Deck on channel 3': { set: { vcr_link: 2, tv_input: 1, fine_tune: 120 } },
  'A call comes in beside the TV': { set: { i_gsm: 2 }, phone: true },
  'Phone beside a torn cable': { set: { i_gsm: 2, gsm_does: 2, c2_shield: 70 }, near: 'phone_gsm' },
  'Dimmer and drill on the same outlet': { set: { i_dimmer: 45, i_drill: 70, c2_shield: 45, ground_loop: 60, room: 40 } },
  'Long bad cable, no terminator': { set: { c2_type: 0, c2_len: 60, c2_term: 1200, c2_contact: 45, c2_shield: 20 } },
  'Magnet on the glass': { set: { magnet: 2.5 }, at: { magnet_bar: [.11, .05, .035] } },
  'Speaker against the set': { set: { speaker: 8 }, at: { speaker_unshielded: [-.29, -.12, .02] } },
  'Convergence drifted, 1965': { set: { tube: 3, conv_4: 1.1, conv_4a: 25, conv_6: -.8, conv_dyn: 45, conv_2: .7 } },
  'Tired tube, dry capacitors': { set: { emission_r: 38, emission_g: 62, emission_b: 55, heater: 5.6, hv_r: 9, b_ripple: 9, focus: 420, g2: 505, contrast: 1.4 } },
  'Vertical output failed': { set: { vdrive: 0 } },
  'Studio monitor, S-Video': { set: { tube: 2, vcr_link: 1, tv_comb: 2 } },
  'The deck after thirty years': { set: { vfd_hours: 70000, vfd_fil: 2.4, vfd_fall: 210, vfd_blank: 10, vfd_bias: 1.7, tape_noise: -38, head_wear: .05, drum_err: .4 }, view: 'Display' },
  'Computer terminal': { deck: 0, program: 'toy', set: { tube: 6, ...TERMINAL } },
  'Computer terminal, amber': { deck: 0, program: 'toy', set: { tube: 6, phosphor: 3, ...TERMINAL } },
  'Green terminal': { deck: 0, set: { tube: 6, pattern: 2 } },
  'PAL tape and set': { tape: { std: 1 } },
};
export const ABOUT = {
  display: 'A flat vacuum tube. Hot wires give off electrons, a mesh lets them through to one digit at a time, and the powder on its segments glows.',
  source: 'What the encoder is given, and how it packs it into one composite signal.', vcr_electronics: 'The deck’s circuits. Brightness becomes the frequency of a carrier, color is moved down to 629 kHz under it.', heads: 'Two heads on the spinning drum take turns, one field each. Their gaps lean opposite ways so each hears little of the other’s track.', transport: 'The motors, guides, and rollers that pull the tape past the drum at a steady speed.', tape: 'Magnetic particles on a 20 µm plastic film. Every fault here has a place on the tape and comes round again.',
  cable: 'Each cable is a transmission line. Its loss, reflections, and what it picks up follow from its length, shield, and ends.', antenna: 'What arrives from the station, straight and by way of reflections.', tuner: 'Brings the channel down to picture and sound.', decoder: 'Separates brightness, color, and sync, and drives the three guns.', supply: 'Mains in, up to 30 kV out. A bright picture pulls the anode voltage down, and the picture grows.', gun: 'Hot cathodes let electrons go; the grids meter and focus them.', yoke: 'Coils and ring magnets that steer the three beams to meet at one place.', mask: 'A steel sheet that lets each beam reach only its own color. It magnetizes, and it warms and bulges.', tube: 'Phosphor, glass, and the shape of the bulb.', interference: 'Things on the bench that disturb the picture. Each acts by where it stands: drag it closer to a cable, an antenna, or the screen.', audio: 'Sound from the tape’s edge or from the spinning heads, the TV’s speaker, and the machines themselves.', cabinet: 'The room and the camera you look through.', drum: 'The drum turns 30 times a second, tilted, so its heads write slanted tracks.',
};
export const NAMES = { source: 'Program', vcr_electronics: 'Deck circuits', heads: 'Video heads', transport: 'Tape transport', tape: 'Tape', display: 'Deck display', cable: 'Cables', antenna: 'Antenna and signal', tuner: 'Tuner', decoder: 'Picture circuits', supply: 'Power and high voltage', gun: 'Electron guns', yoke: 'Yoke and convergence', mask: 'Shadow mask', tube: 'Tube', interference: 'Interference', audio: 'Sound', cabinet: 'Room and camera' };
