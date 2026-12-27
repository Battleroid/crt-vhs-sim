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

Not confirmed by a source I could read, and set from general knowledge: track pitch (58, 29, and 19.3 µm), the 6 degree azimuth, coating coercivity and thickness, gun and yoke geometry, how much of the mask's warming its springs take up (nine tenths), slow phosphor tails, sync timings, the levels of each interference source, and the Hi-Fi details. The sound model works at baseband, so the Hi-Fi carriers' own frequencies never enter it.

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
| `node tests/save.mjs` | A saved video has every field, with picture and sound within 0.08 seconds of the original: from a tape copy shorter than the video, in PAL, and with no tape. Needs ffmpeg |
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
- **Opened TV.** Lifting a case off changes the view, not the shielding.
