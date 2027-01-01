# Using an exported look in a game

Each example is the same bat-and-ball game drawn through a look exported from the bench.

## How it works

1. Set the bench the way you like and press **Export look**. You get `crt-look.zip`.
2. Draw your game into a texture instead of the screen, 4:3, in ordinary sRGB values.
3. **Tape pass:** draw that texture into a target 768 wide and `rows` high (from `look.json`), with the tape shader.
4. **Tube pass:** draw that target to the screen with the tube shader.

Both passes take `field`, which is `floor(seconds * field_rate)`. Load the four data pictures as plain 8-bit RGBA. As sRGB, compressed, or with mipmaps they give wrong results.

The numbers of a look are built into its shaders. To change looks, load another folder.

## Looks

[looks](looks) holds four exports: `new-tape`, `rental-tape`, `far-station`, and `magnet`.

## C++ with Direct3D 11

One file, Windows only, no libraries. In `examples/cpp-d3d11`:

```
clang++ -std=c++20 -O2 main.cpp -o demo.exe
demo.exe ../looks/rental-tape
```

With Visual Studio's compiler, use `cl /std:c++20 /O2 /EHsc main.cpp /Fe:demo.exe`. For your own game, take `struct Look` and its two `pass` calls. For OpenGL, use `crt.glsl` in the same two steps; its first lines say how.

## Godot 4

Open `examples/godot` in Godot and run it. Press T to move the game on to a TV in a 3D room.

- `main.tscn` has the chain: the `Game` viewport, the `Tape` viewport, then a `ColorRect` with `crt_tube`.
- To put a look on your own TV model, give the screen's mesh `crt_screen`. Its UVs must run from 0 to 1 across the picture.
- To use another look, replace the files in `look`. In the Import tab of each data picture, keep compression lossless and set **Detect 3D > Compress To** to Disabled, or Godot compresses the picture once it is used in 3D.
- When you export the game, add `*.json` to the files to include.

## Blood and WebGPU

From the project folder, run `node serve.mjs` and open http://localhost:8787/examples/blood-webgpu/

- `game/play.blood` has the rules and gives a list of rectangles.
- `index.html` draws them into a texture.
- `look.js` is the part to copy. It needs only a WebGPU device.

`node examples/blood-webgpu/make.mjs` builds the game again after a change.

[crt-look](../README.md#use-the-look-on-videos-and-pictures) puts a look on videos and pictures instead, sound included.

## What a look keeps

It keeps sharpness, color smear, reflections, dot crawl, noise, line jitter, picture shape, convergence, purity, line width, the mask, and glow.

It is a snapshot, so it leaves out what depends on time or on the whole picture: the picture swelling when it gets bright, long phosphor trails, and rolling. The shaders make no sound. When interference is strong enough to break up the picture, the result is only a likeness.
