// The camcorder's side of the page's lists: its adjustments, their sheets, and its scenarios, camcorders and their conditions. Like the bench's setups, these only set physical values, and where the walk is.
export const CAM = async () => (await fetch('cam.json', { cache: 'no-cache' })).json();
export const CAM_NAMES = { cam_body: 'Hands and falls', cam_lens: 'Lens', cam_filter: 'Filter on the lens', cam_ccd: 'Image chip', cam_circuits: 'Camera circuits', cam_power: 'Battery and lamp', cam_deck: 'Recorder in the camera', cam_dv: 'Digital recorder', cam_fx: 'Effects', cam_lcd: 'Screen on the camera', cam_mic: 'Microphone', mall: 'The place', cam_night: 'Night vision' };
export const CAM_ABOUT = {
  cam_body: 'The camera hangs from a pair of hands like a weight on springs. Let go, and it is a box with corners.', cam_lens: 'Glass, an iris, and motors that hunt for the right focus and brightness.', cam_filter: 'A disc of glass screwed on in front. It scatters light, holds some of it back, or passes only what swings one way.', cam_ccd: 'Light fills each cell with electrons. A full cell clips, a hot chip fills by itself, and a bright lamp leaks down its whole column.', cam_circuits: 'What turns charge into a picture: gain, white balance, gamma, and sharpening.', cam_power: 'Everything runs off one battery, through its contacts. The lamp takes most of it.',
  cam_deck: 'The drum is a flywheel. Turn the camera and the drum lags behind, so the picture is written late.', cam_mic: 'Two capsules on a machine full of motors, then an amplifier that turns itself up when it is quiet.', mall: 'Lamps, loudspeakers, air, and how strange it gets. What happens, and when, is written in web/strange.txt.',
  cam_dv: 'Numbers on a tape 6 mm wide. The heads write 300 tracks a second, five or six for each field, and a fifth of what they write is there to mend the rest. Past what can be mended, whole blocks are missing.', cam_fx: 'What the camera’s own circuits do to the picture before it is recorded.', cam_lcd: 'Rows of red, green, and blue dots over a lamp.',
  cam_night: 'The filter that keeps infrared from the chip swings aside, and an infrared lamp comes on. Dyes do not stop infrared, so there are no colors, and eyes shine. The picture is black and white; some makers dyed it green on purpose.',
};
/** What the walk begins with, and goes back to. */
export const FIRST = { scene: 'After closing', camera: 'VHS-C', state: 'In good order' };
/** Where, and in what light. */
export const SCENES = {
  'The mall': {
    'After closing': {},
    'Before anyone noticed': { mall_lights: 170, mall_shops: 160, mall_odd: 0, mall_sky: 160, mall_speed: 100, mall_music: 3 },
    'Most of the lights off': { mall_lights: 20, mall_shops: 25 },
    'Power cut, with a lamp': { mall_lights: .03, mall_shops: 0, mall_sky: 14, mall_bad: 0, mall_music: -16, mall_speed: 62, mall_odd: 70, lamp: 1, agc_max: 24, mall_hum: -8 },
    'Night vision': { night: 1, mall_lights: .02, mall_shops: 0, mall_sky: 3, mall_bad: 0, mall_music: -14, mall_speed: 70, mall_odd: 75, agc_max: 30, mall_hum: -10 },
    'Running late': { hand_bob: 1.8, hand_stiff: 2.2, run_v: 5.6, mall_odd: 100, mall_lights: 45, mall_shops: 30, mall_speed: 74 },
  },
  'The dream': {
    'A dream of a hotel': { place: 'dream', mall_odd: 50, mall_music: -6, mall_speed: 82, mall_haze: .3, mall_soak: 12 },
    'The same dream, in the dark': { place: 'dream', night: 1, night_slow: 1, mall_lights: .6, mall_shops: 3, mall_sky: 5, mall_odd: 90, mall_music: -10, mall_speed: 66, mall_haze: .7, mall_soak: 10, agc_max: 30 },
  },
};
/* What digital camcorders of about 2000 had in common: a lens of ten times, a small chip, hard edges, a light body with a small fast drum, little for its motors to shake, and night vision dyed green. */
const DIGITAL = { rec_dv: 1, lens_mm: 4.4, lens_most: 44, dig_zoom: 40, lens_f: 1.7, lens_dist: 2.5, lens_vig: 12, zoom_speed: 2.2, steady: 2, af_speed: 2.2, ccd_well: 20, ccd_read: 34, ccd_smear: .02, agc_max: 24, cam_detail: 150, cam_knee: 82, cam_chroma: 122, cam_noise: .5, psu_ripple: 0, cam_watts: 3.3, hand_mass: .65, hand_stiff: 3.4, drum_rate: 150, gyro_bw: 14, shock_lift: .02, shock_hz: 180, mic_motor: 1.5, mic_self: 25, night_slow: 2, night_tint: 100, night_led: .5 };
export const CAMERAS = {
  VHS: {
    /* A drum of full size turns 30 times a second. The camera rests on a shoulder, and its microphone sits far from its motors. */
    'Full-size VHS': { lens_mm: 5.4, lens_most: 43, zoom_speed: 1.4, af_speed: .9, ccd_read: 90, ccd_smear: .12, agc_max: 15, cam_detail: 90, cam_chroma: 95, hand_mass: 3, hand_stiff: 4.2, hand_tremor: .5, drum_rate: 30, gyro_bw: 6, cam_watts: 9, bat_r: .12, mic_kind: 0, mic_self: 32, mic_motor: .6 },
    'VHS-C': {},
    'VHS-C, cheap': { ccd_read: 170, ccd_smear: .35, ccd_well: 14, lens_veil: 9, lens_vig: 60, agc_max: 26, cam_chroma: 75, wb_mode: 1, af_speed: .5, psu_ripple: 14, mic_kind: 0, mic_self: 42, mic_motor: 4, gyro_bw: 5 },
  },
  Digital: {
    MiniDV: { ...DIGITAL },
    'MiniDV, three chips': { ...DIGITAL, ccd_kind: 1, lens_most: 60, dig_zoom: 2, lens_f: 1.6, steady: 1, ccd_well: 36, cam_detail: 120, cam_chroma: 130, cam_watts: 4.6, hand_mass: 1.5, hand_stiff: 2.8, mic_motor: .8, mic_self: 20 },
    'MiniDV, pocket size': { ...DIGITAL, ccd_well: 8, ccd_read: 48, ccd_smear: .06, lens_f: 1.8, dig_zoom: 60, agc_max: 28, cam_detail: 270, cam_knee: 72, wb_mode: 1, mic_kind: 0, mic_motor: 3, dv_sound: 1, hand_mass: .4, lcd_w: 370, lcd_h: 160, lcd_lag: 60 },
    /* The same numbers on 8 mm tape. Tracks 16.3 um wide instead of 10 give 2.1 dB more signal over noise. */
    Digital8: { ...DIGITAL, lens_most: 60, dig_zoom: 25, lens_f: 1.6, cam_detail: 180, cam_watts: 4.2, hand_mass: .95, hand_stiff: 3.1, drum_rate: 75, gyro_bw: 11, mic_motor: 2, night_led: 1, dv_snr: 22.1, dv_sound: 1, lcd_w: 370, lcd_h: 166, lcd_lag: 45 },
  },
};
const ANY = {
  'In good order': {},
  'Battery dying': { bat_charge: 4, bat_r: .26, bat_contact: .12 },
  'Dropped before': { lens_tilt: 55, bat_contact: .5, bat_bounce: 6, shock_lift: .2, shock_hz: 70, gyro_bw: 4, ccd_smear: .12 },
  'Greasy lens': { lens_veil: 16, lens_vig: 45 },
  'Left in a hot car': { ccd_temp: 72, ccd_dark: 30 },
  'Worn motors': { af_speed: .25, ae_speed: .7, zoom_speed: .7, mic_motor: 5 },
  'White balance set wrong': { wb_mode: 2 },
};
/** What state a camcorder is in. Those with VHS inside also set the deck and the tape of the bench, for these are in the camera during the walk. */
export const STATES = {
  VHS: { ...ANY, 'Dirty head': { clog_b: 2.2 }, 'Worn-out tape': { tape_noise: -36, debris: 40, debris_h: 2.2, stretch: 260, crease: 1.2, crease_pos: 8 }, 'Six hours on one tape (EP)': { rec_speed: 2 } },
  Digital: { ...ANY, 'Dirty head': { dv_clog_b: .055, dv_dust: 6, dv_dust_r: 1.5, dv_dust_h: 1.5, shock_lift: .06 }, 'LP on an old tape': { dv_lp: 1, dv_snr: 17.5, dv_track: .7, dv_dust: 14, dv_dust_r: 1.1, dv_sound: 1 }, 'Old movie effect': { fx_dig: 5 }, 'Trail effect': { fx_dig: 4, fx_amt: 80 } },
};
export const kindOf = (camera) => Object.keys(CAMERAS).find((k) => CAMERAS[k][camera]);
const sceneOf = (n) => Object.values(SCENES).find((g) => g[n])[n];
/** All that a scenario, a camcorder and its condition set together, and the place. The condition comes before the camcorder, and that before the scenario; of two limits on gain the higher counts. */
export function outfit({ scene, camera, state }) {
  const kind = kindOf(camera), s = sceneOf(scene), c = CAMERAS[kind][camera], { place = 'mall', ...set } = { ...s, ...c, ...STATES[kind][state] };
  if (s.agc_max && c.agc_max) set.agc_max = Math.max(s.agc_max, c.agc_max); return { place, set };
}
