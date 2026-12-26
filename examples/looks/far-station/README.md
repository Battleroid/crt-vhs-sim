# A look from the tape bench

Two shader passes and four small data pictures that reproduce how the bench was set when this was exported.

| File | What it is |
|---|---|
| `crt.wgsl` / `crt.glsl` / `crt.hlsl` | Both passes, for WebGPU, OpenGL 3.3 and Direct3D 11 or later |
| `godot/` | Both passes for Godot 4, on screen (`crt_tube`) or on a TV in a 3D scene (`crt_screen`) |
| `noise.png` | Eight fields of the noise and interference |
| `lines.png` | How far each line of those fields is pushed sideways |
| `warp.png` | Where each of the three beams lands: geometry and convergence |
| `tint.png` | The color each beam makes across the screen: phosphor, purity, falloff |
| `look.json` | Every number, and the bench's settings |

## Using it

1. Draw the game to a texture, as you would show it (sRGB values, not linear).
2. **Tape pass:** draw a full-screen triangle into an RGBA8 target of about 768 x 241, reading the game.
3. **Tube pass:** draw to the screen at 1.3333 : 1, reading the target of step 2.

Both take `field` = floor(seconds x 59.94). `mask_amount` sets how strongly the shadow mask shows. Load the four pictures as plain RGBA8, never as sRGB, without mipmaps or compression.

## What is kept and what is not

Kept: sharpness, ringing, color smear, reflections, dot crawl, cross color, noise, line jitter, picture shape, convergence, purity, brightness curve, line width, mask and halation.

Not kept: anything that depends on what happened before or on the picture as a whole, such as the picture swelling with brightness, long phosphor trails, sync loss that follows the picture, and sound. A look is a snapshot, so changing settings means exporting again.

## Notes on this one

- None of the lines hold their place, so tearing is captured as noise more than as movement.
