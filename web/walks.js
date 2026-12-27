// The camcorder's side of the page's lists: its adjustments, their sheets, and ready-made walks. Like the bench's setups, a walk only sets physical values, and where it is.
export const CAM = async () => (await fetch('cam.json', { cache: 'no-cache' })).json();
export const CAM_NAMES = { cam_body: 'Hands and falls', cam_lens: 'Lens', cam_ccd: 'Image chip', cam_circuits: 'Camera circuits', cam_power: 'Battery and lamp', cam_deck: 'Recorder in the camera', cam_mic: 'Microphone', mall: 'The place', cam_night: 'Night vision' };
export const CAM_ABOUT = {
  cam_body: 'The camera hangs from a pair of hands like a weight on springs. Let go, and it is a box with corners.', cam_lens: 'Glass, an iris, and motors that hunt for the right focus and brightness.', cam_ccd: 'Light fills each cell with electrons. A full cell clips, a hot chip fills by itself, and a bright lamp leaks down its whole column.', cam_circuits: 'What turns charge into a picture: gain, white balance, gamma, and sharpening.', cam_power: 'Everything runs off one battery, through its contacts. The lamp takes most of it.',
  cam_deck: 'The drum is a flywheel. Turn the camera and the drum lags behind, so the picture is written late.', cam_mic: 'Two capsules on a machine full of motors, then an amplifier that turns itself up when it is quiet.', mall: 'Lamps, loudspeakers, air, and how strange it gets. What happens, and when, is written in web/strange.txt.',
  cam_night: 'The filter that keeps infrared from the chip swings aside, and an infrared lamp comes on. Dyes do not stop infrared, so there are no colors, and eyes shine. The picture is black and white; some makers dyed it green on purpose.',
};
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
};
