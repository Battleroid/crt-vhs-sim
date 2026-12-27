// The camcorder's side of the page's lists: its adjustments, their sheets, and ready-made walks. Like the bench's setups, a walk only sets physical values.
export const CAM = async () => (await fetch('cam.json', { cache: 'no-cache' })).json();
export const CAM_NAMES = { cam_body: 'Hands and falls', cam_lens: 'Lens', cam_ccd: 'Image chip', cam_circuits: 'Camera circuits', cam_power: 'Battery and lamp', cam_deck: 'Recorder in the camera', cam_mic: 'Microphone', mall: 'The mall' };
export const CAM_ABOUT = {
  cam_body: 'The camera hangs from a pair of hands like a weight on springs. Let go, and it is a box with corners.', cam_lens: 'Glass, an iris, and motors that hunt for the right focus and brightness.', cam_ccd: 'Light fills each cell with electrons. A full cell clips, a hot chip fills by itself, and a bright lamp leaks down its whole column.', cam_circuits: 'What turns charge into a picture: gain, white balance, gamma, and sharpening.', cam_power: 'Everything runs off one battery, through its contacts. The lamp takes most of it.',
  cam_deck: 'The drum is a flywheel. Turn the camera and the drum lags behind, so the picture is written late.', cam_mic: 'Two capsules on a machine full of motors, then an amplifier that turns itself up when it is quiet.', mall: 'A mall after closing. Its lamps, loudspeakers, and whatever else is in it.',
};
export const WALKS = {
  'After closing': {},
  'Before anyone noticed': { mall_lights: 170, mall_shops: 160, mall_odd: 0, mall_sky: 160, mall_speed: 100, mall_music: 3 },
  'Power cut, with a lamp': { mall_lights: .03, mall_shops: 0, mall_sky: 14, mall_bad: 0, mall_music: -16, mall_speed: 62, mall_odd: 70, lamp: 1, agc_max: 24, mall_hum: -8 },
  'A cheap old camera': { ccd_read: 170, ccd_smear: .35, ccd_well: 14, lens_veil: 9, lens_vig: 60, agc_max: 26, cam_chroma: 75, wb_mode: 1, af_speed: .5, psu_ripple: 14, mic_kind: 0, mic_self: 42, mic_motor: 4, gyro_bw: 5 },
  'The battery is dying': { bat_charge: 4, bat_r: .26, bat_contact: .12, mall_lights: 20, mall_shops: 25 },
  'It has been dropped before': { lens_tilt: 55, bat_contact: .5, bat_bounce: 6, shock_lift: .2, shock_hz: 70, gyro_bw: 4, ccd_smear: .12, mall_odd: 60 },
  'Running late': { hand_bob: 1.8, hand_stiff: 2.2, run_v: 5.6, mall_odd: 100, mall_lights: 45, mall_shops: 30, mall_speed: 74 },
};
