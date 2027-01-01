# CRT simulator demo video: handoff

A 90 second film of the simulator, 1920 x 1080 at 60 frames a second, made with Bloodshot. It was started on a cloud machine without a graphics card, where a frame took 2 to 3 seconds. This folder has what is needed to record it again on a real card and finish it.

What Casey asked for: a 90 second demo made with Bloodshot, with a snippet of the `crt-look` screen. The last demo video was first "a bit too loud". Nobody asked for the film to go in this repo.

## Rules for the film

- Real screens and real output only. Nothing mocked up.
- Short, plain captions in American English. No taglines. Captions stay outside the tape effect.
- Sound is the simulator's own, plus key and mouse sounds from Bloodshot. Aim for -21 LUFS.
- 90.0 s or a little less. No more than 3 flashes a second over a quarter of the picture (`film/flash.py film.mp4`).
- Only footage, sounds, and fonts we made or that are free.

## Shots, in order

60 frames a second. One bar of the simulator's tune is 100.7 frames, and the bench shots start and end on bars or half bars.

| # | Shot | Frames | What happens | On the cloud machine |
|---|---|---|---|---|
| 1 | open | 403 | The bench, then in to the phosphor dots. Title | Looked at in small tests only; the final close-up distance was not |
| 2 | wear | 403 | Tape noise, then tracking, each with a dial | Small test |
| 3 | magnet | 352 | A magnet dragged over the glass, then degauss | Small test, then reframed so that the magnet is in view |
| 4 | phone | 252 | A call comes in and puts bars and buzz on the TV | Recorded in full, good |
| 5 | tubes | 400 | Seven tubes, half a bar each, the last a full bar | Small test |
| 6 | apart | 403 | Cases off, everything pulled apart | Small test, framing moved a little since |
| 7 | drum | 151 | The tape's way round the drum | Small test, shortened since |
| 8 | display | 201 | The deck's display | Small test |
| 9 | beam | 201 | Time slows until the beam shows | Recorded in full, good |
| 10 | toy | 302 | The toy computer: `color amber`, then `cowsay` | Text checked, picture not seen |
| 11 | own | 210 | Our clip on the 1965 set | Recorded in full, not looked at |
| 12 | copy | 190 | The same, copied three times | Small test, good |
| 13 | walk | 330 | VHS-C walk in the mall | Recorded in full, good |
| 14 | digital | 210 | MiniDV, seen on the camera's screen | Recorded in full, good |
| 15 | night | 210 | Night vision | Recorded in full, good |
| 16 | water | 140 | The dream, flooded room | Recorded in full, good |
| 17 | street | 150 | The dream, street | Recorded in full, good |
| 18 | game | 212 | The example game: plain, new tape, rental tape, magnet | Small test at other lengths |
| 19 | tui | 337 | `crt-look` in a terminal | Done, in `takes/` |
| 20 | out | 112 | The video it made | Done, in `takes/` |
| 21 | off | 302 | The TV is switched off. Title and address | Small test, good |

That is 5,471 frames, 91.2 s. **At least 71 frames have to go.** Half a bar off `off` and half a bar off `toy` would do it. `n` and `from` on a shot in `film/shots.mjs` cut it without recording again.

## What is here

- `host/` records the shots. `shots.mjs` the bench, `walks.mjs` the camcorder, `game.mjs` the game, `tui.sh` and `tuicut.mjs` the terminal. `host.mjs` runs the page in Node with no browser, and `take.mjs` moves the camera and the pointer and writes `name.mp4`, `name.wav`, and `name.json`.
- `film/` joins them. `shots.mjs` has the order and captions, `edit.mjs` cuts picture and sound, `crt_sim_demo.blood` is the Bloodshot film, `finish.sh` runs it all and sets the loudness.
- `takes/` has the finished terminal shots. `tui.json` has the key times by frame, and `tui-keys.txt` in milliseconds. The film borrows the tune from `open` for the sound of `tui`, and `out.wav` is the sound of `out`.
- `own/clip.mp4` is the clip on the TV: 4.3 s, 960 x 540, cut from our own blood-mesh demo.
- `page.patch` is the only change to the page that recording needs: `git apply demo-video/page.patch` on a copy of the repo. It lets a saved state skip the first test recording. It applies to main at 02e3472.

The other finished recordings (walk, digital, night, water, street, phone, beam, own) are not here. They are about 320 MB and quick to make again on a graphics card.

## Versions

- Simulator recorded: 73a9d70. Main is at 02e3472, with the same picture. `crt-look`: 02e3472.
- Blood 0.0.29. Bloodshot d38ad2d.
- Node 22.24, npm `webgpu` 0.6.2, `jsdom` 31.3.0, `@napi-rs/canvas` 1.2.1. ffmpeg.
- Fonts: Barlow SemiBold for captions and JetBrains Mono in the terminal, both Open Font License. Get `Barlow-SemiBold.ttf` from Google Fonts and put it in `build/`.

## Linux paths and tools to change

- Everything is under `/home/claude/video/`: `sim/` (the page, a copy of `web/` with the patch), `host/`, `film/`, `takes/`, `own/`, `snaps/`, `build/`. One search and replace of that prefix covers most of it.
- `/home/claude/tools/` is where the npm packages are (`host.mjs`, `game.mjs`).
- `/home/claude/battleroid/crt-vhs-sim/examples/` is this repo's `examples/` (`game.mjs`). `/home/claude/battleroid/bloodshot` is Bloodshot (`finish.sh`).
- `import` with a drive letter needs a `file:///` address in Node on Windows. That is the `Mall` import in `light.mjs`, the `Walk` import in `walks.mjs`, and the `Look` import in `game.mjs`. `host.mjs` already does this.
- `env.sh`: the Vulkan layer in it only raises a limit of the software driver. A real card does not need it, so leave it out.
- `.sh` files, `rg`, and `python3` (`finish.sh`, `flash.py` with numpy). `tui.sh` needs Xvfb, alacritty, and xdotool, but its shots are done.

## Recording on a real card

In Node, which is how the scripts work now. This has not been tried on Windows:

1. `npm install webgpu jsdom @napi-rs/canvas` in the tools folder. `webgpu` draws with the real card through D3D12 or Vulkan.
2. Copy `web/` to `sim/` and apply the patch there.
3. `node snap.mjs` saves the bench with its tape recorded. The other shots load it.
4. `node shots.mjs open`, and so on for each bench shot. Run `node shots.mjs own` twice: the first run tapes the clip and its copies, the second records `own` and `copy`.
5. `node walks.mjs mall walk`, `node walks.mjs mall digital night`, `node walks.mjs dream water street`, `node game.mjs`.
6. `film/finish.sh`.

Time only moves when a frame is asked for, so a slow or fast card gives the same film. `STRIDE=30 OUT=some/folder/` gives a quick look at a shot, one frame in 30.

In a browser the same page runs from `node` or any static server with `?all&tape=10`, but the scripts would need another way to step time and read frames back.

## Learned on the way

- `?detail=` at 1920 and 2560 gives moiré on the consumer tube. 2240 is clean. The phosphor close-up uses 3840.
- Record `digital` at the start of a visit to the mall, not after `walk`. After `walk` the camera changes too late and the picture stays frozen.
- `night` starts to the side of the plant (`put(1.3, 30, 180)`). Straight ahead, the walk gets stuck on it.
- `water` needs about 2 seconds before recording so that the exposure settles.
- After loading a saved state, `g.pos` has to be next to `g.ready`, or the deck stands still and the screen is black. `host.mjs` does this.
- The light in the walks wants about 30 passes (`SETTLE`).
- Bloodshot refuses sound outside -20.5 to -13.5 LUFS. `edit.mjs` makes it -18, and `finish.sh` turns the finished film down to -21.
- Two shots at once were no faster on the cloud machine.
- No bugs in the simulator to report.

## Left to do

1. Record the shots, and look at each one in motion.
2. Cut to 90 s, render, and check captions, flashing (`film/flash.py`), length, and loudness. Phone and beam passed the flash check.
3. Listen to it. Nobody has heard any of it yet.
4. Give Casey the video. Ask before putting it in the repo.
5. Stop every process that was started.
