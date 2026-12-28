// The camcorder's side of the page's lists: its adjustments, their sheets, and ready-made walks. Like the bench's setups, a walk only sets physical values, and where it is.
export const CAM = async () => (await fetch('cam.json', { cache: 'no-cache' })).json();
export const CAM_NAMES = { cam_body: 'Hands and falls', cam_lens: 'Lens', cam_ccd: 'Image chip', cam_circuits: 'Camera circuits', cam_power: 'Battery and lamp', cam_deck: 'Recorder in the camera', cam_dv: 'Digital recorder', cam_fx: 'Effects', cam_lcd: 'Screen on the camera', cam_mic: 'Microphone', mall: 'The place', cam_night: 'Night vision' };
export const CAM_ABOUT = {
  cam_body: 'The camera hangs from a pair of hands like a weight on springs. Let go, and it is a box with corners.', cam_lens: 'Glass, an iris, and motors that hunt for the right focus and brightness.', cam_ccd: 'Light fills each cell with electrons. A full cell clips, a hot chip fills by itself, and a bright lamp leaks down its whole column.', cam_circuits: 'What turns charge into a picture: gain, white balance, gamma, and sharpening.', cam_power: 'Everything runs off one battery, through its contacts. The lamp takes most of it.',
  cam_deck: 'The drum is a flywheel. Turn the camera and the drum lags behind, so the picture is written late.', cam_mic: 'Two capsules on a machine full of motors, then an amplifier that turns itself up when it is quiet.', mall: 'Lamps, loudspeakers, air, and how strange it gets. What happens, and when, is written in web/strange.txt.',
  cam_dv: 'Numbers on a tape 6 mm wide. The heads write 300 tracks a second, five or six for each field, and a fifth of what they write is there to mend the rest. Past what can be mended, whole blocks are missing.', cam_fx: 'What the camera’s own circuits do to the picture before it is recorded.', cam_lcd: 'Rows of red, green, and blue dots over a lamp.',
  cam_night: 'The filter that keeps infrared from the chip swings aside, and an infrared lamp comes on. Dyes do not stop infrared, so there are no colors, and eyes shine. The picture is black and white; some makers dyed it green on purpose.',
};
/* What digital camcorders of about 2000 had in common: a lens of ten times, a small chip, hard edges, a light body with a small fast drum, and little for its motors to shake. */
const DIGITAL = { rec_dv: 1, lens_mm: 4.4, lens_most: 44, dig_zoom: 40, lens_f: 1.7, lens_dist: 2.5, lens_vig: 12, zoom_speed: 2.2, steady: 2, af_speed: 2.2, ccd_well: 20, ccd_read: 34, ccd_smear: .02, agc_max: 24, cam_detail: 150, cam_knee: 82, cam_chroma: 122, cam_noise: .5, psu_ripple: 0, cam_watts: 3.3, hand_mass: .65, hand_stiff: 3.4, drum_rate: 150, gyro_bw: 14, shock_lift: .02, shock_hz: 180, mic_motor: 1.5, mic_self: 25 };
export const WALKS = {
  'After closing': {},
  'Before anyone noticed': { mall_lights: 170, mall_shops: 160, mall_odd: 0, mall_sky: 160, mall_speed: 100, mall_music: 3 },
  'Power cut, with a lamp': { mall_lights: .03, mall_shops: 0, mall_sky: 14, mall_bad: 0, mall_music: -16, mall_speed: 62, mall_odd: 70, lamp: 1, agc_max: 24, mall_hum: -8 },
  'A cheap old camera': { ccd_read: 170, ccd_smear: .35, ccd_well: 14, lens_veil: 9, lens_vig: 60, agc_max: 26, cam_chroma: 75, wb_mode: 1, af_speed: .5, psu_ripple: 14, mic_kind: 0, mic_self: 42, mic_motor: 4, gyro_bw: 5 },
  'The battery is dying': { bat_charge: 4, bat_r: .26, bat_contact: .12, mall_lights: 20, mall_shops: 25 },
  'It has been dropped before': { lens_tilt: 55, bat_contact: .5, bat_bounce: 6, shock_lift: .2, shock_hz: 70, gyro_bw: 4, ccd_smear: .12, mall_odd: 60 },
  'Running late': { hand_bob: 1.8, hand_stiff: 2.2, run_v: 5.6, mall_odd: 100, mall_lights: 45, mall_shops: 30, mall_speed: 74 },
  'Night vision': { night: 1, mall_lights: .02, mall_shops: 0, mall_sky: 3, mall_bad: 0, mall_music: -14, mall_speed: 70, mall_odd: 75, agc_max: 30, mall_hum: -10 },
  'A dream of a hotel': { place: 'dream', mall_odd: 50, mall_music: -6, mall_speed: 82, mall_haze: .3, mall_soak: 12 },
  'The same dream, in the dark': { place: 'dream', night: 1, night_slow: 1, mall_lights: .6, mall_shops: 3, mall_sky: 5, mall_odd: 90, mall_music: -10, mall_speed: 66, mall_haze: .7, mall_soak: 10, agc_max: 30 },
  'A digital camcorder': { ...DIGITAL },
  'Digital, with three chips': { ...DIGITAL, ccd_kind: 1, lens_most: 60, dig_zoom: 2, lens_f: 1.6, steady: 1, ccd_well: 36, cam_detail: 120, cam_chroma: 130, cam_watts: 4.6, hand_mass: 1.5, hand_stiff: 2.8, mic_motor: .8, mic_self: 20, mall_shops: 130 },
  'Digital, small and cheap': { ...DIGITAL, ccd_well: 8, ccd_read: 48, ccd_smear: .06, lens_f: 1.8, dig_zoom: 60, agc_max: 28, cam_detail: 270, cam_knee: 72, wb_mode: 1, mic_kind: 0, mic_motor: 3, dv_sound: 1, hand_mass: .4, lcd_w: 370, lcd_h: 160, lcd_lag: 60 },
  'Digital, in the dark': { ...DIGITAL, night: 1, night_slow: 2, night_tint: 100, night_led: .5, mall_lights: .02, mall_shops: 0, mall_sky: 3, mall_bad: 0, mall_music: -14, mall_speed: 70, mall_odd: 75, agc_max: 30, mall_hum: -10 },
  'Digital, with dirty heads': { ...DIGITAL, dv_clog_b: .055, dv_dust: 6, dv_dust_r: 1.5, dv_dust_h: 1.5, shock_lift: .06, mall_odd: 60 },
  'Digital, taped in LP on an old tape': { ...DIGITAL, dv_lp: 1, dv_snr: 17.5, dv_track: .7, dv_dust: 14, dv_dust_r: 1.1, dv_sound: 1, mall_lights: 70, mall_speed: 80 },
  'Digital, as an old movie': { ...DIGITAL, fx_dig: 5, mall_speed: 74 },
  'A digital dream, with trails': { ...DIGITAL, place: 'dream', fx_dig: 4, fx_amt: 80, mall_odd: 60, mall_music: -6, mall_speed: 78, mall_haze: .4, mall_soak: 12 },
};
