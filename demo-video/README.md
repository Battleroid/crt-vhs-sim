# CRT and VHS simulator demo

An 88 second film of the simulator, at 1920 x 1080 and 60 frames a second, put together in [Bloodshot](https://github.com/anomalyco/bloodshot).

- **host/** runs the simulator's page in Node, without a browser, and records it one frame at a time on the graphics card. `shots.mjs` has the bench, `walks.mjs` the camcorder, `game.mjs` the example game, `tui.sh` and `tuicut.mjs` the screen of `crt-look`.
- **film/** puts the recordings in order (`shots.mjs`, `edit.mjs`), makes the song (`song.py`), and adds captions, keys, and the pointer in Bloodshot (`crt_sim_demo.blood`). `finish.sh` does it all.

See [HANDOFF.md](HANDOFF.md) for how to make it again.

## Made with

- Simulator: `web/` at 02e3472, with `page.patch`, which skips the first test recording when a saved state is loaded. `crt-look`: 02e3472.
- Blood 0.0.29. Bloodshot d38ad2d. Node 24 with the `webgpu` package.

## Sources

- Picture: the simulator, its example game, and `crt-look`.
- Song: written for the film, and made from sines and filtered noise in `film/song.py`.
- The phone in the speaker, the degauss coil, and the switch: the simulator.
- Key and mouse sounds: made by Bloodshot.
- The video on the TV: our own blood-mesh demo.
- Captions: Barlow SemiBold (Open Font License). Terminal: JetBrains Mono (Open Font License).
