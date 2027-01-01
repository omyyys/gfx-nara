# gfx-nara

A 2D graphics library written in Nara. 

The software renderer draws into in-memory canvases. The window backend communicates directly with the
X11 server over a Unix domain socket and requires neither Xlib nor XCB.

## Requirements and build

The native build targets x86-64 Linux and requires the Nara compiler, NASM
and `ld`. The following commands assume a sibling Nara checkout at `../nara`
and the repository root as the working directory.

```sh
mkdir -p build
../nara/nara -r -o build/input examples/input.nara
```

The [input example](examples/input.nara) requires a local X11 display
(e.g. `DISPLAY=:0`). The backend supports screen 0 with a 24-bit TrueColor
visual and little-endian, 32-bit pixel storage.

Offscreen rendering has no display dependency. The [circle example](examples/circle.nara)
renders an 800×600 canvas to `output.ppm` in the current working directory.

```sh
mkdir -p build
../nara/nara -r -o build/circle examples/circle.nara
```

Run `make test` from the repository root. The timing test opens a window
and requires a local X11 display.

## Window and render loop

[graphics.nara](graphics.nara) exposes the public API under `gfx::`.

```nara
include "graphics.nara"

800 600 "Follow the mouse" gfx::init let canvas
60 gfx::set_fps

while gfx::should_close ! do
    if gfx::KEY_ESCAPE gfx::key_pressed then break end

    canvas gfx::MIDNIGHT gfx::Canvas.clear
    canvas gfx::mouse_x gfx::mouse_y 30 gfx::CORAL gfx::Canvas.circle

    gfx::present
end

gfx::close
```

`gfx::init` opens a single window and returns its canvas. Each iteration
starts with `gfx::should_close`, which processes pending X11 events and
updates input state. `gfx::present` transfers the full framebuffer to X11
and enforces the configured frame rate.

`gfx::delta_time` returns the previous frame duration in seconds, including
any frame delay. `0 gfx::set_fps` disables the frame limiter.

## API overview

Drawing functions take the destination canvas as their first argument and
clip output to its bounds. Pixel coordinates are relative to the top-left
corner, with positive X to the right and positive Y downward.

| API | Purpose |
| --- | --- |
| [Primitives](src/draw.nara) | Pixels, lines, filled and outlined rectangles, triangles, circles and ellipses, and horizontal and vertical rectangle gradients. |
| [Colour](examples/alpha.nara) | Named colours, `0xRRGGBB` literals, interpolation and alpha blending. `gfx::alpha` takes a colour and an opacity from 0 to 255. |
| [Text](examples/text.nara) | 8×8 bitmap font, printable ASCII, multiline layout, integer scaling and text width measurement. |
| [Images](examples/image.nara) | P3 and P6 PPM decoding, P6 encoding and canvas blitting with optional opacity. |
| [Sprites](examples/sprites.nara) | Source regions, sprite sheet indexing, nearest-neighbour scaling, horizontal and vertical flipping, and opacity. |
| [Camera](examples/camera.nara) | Panning, zooming and conversion between world and screen coordinates. |
| [Input](examples/input.nara) | Keyboard and mouse button states, press and release events, pointer coordinates and scroll wheel deltas. |
| [Geometry](examples/collision.nara) | 2D vector arithmetic, point containment, rectangle intersection and collision tests for circles and rectangles. |

## Canvas storage and ownership

`Canvas.pixels` points to a row-major array of `uint32` pixels in
`0x00RRGGBB` format. An optional byte buffer stores per-pixel opacity.
Clearing a canvas with `gfx::TRANSPARENT` initialises a transparent layer.

- `gfx::close` releases the window and its canvas.
- The caller owns canvases returned by `gfx::Canvas.new` and
  `gfx::Canvas.load_ppm` and releases them with `gfx::Canvas.free`.
  `gfx::Canvas.load_ppm` returns `NULL` on failure.
- A sprite references its source canvas. The canvas must remain valid
  for the lifetime of the sprite.
