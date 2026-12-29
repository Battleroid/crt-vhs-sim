# What is simulated, and where it stops

Nothing on the screen is drawn as an effect. Snow, tracking bars, dot crawl, flagging, blooming, purity blotches, and head-switching noise come out of the state below. Every slider is a physical quantity.

## The chain

| Stage | Model | Where |
|---|---|---|
| Encoder | Camera gamma, YUV, band limits, sync, setup, burst, interlace, at four times the subcarrier (14.318 MHz NTSC, 17.734 MHz PAL) | `web/wgsl/signal.wgsl` |
| Cable | Transmission line from R, L, G, C with skin effect, between real source and load impedances; pickup through the shield | `sim/dsp.blood`, `sim/noise.blood` |
| Recording | Pre-emphasis, clippers, luma FM, color moved under it, sum as a field in the gap | `signal.wgsl` |
| Tape | Karlqvist head field through four depths of coating, each with a Preisach hysteresis model run 57 million times a second; surface flux kept per sample | `signal.wgsl` |
| Pickup | Head width in 32 strips across the real track layout, with azimuth; gap, spacing, resonance, preamp and particle noise | `signal.wgsl`, `sim/state.blood` |
| Transport | Drum and capstan servos, tension, slip, stretch, lengthwise ringing, lacing, 256 steps a field | `sim/mech.blood` |
| Playback | Limiter, discriminator, de-emphasis, dropout compensator, color phase loop and comb, clocked by the sync read off the tape | `signal.wgsl` |
| Off air | Vestigial-sideband carrier, antenna pattern, reflections, co-channel, noise figure, IF filter, AGC, detector | `signal.wgsl` |
| TV circuits | Sync slicer, horizontal and vertical oscillators, burst loop, notch or comb, video amplifier slew | `signal.wgsl` |
| Supplies | Anode voltage under beam load, beam limiter, ripple, heater warm-up | `sim/tube.blood`, `signal.wgsl` |
| Beam | Relativistic electrons stepped through the yoke, ring magnets, Earth's field, and any magnet on the bench (Boris method) | `web/wgsl/tube.wgsl` |
| Mask | Each beam projected through the apertures to the phosphor; vector hysteresis in the steel; heating and doming, less what the mask's springs make up | `tube.wgsl`, `beam.wgsl` |
| Light | Two-part phosphor decay, burn, reflection inside the glass, exposure time | `glass.wgsl`, `scene.wgsl` |
| Sound | Biased linear track, Hi-Fi FM carriers with companding, TV sound carrier, speaker, machine noise | `sim/audio.blood` |
| The deck's display | Wires warm by what they radiate and give electrons by Richardson's law; mesh and segments draw them by Child's law; each digit has its turn, and a slow mesh or too little bias leaves ghosts; powder and wires age. The dot matrix has twenty meshes instead of ten, so each letter gets half the time and is dimmer at the same voltage | `sim/vfd.blood`, `web/vfd.js` |

The camcorder comes before all of this. Its recorder and tape are the ones above, with the recording heads two tracks ahead of the playing ones.

| Stage | What is computed | Where |
|---|---|---|
| Person | A mass on legs. Walking vaults over a straight leg, running drops into a bent one; knees and trunk are damped springs; steps vary, and effort quickens the breath | `cam/world.blood` |
| Camera body | Held by springs in six directions, with tremor. Let go, it is a rigid box that bounces and slides on eight corners. 64 steps a field | `cam/world.blood` |
| Drum in the hand | A flywheel in a case that turns: angular acceleration about its axis against the servo. The lateness decides where on the tape each part of the signal lands | `cam/world.blood`, `lay` in `signal.wgsl` |
| Knocks | The tape rings on its guides and lifts off the head, so the recording field no longer reaches it. Battery contacts open, and the supply lives off its capacitor | `cam/world.blood`, `magnetize` in `signal.wgsl` |
| The mall's light | Rays from every surface to the lamps and to each other, eight groups of lamps apart, so each can flicker or fail | `lampat`, `bake` in `web/wgsl/mall.wgsl` |
| Fine shade | Each stored place also knows how open it is. A short ray from the very spot that is seen says how open that spot is, and the stored light is scaled by the difference. Somebody who walks by shades the floor too | `shade` in `mall.wgsl` |
| Lamp bounce | A ray picked from the beam of the camera's lamp, or of its infrared one, lands somewhere, and that spot lights the one that is seen | `again` in `mall.wgsl` |
| No camera | One ray through a point for each dot, 1440 by 1080, mixed over about sixteen fields. Brightness follows as an eye's does, and nothing is white balanced | `sight`, `settle`, `adapt` in `mall.wgsl`, `web/bare.js` |
| Lens | Rays through the opening and over the time the shutter is open: depth of field, motion blur, distortion, vignetting, scattered light | `mall.wgsl` |
| Filter on the lens | Diffusion, fog, and a star turn part of the light by a small angle, so the glow gets wider as you zoom. Glass, water, and polished floors reflect by Fresnel's equations for each polarization, and a polarizer passes one direction. Density and color filters pass a share of each color, and most of the infrared | `see`, `glow`, `star` in `mall.wgsl`, `filter` in `cam/world.blood` |
| Chip | Cyan, yellow, magenta, and green cells read in pairs of rows; full well, shot noise, dark charge that doubles every 8 degrees, smear down the columns | `mall.wgsl` |
| Night vision | The infrared filter swings aside and infrared diodes light up. Each lamp group and paint has its own share of infrared; every cell of the chip takes it alike, so there is no color. A slow shutter lets the chip gather for up to 8 fields, and a memory repeats the picture meanwhile | `mall.wgsl`, `cam/world.blood` |
| Haze, water, eyes | Haze sends lamp light back along each ray; water reflects, bends, and tints; an eye returns light to the lamp beside the lens | `mall.wgsl` |
| The places | Boxes and models for the mall and the dream. The dream's doors move you, your motion, and the camera together, so the joint does not show | `cam/mall.blood`, `cam/dream.blood` |
| Strange things | `web/strange.txt` says when; the simulation says how it looks and sounds | `web/strange.js` |
| Camera circuits | Color from the difference of neighbors, one color difference a line; white balance, knee, gamma, sharpening, converter ripple | `mall.wgsl` |
| Motors | Iris then gain, white balance, and a focus that trembles by a few cells of blur and goes toward the sharper side, all from what the chip saw a few fields ago. Sharpness is what two neighboring rows have in common, so grain does not count. When focus is lost, the lens runs from end to end once | `cam/world.blood` |
| Three chips | A prism gives each color a chip of its own, so no color has to be worked out from neighbors | `mall.wgsl` |
| Microphone | Every loudspeaker with its own delay, floor reflection, air loss, and walls in between; a reverberant field from Sabine's formula; two cardioid capsules; handling, wind, and motor noise; clipping and automatic level | `cam/mic.blood` |

A digital camcorder has another recorder and tape. Its picture reaches the bench by wire, through the stopped deck.

| Stage | What is computed | Where |
|---|---|---|
| Numbers | 720 across, 8 bits, brightness from 16 to 235 with room above. Color for every fourth place across in NTSC, for every second across and down in PAL | `web/wgsl/dv.wgsl` |
| Digital zoom, electronic steady shot | A part of the chip's picture, spread over the whole. Only as sharp as the part was | `grab` in `dv.wgsl`, `cam/world.blood` |
| Compression | DV as in SMPTE 314M, bit for bit: blocks taken whole or as two fields, weights, four classes, 16 step numbers, variable-length codes, and three passes that share the room of five macroblocks from five places | `dv.wgsl`, `web/dv.js` |
| Tape | 149 sync blocks a track, each as strong as the head's distance let it be when it was written. Too far off, and the old recording stays | `lay` in `dv.wgsl` |
| Reading | Head distance, dirt, track width, and tracking give a signal, the signal gives a chance for each bit, and lots are drawn for every byte, anew each time it plays | `readout` in `dv.wgsl` |
| Correction | Up to 4 wrong bytes in a sync block of 85, then up to 11 missing blocks in a track. A block with more than 4 is mended into something else once in 2,150: C(85,4) x 255^4 of the 256^8 checks. Under the noise nothing is read at all | `readout`, `mend` |
| What is left | A macroblock that cannot be read stays as it was in the picture before. Its four partners lose only what they had stored with it | `unpack` in `dv.wgsl` |
| Sound | 16 bits at 48 kHz, or 12 bits with growing steps at 32 kHz. Neighboring samples lie on different tracks, so a lost track leaves every fifth or sixth to be guessed | `cam/dv.blood`, `web/digital.js` |
| Screen on the camera | Rows of single-colored dots, every other row shifted, with the liquid crystal's lag | `dots` in `dv.wgsl`, `web/dv.js` |

## Numbers and their sources

| Quantity | Value | Source |
|---|---|---|
| VHS luma FM, NTSC | 3.4 MHz sync tip, 4.4 MHz white | [Sencore TT189](https://xdevs.com/doc/Sencore/Sencore_Tech_Tips/TT189p%20-%20Comparison%20Of%20VCR%20Formats.pdf) |
| Color-under | 629 kHz NTSC, 626.953 kHz PAL | Same, and a [JVC HR-S10EG manual](https://www.manualslib.com/manual/3374364/Jvc-Hr-S10eg.html?page=40) |
| Spacing loss | 54.6 d/λ dB (Wallace) | [US 7,852,581](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/7852581) |
| Gap loss | sin(kg/2)/(kg/2) (Karlqvist) | [NPTEL lecture](https://archive.nptel.ac.in/content/storage2/courses/115103038/module3/lec19/1.html), which notes that the real first null comes slightly earlier |
| SP tape speed | 33.35 mm/s | [SMPTE 32](https://pub.smpte.org/doc/st32/19980923-pub/st0032-1998_stable2004.pdf) |
| Phone bursts | One slot of eight in each 4.615 ms frame. Signaling: frames 15 to 18 of every 51, and 47 to 50 of every second 51. Speech: 25 frames of 26 | [GSM 05.02](https://www.etsi.org/deliver/etsi_gts/05/0502/05.01.00_60/gsmts_0502v050100p.pdf), clause 7 |
| One-color phosphors | P3 peaks at 602 nm and lasts about 13 ms. P11 peaks at 460 nm and lasts under 1 ms. P39 peaks at 525 nm and lasts long | [Phosphor table](https://en.wikipedia.org/wiki/Phosphor#Standard_phosphor_types). Their exact screen colors, brightness, and P39's 0.13 s tail are estimates |
| Red and green phosphor decay to 10% | about 850 µs and 35 µs | [AST phosphor table](https://www-group.slac.stanford.edu/tf/nlcta/PEP-LER/AST%20-%20Phosphors.htm). Published tables disagree, so take these as approximate |

| DV compression | Weights, classes, steps, codes, block order | [SMPTE 314M](https://pub.smpte.org/doc/st314/20050905-pub/st0314-2005_stable2013.pdf) and [ITU-R BT.1618](https://www.itu.int/dms_pubrec/itu-r/rec/bt/R-REC-BT.1618-1-201103-W!!PDF-E.pdf). Checked against ffmpeg's decoder |
| DV track | 134,975 bits, sync blocks of 90 bytes with 85 of data and mending, 41.85 Mb/s | [SMPTE 306M](https://pub.smpte.org/pub/st306/st0306-2002_stable2007.pdf), whose tape is laid out like DV's |
| DV tape | 18.81 mm/s, tracks 10 µm wide in SP and 6.7 in LP, 21.7 mm drum at 9,000 turns a minute | [Adam Wilt](https://adamwilt.com/DV-tech.html), [Wikipedia](https://en.wikipedia.org/wiki/DV_(video_format)) |
| What a dirty head looks like | Frozen bands, 10 in NTSC and 12 in PAL, then scattered blocks as it clears | [Adam Wilt](https://www.adamwilt.com/pix-defects.html), [DVRescue](https://mipops.github.io/dvrescue/sections/artifacts.html) |
| A camcorder of 2002 | 400,000 dots of the chip used, f/1.7, 10x zoom and 100x digital, screen of 123,200 dots, 3.3 W | [Sony's figures](https://www.sony.co.uk/electronics/support/camcorders-tape-camcorders/dcr-trv12e/specifications) |
| Effects | Their names and what they do | [A manual of 2001](https://www.evl.uic.edu/xevious/av/manual/SONY_DCRPC120BTUM_small.pdf) |

Not confirmed by a source I could read, and set from general knowledge: track pitch (58, 29, and 19.3 µm), the 6 degree azimuth, coating coercivity and thickness, gun and yoke geometry, how much of the mask's warming its springs take up (nine tenths), slow phosphor tails, sync timings, the levels of each interference source, and the Hi-Fi details. Everything about the camcorder and its mall is from general knowledge too: chip, lens, battery, drum, gait, and sound levels. So are DV's signal over noise, its 0.97 µm of spacing loss, how samples are spread over tracks, and the chance of 1 in 24 that a hopeless sync block is mended into something wrong. The sound model works at baseband, so the Hi-Fi carriers' own frequencies never enter it.

## Measured

Run these from the project folder. Each prints what it expected and what it got.

| Check | Result |
|---|---|
| `node tests/measure.mjs` | Color bars within 0.4% with no deck. SP luma flat past 1 MHz and gone by 3.6. Noise 38.8 dB down in SP and 30.3 in EP. Spacing loss at 0.1 and 0.3 µm within 0.6 dB of Wallace |
| `node tests/copies.mjs` | Two heads pause with a torn band and four without. Four copies in a row fall from 39.2 dB to 36.6, 35.3, 34.1, and 33.3 dB, leaving out spots hit by a dropout |
| `node tests/causes.mjs` | Takes causes away and checks that their effects go |
| `node tests/ear.mjs` | Bias, hiss, treble loss in EP, copies that keep their level and lose treble, Hi-Fi off its track, phone buzz and the rhythm of an incoming call |
| `node tests/params.mjs` | Every adjustment reaches the simulation (sound has its own checks) |
| `node tests/hands.mjs` | Knobs, plugs, magnets, sound, video files, saving, eject |
| `node tests/easy.mjs` | The plain controls, a video put on the tape, copying, pausing, typing on the toy computer, phosphor colors and fading, bars from a call |
| `node tests/save.mjs` | A saved video has every field, with picture and sound within 0.08 seconds of the original: from a tape copy shorter than the video, in PAL, and with no tape. With the deck noise off, it has none. Needs ffmpeg |
| `node tests/vfd.mjs` | The deck's display says the counter, the time, and what the deck does, in figures or in dots. Every adjustment changes its light, low mains and age dim it, and in slow motion at most two digits are lit |
| `node tests/walk.mjs` | A step lifts the head 6 cm, 1.8 steps a second, and 2.7 running. A quick swing makes the drum 300 µs late, and not at all without its inertia. Thrown, it lands, loses power, and can be picked up. Sounds change sides when you turn. All 105 of the settings that act in the simulation do something. A digital camcorder records, shows its own screen, zooms past its lens, and plays its tape at the bench. Zoomed in on things from 0.8 to 25 m away, the focus ends within 8 cells of blur. Every scenario, camcorder, and condition go together. Every line of `strange.txt` can be read and does what it says, nobody moves while in the picture, and the dream's doors lead where they should. In total darkness, infrared lifts the picture from 8 to 78 of 255 |
| `node tests/dv.mjs` | The digital recorder. ffmpeg reads what is on its tape and gets the same picture to within 1 of 255, in NTSC and PAL. A dirty head freezes every other one of ten bands. The tape is whole at 17 dB and in ruins at 12, and LP breaks up sooner. Needs ffmpeg |
| `node tests/film.mjs` | A copy of the world and its microphone goes on exactly as the first does. A walk with a filter, another camcorder, and a worn tape along the way is recorded and rendered: the camera takes the same path to the last digit, the file has a picture for each field and sound as long, and the walk goes on where it was. Needs ffmpeg |
| `node tests/rope.mjs` | Cables come to rest and stay there |
| `node tests/look_all.mjs` | Every setup's look can be exported |
| `node tests/look_compare.mjs "setup" out.png` | A picture on the simulated screen beside the same one through its exported look |
| `node tests/examples.mjs` | Exports the example looks again and runs the C++, Godot, and Blood examples. Set `GODOT` to Godot's program |
| `node make.mjs test` | Cable, servo, and hysteresis equations, phone timing, the toy computer |

## Limits

- **Tape length.** The tape lives in graphics memory, about 42 MB a second, and is lost when the page closes. The default is 40 seconds.
- **Tape noise floor.** Flux is kept in 8 bits. With every cause of noise at zero, playback still stops at about 43 dB. Real SP tape is noisier than that.
- **Broadcast signals** are complex baseband, which is equivalent inside one channel. Overload between channels is not modeled.
- **Hysteresis** on tape is scalar, along the head's travel. It is not micromagnetic.
- **Yoke fields** are fitted multipoles, not a finite-element solution. The fit leaves about 0.1 mm of misconvergence on in-line tubes and 0.9 mm on the delta gun.
- **Circuits** are solved as blocks, not transistors.
- **Interference sources** have realistic waveforms and distance laws, but their strengths are estimates. How a phone gets into a TV’s own amplifiers is one square-law gain, chosen to sound right.
- **Hi-Fi tracking** uses the video head's position, and clogging a video head also dulls Hi-Fi. Real decks have separate audio heads.
- **Four heads.** The second pair sits right beside the first, and in pause and search the deck takes whichever of the two is louder. In LP, a delay stands in for the head spacing that lines the two up.
- **Tape copies** go straight from one deck to the other, with no cable between. Both decks have the same settings and share one drum, so their wobble is the same, and each copy is 0.1 seconds shorter. The linear sound is brought back to its level at the usual bias.
- **Saved videos** show the screen straight on, at 1440 by 1080, one picture for each field. A video longer than the tape goes through in pieces, so the tape's marks come around again with each. Sound is left out past ten minutes.
- **Rendered walks** repeat what the hands did, the light meter's readings, every change of a setting, and everything strange, so the walk is the same. Noise, snow, and which damaged blocks of a digital tape are lost are drawn afresh. The things on the bench stay where they are now. The walk is recorded again over the same part of the tape.
- **The camcorder's drum.** Past 150 µs late its servo is taken to slip to the next pulse, so the picture jumps instead of losing its tracks altogether. The tape in the camera is never pulled off its track by a knock, only off the head.
- **DV's error correction** is counted, not solved: which bytes are wrong is drawn by lot, and what the code can mend is mended. Its 24-25 modulation and tracking tones are left out.
- **The digital recorder writes a frame at once,** while a real one writes its tracks a frame later. A knock therefore hits the picture of its own moment.
- **The digital tape** is as long as the bench's and is lost with the page too. MiniDV and Digital8 record the same numbers; only DV's track sizes are modeled, so the Digital8 camcorder gets what its wider tracks give, 2.1 dB, as less noise. The VHS camcorders share the bench's deck and tape: a condition that changes those is taken back when the walk ends, except for the tape's own wear. MicroMV and DVD camcorders, which used MPEG-2, are not.
- **The deck's display.** Which segments are the most worn is a guess at how such a deck is used. Its numbers (28 V, 3 V wires, 920 K) are typical ones from general knowledge, and so is the layout of both glasses. Its light does not fall on the deck around it.
- **Infrared** is one band. How much of it each paint returns is estimated from its color, its bounces use the visible colors, and it is focused like visible light.
- **Filters.** How much each scatters, how wide, and what it absorbs are estimates, not measurements of a product. The glow is kept on a grid of 192 cells across, so a star's points are never finer than half a percent of the picture, and light from outside the picture adds nothing. A polarizer acts on the first reflection only: light that was reflected before, the painted skies, and the light a window lets through carry no polarization of their own.
- **Walking** is a cycle shaped to look like a person's, on springs that are solved. No muscles are simulated.
- **The mall** keeps its light at points 20 cm to a meter apart, so small shadows are soft. Fine shade fills in what is closer than 1.2 m, but not the sharp edge of a shadow. The camera's lamp bounces once, and not in reflections. A mirror shows one reflection, and rough metal none. Walls between you and a sound dull it, but it does not bend around corners.
- **The place with no camera** still moves with the hands that hold the camera and shows what its zoom takes in. Infrared is invisible there, so night vision changes nothing. When something moves, edges are rougher for a few fields. A slow graphics card gets 960 by 720.
- **Opened TV.** Lifting a case off changes the view, not the shielding.
