# CRT and VHS simulator

A VHS deck and a CRT television, simulated from the recording head to the phosphor. Nothing on the screen is painted on as an effect: snow, tracking bars, color smear, and magnet stains come out of the magnetics, the cables, and the electron beam. Every slider is a physical quantity.

The simulation is written in Blood and WebGPU, and the models were made with Bob.

![The workbench: a TV with a magnet held to its glass, a video deck with its lid off, and tools around them](docs/images/bench.jpg)

## Run

You need [Node](https://nodejs.org) 24 or later, and Chrome or Edge on a computer with a good graphics card.

```
node serve.mjs
```

Open http://localhost:8787. Add `?tape=90` for a longer tape (in seconds) or `?detail=1920` for a coarser screen on a slower card.

It opens with a few plain choices. **Show all the controls** brings up the whole bench, and it remembers which you prefer. Add `?all` to go straight there.

![The plain controls beside an amber terminal, with a cow on its screen](docs/images/simple.jpg)

## What you can do

- **Use the computer.** The terminal runs a toy Unix written in Blood. Type `help`. It has files, pipes, snake, and a cow, and `color amber` changes the phosphor. Nothing you type can touch your own computer.
- **Call the phone.** Put it by the set and you get the old *dit-di-dit, dit-di-dit, bzzzz* in the speaker and bars on the screen, a moment before it rings. The rhythm is the GSM network's own timetable.

- **Drag things.** Put a magnet on the glass, pull a plug, aim the antenna, or move the phone next to a torn cable.
- **Adjust any part.** Click it for its settings: head gap, tape coercivity, cable length, anode voltage, and about 160 more.
- **Swap the tube.** There are seven, from a 1965 delta-gun set to a studio monitor and a terminal in green, amber, white, blue, or slow-fading green.
- **Look inside.** Open the cases, pull everything apart, slow time down until the beam draws one line, or put a scope on the signal.
- **Use your own video.** Show the whole picture with bars, or crop it to fill the TV, zoom in, and choose which part to keep. A file goes on the tape by itself, sound and all, so wear, tracking, and everything else works on it.
- **Save it as a new video.** Your whole video goes through the tape, the cables, and the tube as you have set them, and comes out as an MP4 of the screen with the TV's sound. It takes longer than watching it. Use a current Chrome or Edge.
- **Copy the tape.** Each copy plays the tape into a second deck, so losses add up from copy to copy, as they did.
- **Pause it.** With two heads the still picture has a torn band. Give the deck four and it is clean.
- **Feed it.** Use test patterns, your own videos, a camera or screen, or a broadcast from the antenna, in NTSC or PAL, with sound.

| Key | Does | Key | Does |
|---|---|---|---|
| Space | Play or pause | X | Pull everything apart |
| S | Stop | D | Degauss |
| R | Record | H | Hide the panels |
| O | Open the cases | 1 to 6 | Change the view |

There are 31 ready-made setups. Here are six:

![Six TV screens showing the same sunset](docs/images/setups.jpg)

*Top: a new tape, a worn rental tape, tracking off. Bottom: reflections between tall buildings, a magnet on the glass, a 1965 set with its convergence off.*

![The deck with its lid off, showing the drum, the tape path, and the circuit board](docs/images/tape-path.jpg)

## Take a camcorder for a walk

Press **Take a camcorder for a walk** and you are in a shopping mall after closing, looking through a tape recorded a thirtieth of a second ago. Music plays from the ceiling, somewhere ahead. Some of the lamps are failing. You may not be alone.

![Four frames from the camcorder: the empty hall, the fountain court, a figure standing in the light of the camera's lamp, and the picture tearing as the camera is swung](docs/images/walk.jpg)

You have weight: each step drops into the knees, starts and stops take a stride, and running leaves you out of breath. The camera hangs from your hands on springs. Swing it and its spinning drum lags, so the lines bend. Drop it and the tape jumps off the heads and the battery contacts let go. The light meter, white balance, and focus hunt as real ones do, and the microphone turns itself up when it is quiet.

| Key | Does | Key | Does |
|---|---|---|---|
| W A S D | Walk | T | Throw it, or pick it up |
| Shift | Run | G | Drop it |
| Mouse | Look. Click first; Escape lets go | F | Lamp |
| Wheel, Q and E | Zoom | V | See the camera without the tape |
| C, Space | Crouch, jump | B | See it on the bench |
| X | Shake it | N, R | Fresh battery, repair |
| | | Tab | All its settings |

The settings cover the person, lens, chip, circuits, battery, recorder, microphone, and mall, and there are seven ready-made walks. The date in the picture uses a plain system font. To use your own, save it as `web/fonts/stamp.ttf`, which Git ignores. The picture above uses [Analog Mono](https://gleeson.itch.io/analog-mono) by Andrew Gleeson.

**Watch the tape** brings the recording back to the bench, where everything else works on it.

## Use the look in a game

Press **Export look** and you get a zip of two shader passes and four small pictures that reproduce how the bench is set. The shaders come in WGSL, GLSL, HLSL, and Godot's language.

![Top: the C++ example, and the Godot example on a TV in a room. Bottom: a test card on the simulated set and through its exported look](docs/images/export.jpg)

*Top: the C++ and Godot examples. Bottom: a magnet on the simulated set, left, and the same picture through the exported shaders, right.*

[examples](examples) has the same small game in three forms, ready to run:

- [C++ with Direct3D 11](examples/cpp-d3d11), in one file with no libraries
- [Godot 4](examples/godot), on the whole window or on a TV in a 3D room
- [Blood and WebGPU](examples/blood-webgpu), with the rules in Blood

## Build

The built files are included, so you only need this to change the simulation. Set `BLOOD` to the Blood 0.0.23 program, and `BLOOD_CC` and `BLOOD_WASM_LD` to `clang` and `wasm-ld` if they are not where `make.mjs` looks.

```
node make.mjs
```

[docs/physics.md](docs/physics.md) describes what is modeled, with sources, measurements, and limits.
