# Detailed and animated art

How to make a simple model, and look at it before its atlas, is the skill
[game-prototype-modeling](../../game-prototype-modeling/SKILL.md); how to give it its final quality,
[game-polish-modeling](../../game-polish-modeling/SKILL.md). The small recipe (camera, atlas, one
script as the source) is in `../../game-prototype/references/art.md`. This is
what a detailed look adds to the `art/build.py` of the game, the script with its
light, render, checks and atlases. `just model atlas NAME` runs it, and it must
give the same bytes on the same machine.

## Movement and light

- Movement does more than materials. Use whole turns of `phase` in a walk or a
  flame, so that the last frame joins the first. Exaggerate: a hop, a roll and a
  twist of the body.
- Big empty light clips to white in the Standard view: keep the strength of a
  glow near 1, and darken it to its edge.
- Look from every direction early. A thin part that points at the camera is
  gone, and one that sticks out can leave its cell.

A warm sun comes from the front left and a cold one, with no shadow, from
behind. Seen from above, a high sun keeps the shadow inside of the cell; seen from
the side there may be no shadow on the ground, and then `MIN_SHADOW` below is 0.

## Engines

| | EEVEE (`BLENDER_EEVEE_NEXT`) | Cycles, 40 samples |
|---|---|---|
| Time of a cell | 0.6 s; the first one ever about 25 s | 1 to 4 s, 8 s with a flame |
| Needs | the GPU, no window | the CPU |
| Shadow on a clear ground | a plane with a material that is black where the light is low and clear where it is full: Diffuse, Shader to RGB, Map Range, and a mix of Transparent and black Emission, with `surface_render_method = "BLENDED"` | `is_shadow_catcher` on a plane with no material |
| Gas in closed shapes (flames) | a blur | good |
| Worn edges (Bevel node) | nothing | yes |

- The two shadows do not mix: that material is black in Cycles, and a black catcher
  catches nothing. All that Cycles drew lost its shadow, with no error.
- Render all the cells in one Blender process, or the shaders load each time.
- Debian's Blender 4.3.2 has no denoiser: `Failed to denoise, build has no
  OpenImageDenoise support`. Use more samples, or blur the shadow alone.
- `build.py` puts its own folder in `sys.path` before it imports a module from
  beside it: Blender does not.
- One Blender at a time: it takes up to 1 GB of memory.

After a change of engine or of light, render the same piece both ways and
compare every part: shape, light, shadow and edge.

## Checks that stop the script

Write a function that stops when a sprite is cut by its cell (alpha over 0.1
at the edge) or has lost its shadow (fewer dark, half clear pixels than a limit, `MIN_SHADOW`).
Pass every new sprite through it. Measure your smallest true shadow before choosing the
limit.

## Memory

An image takes width x height x 4 bytes, whatever the PNG weighs, and all of
them together at most 17 MiB, with sides up to 2048.

- 8 frames of 128 pixels are 0.5 MiB; of 192 pixels, 1.1 MiB.
- Render only the directions that the game shows; a left walk is the right one,
  mirrored.
- One version for each color costs memory and saves a draw. The other way is two
  layers: the body, and a pale light with holes for it (the body in a Holdout
  material, that works in EEVEE) that takes the `tint`. That is one draw more, which nobody has
  timed; it is a good choice for what lasts a moment.
- A row of the atlas that is not full costs as much as a full one: 18 cells took
  two rows of 16, and 16 took one.

Count before you render, and say the total in the PR.

## Look at it

The atlas on the color of the background, twice as large. Each row holds frames of
one model, so this is the sheet of all its directions:

```sh
GROUND=0x85C766   # the color behind it in the game
ffmpeg -y -i assets/SHEET.png -filter_complex \
  "split[a][b];[a]drawbox=c=$GROUND:t=fill:replace=1[c];[c][b]overlay,scale=iw*2:-1:flags=neighbor" \
  -frames:v 1 sheet.png
```

The clip to agree on shows today and new side by side, with the same shots at
the same times, on the real background and among the real sprites, enlarged twice.
Draw it
in numpy from the cells, with the numbers of `screen/`, into a pipe of
`ffmpeg`: some 200 lines, and most of the work of a sample. 8 seconds at 60
frames took 70 seconds. Say that it is not the game.

A clip of one walk alone (8 cells, from the corner at 0, 0):

```sh
CELL=128 GROUND=0x85C766
ffmpeg -y -f lavfi -i color=$GROUND:s=640x$CELL:r=16 -loop 1 -r 16 \
  -i assets/SHEET.png -filter_complex \
  "[1]crop=$CELL:$CELL:'$CELL*mod(n,8)':0[w];[0][w]overlay='mod(n*4,640)-$CELL/2':0,scale=iw*2:-1:flags=neighbor,format=yuv420p" \
  -t 6 walk.mp4
```
