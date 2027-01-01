# CRT and VHS simulator demo

A 90 second film of the simulator, at 1920 x 1080 and 60 frames a second, put together in Bloodshot.

- **host/** runs the simulator's page in Node, without a browser, and records it one frame at a time. `shots.mjs` has the bench, `walks.mjs` the camcorder, `game.mjs` the example game, `tui.sh` and `tuicut.mjs` the screen of `crt-look`.
- **film/** puts the recordings in order (`shots.mjs`, `edit.mjs`) and adds captions, keys, and the pointer in Bloodshot (`crt_sim_demo.blood`). `finish.sh` does it all. `flash.py` looks for flashing.

The paths in the scripts are those of the machine it was made on.

See [HANDOFF.md](HANDOFF.md) for the steps and what is left.

## Made with

- Simulator: 73a9d70. `crt-look`: 02e3472. Blood 0.0.29. Bloodshot d38ad2d. Node 22 with the `webgpu` package, drawing on the processor.
- One change to the page: the first test recording is skipped when a saved state is loaded.

## Sources

- Picture and sound: the simulator, its example game, and `crt-look`.
- The video on the TV: our own blood-mesh demo.
- Key and mouse sounds: made by Bloodshot.
- Captions: Barlow SemiBold (Open Font License). Terminal: JetBrains Mono (Open Font License). Date stamp: DejaVu Sans Mono (free license).
