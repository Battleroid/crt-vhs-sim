# CRT simulator demo video: notes

The film is finished. These are the steps to make it again, and what was learned. All of it runs on Windows with an RTX 4090 in a few minutes.

## Rules for the film

- Real screens and real output only. Nothing mocked up.
- Short, plain captions in American English. No taglines.
- No tape hiss or deck noise in the sound. Loudness -21 LUFS.
- Under 90 seconds. No more than 3 flashes a second over a quarter of the picture.
- Only footage, sounds, and fonts we made or that are free.

## Shots, in order

One bar of the song is 100.7 frames, at 60 frames a second. Every shot is a number of bars or half bars, so the cuts fall on the beat.

| Shot | Bars | What happens |
|---|---|---|
| open | 4 | The bench, then in to the phosphor dots. Title |
| wear | 4 | Tape noise, then tracking, each with a dial |
| magnet | 3.5 | A magnet dragged over the glass, then degauss |
| phone | 2.5 | A call puts bars on the TV and a buzz in its speaker |
| tubes | 4 | Seven tubes |
| apart | 4 | Cases off, everything pulled apart |
| drum | 1.5 | The tape's way around the drum |
| display | 2 | The deck's display |
| beam | 2 | Time slows until the beam shows |
| toy | 2.5 | The toy computer |
| own, copy | 2, 2 | Our clip on the 1965 set, then copied three times |
| walk, digital, night | 3, 2, 2 | VHS-C, MiniDV, night vision |
| water, street | 1.5, 1.5 | The dream |
| game | 2 | The example game: plain, new tape, rental tape, magnet |
| tui, out | 3, 1 | `crt-look` in a terminal, and the video it made |
| off | 2.5 | The TV is switched off. Title and address |

`n` and `from` on a shot in `film/shots.mjs` cut it without recording again.

## Steps

The scripts expect these folders. One search and replace of each path moves them.

| Path | What |
|---|---|
| `A:/Projects/crt-video/` | `host/` and `film/` from here, and `sim/`, `takes/`, `quiet/`, `own/`, `snaps/`, `build/`, `tools/`, `look/` |
| `A:/Projects/crt-sim-demo/` | A checkout of this repo |
| `A:/Projects/bloodshot/` | Bloodshot at d38ad2d, the last version on Blood 0.0.29. `scripts/windows-setup.ps1` sets it up |

1. In `tools/`: `npm install webgpu@0.6.2 jsdom@31.3.0 @napi-rs/canvas@1.2.1`. Put `Barlow-SemiBold.ttf` from Google Fonts in `build/`. You also need ffmpeg, ripgrep, and Python with numpy.
2. Copy `web/` to `sim/` and apply `page.patch` there.
3. Get the three videos that are not made here from the [`pr-media` branch](https://github.com/Battleroid/crt-vhs-sim/tree/pr-media/pr-9): `clip.mp4` goes in `own/`, and `tui.mp4` and `out.mp4` in `takes/`, with the files in `takes/` here.
4. In `host/`: `node snap.mjs` saves the bench with its tape recorded.
5. `bash open.sh`, `bash tubes.sh`, then `node shots.mjs NAME` for wear, magnet, phone, apart, drum, display, beam, toy, and off. Run `node shots.mjs own` twice: the first tapes the clip and its copies.
6. `node walks.mjs mall walk`, `node walks.mjs mall digital night`, `node walks.mjs dream water street`, `node game.mjs`.
7. `QUIET=1 OUT=A:/Projects/crt-video/quiet/ node shots.mjs NAME` for phone, magnet, and off. These give the TV's own sounds with no tune and no deck noise.
8. `bash film/finish.sh` cuts, makes the song, renders, and sets the loudness.

Time only moves when a frame is asked for, so a slow or fast card gives the same film. To check it: `film/flash.py` for flashing, `film/listen.py` for the balance of the song, `film/sheet.sh` for contact sheets, `film/frames.sh` for full-size crops.

`tui.sh` recorded the terminal on Linux. It was not run again.

## Learned on the way

- **Moiré depends on `?detail=`.** 2240 is clean on most tubes and 1600 on the portable. 3840 is for the phosphor close-up only. `open.sh` and `tubes.sh` join two details.
- **Tracking hardly shows on the best tape** (-62 dB). The shot uses an ordinary one (-42 dB) and goes to 50 µm.
- **Bloodshot draws panels and triangles under the video.** Only canvas strokes and text lie over it, so `plate` in the film draws its boxes as wide strokes.
- Record `digital` at the start of a visit to the mall, not after `walk`, or the picture stays frozen.
- `night` starts to the side of the plant. Straight ahead, the walk gets stuck on it.
- `water` needs about 2 seconds before recording so that the exposure settles.
- After loading a saved state, `g.pos` has to be next to `g.ready`, or the screen is black. `host.mjs` does this.
- Bloodshot refuses sound outside -20.5 to -13.5 LUFS. `song.py` makes it -18, and `finish.sh` turns the finished film down to -21.
