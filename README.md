# CRT and VHS simulator

A VHS deck and a CRT television, simulated from the recording head to the phosphor. Nothing on the screen is painted on as an effect: snow, tracking bars, color smear, and magnet stains come out of the magnetics, the cables, and the electron beam. Every slider is a physical quantity.

The simulation is written in Blood and WebGPU, and the models were made with Bob.

[![The demo video: the bench, a magnet on the glass, the seven tubes, the deck pulled apart, and the camcorder walks](https://github.com/Battleroid/crt-vhs-sim/blob/pr-media/pr-9/demo-preview.webp?raw=true)](https://github.com/Battleroid/crt-vhs-sim/blob/pr-media/pr-9/crt-sim-demo-1080p60.mp4?raw=true)

*Demo video, 88 seconds with sound: [1080p60, 49 MB](https://github.com/Battleroid/crt-vhs-sim/blob/pr-media/pr-9/crt-sim-demo-1080p60.mp4?raw=true) or [720p, 10 MB](https://github.com/Battleroid/crt-vhs-sim/blob/pr-media/pr-9/crt-sim-demo-720p.mp4?raw=true). How it was made: [demo-video](demo-video).*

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
- **Read the deck.** Its display is a simulated vacuum fluorescent tube: hot wires, a mesh over each digit, and glowing powder. It shows the counter, the transport, and sound levels, and flashes 12:00 until you set the clock. Choose the glass with figures and signs, or a dot matrix that spells it out in words. Click it for its voltages, timing, and age. In slow motion you can watch the digits take turns.
- **Pause it.** With two heads the still picture has a torn band. Give the deck four and it is clean.
- **Feed it.** Use test patterns, your own videos, a camera or screen, or a broadcast from the antenna, in NTSC or PAL, with sound.

| Key | Does | Key | Does |
|---|---|---|---|
| Space | Play or pause | X | Pull everything apart |
| S | Stop | D | Degauss |
| R | Record | H | Hide the panels |
| O | Open the cases | 1 to 7 | Change the view |

There are 33 ready-made setups. The page opens with the cleanest: a quiet tape, a deck in perfect order, and a good cable. Here are six:

![Six TV screens showing the same sunset](docs/images/setups.jpg)

*Top: a new tape, a worn rental tape, tracking off. Bottom: reflections between tall buildings, a magnet on the glass, a 1965 set with its convergence off.*

![The deck's display with figures and as a dot matrix, in good order and after thirty years: dim, uneven, and with ghosts of the next digit](docs/images/display.jpg)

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
| Wheel, Q and E | Zoom | V, Z | Change what you watch, or see the place with no camera |
| C, Space | Crouch, jump | B | See it on the bench |
| X | Shake it | N, R | Fresh battery, repair |
| I | Night vision | H | Motor noise on or off |
| L | Fade out or in (digital) | P | Take a still (digital) |
| K | Record the walk | O | Render it |
| | | Tab | All its settings |

The settings cover the person, lens, chip, circuits, battery, recorder, microphone, and place. Three lists set them for you, in any combination:

- **Scenario:** where you are, and in what light. Six are in the mall and two in the dream.
- **Camcorder:** full-size VHS, VHS-C, a cheap VHS-C, MiniDV, MiniDV with three chips, a pocket-size MiniDV, or Digital8.
- **Condition:** in good order, a dying battery, dropped before, a greasy lens, a hot car, worn motors, or the wrong white balance. VHS adds a dirty head, a worn-out tape, and EP speed. Digital adds a dirty head, LP on an old tape, and two effects.

**Filter** screws one of eight on to the lens, and it stays there when you change the lists above. White diffusion, black diffusion, and fog make bright things glow. A star cuts four points into them. A polarizer takes reflections off the floor, and off shop windows when you turn it by 90 degrees. Neutral density holds light back, so the iris opens and less is sharp. Warming and cooling shift the colors, which automatic white balance then partly undoes.

**The place, no camera** (Z) shows what the camcorder is pointed at before any of it: no lens, chip, circuits, tape, or TV. You still walk, zoom, and light the lamp, and the recording goes on. Press Z again to go back.

**Light bounces** between everything in both places, and the camera's lamp lights up what is around its beam. To save time on a slow graphics card, switch off **Fine shade and lamp bounce** under The place.

**Reset all** puts every setting back to how the page started, on the bench and on a walk.

The date in the picture uses a plain system font. To use your own, save it as `web/fonts/stamp.ttf`, which Git ignores. The picture above uses [Analog Mono](https://gleeson.itch.io/analog-mono) by Andrew Gleeson.

**Digital camcorders** of about 2000 have another recorder inside. The picture becomes numbers, is packed five to one as DV did it, and goes on a tape in 10 tracks a frame. A signal too weak to read leaves blocks of the last picture standing. A dirty head freezes every other band.

![Four frames from digital camcorders: the camera's own screen, a frame from the tape, a dirty head, and night vision in green](docs/images/digital.jpg)

- **Watch the camera's own screen** to see its dots, its battery, its time code, and its zoom bar. None of that is recorded.
- **Zoom past the end of the lens** and digital zoom takes over.
- **Add an effect:** eight for the picture, five that remember an earlier picture, and four ways to fade.
- **Watch the tape** and the camcorder is plugged into the deck at the bench. Press Record there to copy it to VHS.

**Night vision** moves the filter that keeps infrared out of the chip aside and lights an infrared lamp. The picture is black and white, because the dyes that make colors do not stop infrared. Leaves turn white, and eyes shine. A slider adds the green that some makers put in on purpose.

**A dream** is the other place to walk: a hotel corridor that does not end until you turn around, a hall of warm shallow water, and a street of houses that stands indoors. Pick it from the scenarios, or find the door at the end of the passage behind the shops.

![The dream and night vision: a small room standing in a flooded tiled hall, an indoor street under a painted sky, a tall figure with shining eyes in the hotel corridor, and the mall in infrared](docs/images/dream.jpg)

**What strange things happen, and when,** is written in [web/strange.txt](web/strange.txt), one line each, with the words explained at the top. Edit it, save it, and take the camcorder out again. Nothing needs to be built:

```
still 9 and strange 70 for 70   -> stand behind 2.6, sound whisper behind
every 35-105                    -> sound slam near, wait 0.2, dark here 3-12
```

**Save a walk as a video.** Press K to record and K again to stop, choose what to **Watch**, and press O. The walk is done again one field at a time and saved as `walk.mp4` with its sound, so a slow graphics card drops nothing. Change **Watch** and render again to get the same walk another way. A recording is kept until the next one, or until the page closes.

**Watch the tape** brings the recording back to the bench, where everything else works on it.

**Deck noise** (Motor noise on a walk) switches off the whir and clicks of the recorder. That holds for saved videos too. On a walk, switch it off before you record: what the microphone has already picked up is on the tape.

## Use the look in a game

Press **Export look** and you get a zip of two shader passes and four small pictures that reproduce how the bench is set. The shaders come in WGSL, GLSL, HLSL, and Godot's language.

![Top: the C++ example, and the Godot example on a TV in a room. Bottom: a test card on the simulated set and through its exported look](docs/images/export.jpg)

*Top: the C++ and Godot examples. Bottom: a magnet on the simulated set, left, and the same picture through the exported shaders, right.*

[examples](examples) has the same small game in three forms, ready to run:

- [C++ with Direct3D 11](examples/cpp-d3d11), in one file with no libraries
- [Godot 4](examples/godot), on the whole window or on a TV in a 3D room
- [Blood and WebGPU](examples/blood-webgpu), with the rules in Blood

## Use the look on videos and pictures

`crt-look` renders files in an exported look from a terminal, without the page. It needs [Blood](https://github.com/anomalyco/blood) 0.0.29 and clang to build, and ffmpeg for videos. On Windows, building also needs the Visual Studio Build Tools with **Desktop development with C++**, and makes `build/crt-look.exe`.

```
node make.mjs look
build/crt-look
```

![The screen of crt-look, with a look and a video picked](docs/images/crt-look.png)

Run on its own it opens its screen, where you pick a look and files. Files can also be dropped on the window. In a script, name them:

```
crt-look crt-look.zip holiday.mp4 beach.jpg
```

That writes `holiday-crt.mp4` and `beach-crt.png` beside the originals. `crt-look --help` lists the options for the size, the place, and cropping.

- **Picture:** what the exported shaders draw, worked out on the processor, so it is the same on every computer and needs no graphics card. Videos keep their rate and length.
- **Sound:** it goes through the tape, the deck, and the TV as they were set, with **Deck noise** on or off as it was. `--no-deck-noise` leaves out the motors and clicks of the deck, and `--keep-sound` leaves the sound as it is. **Sound** on the screen picks between the three.
- **Older looks** do not say whether the tape was playing, how often it was copied, or its speed. Their sound is played from a first recording in SP, or straight from the antenna if the TV was tuned to it. Export the look again to have it right.

`node tests/look_cli.mjs` tries the built program on clips it makes.

## Build

The built files are included, so you only need this to change the simulation. It needs Blood 0.0.29 and [LLVM](https://github.com/llvm/llvm-project/releases) 16 or newer. Blood finds LLVM's `clang` and `wasm-ld` by itself. Set `BLOOD` if `blood` is not on the `PATH`. The included files were built with LLVM 23.1.8.

```
node make.mjs
```

[docs/physics.md](docs/physics.md) describes what is modeled, with sources, measurements, and limits.
