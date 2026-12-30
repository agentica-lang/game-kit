---
name: game-prototype-modeling
description: Makes or changes a simple 3D model for a game of any kind, of game-kit or of a repo that has it as a submodule, fast, with a Blender script - big shapes, flat colors, few parts and triangles, joints, and a check from the camera of the game and from all sides with `just model`. Use when the user asks for Blender or a 3D model, for the first version of a character, a vehicle, a building or an object, for a new piece also in a game that is already fun, or to check or fix the mesh of one ("modela un cofre", "haz el coche en 3D", "revisa este modelo"). Not for the circles and boxes of Canvas in a first prototype (game-prototype), nor for more detail in a model, or another shape of one that is already detailed (game-polish-modeling), nor for sprites or effects (game-polish).
compatibility: Needs Blender 4.3 to 4.5 in the PATH (tried with 4.3.2), or its path in BLENDER.
---

# Model for a prototype

A model is a Python function that builds it from simple shapes. There is no
`.blend` file: running the script again gives the same model. Here it has to be
**known at the size of the game, and quick to change**, not beautiful: a first
model often changes when the user sees it.

`just model` runs Blender for you. Do not write a `blender -b ...` line or a
loose snippet of `bpy`.

| Command | For |
|---|---|
| `just model list GAME` | the names of its pieces |
| `just model look GAME PIECE...` | a sheet of each piece, and a check of its meshes; with no name, all of them; 2 to 4 s each |
| `just model mesh GAME PIECE...` | the files for a 3D game |
| `just model atlas GAME` | the images of a 2D game, with its `art/build.py` |
| `just model icon GAME` | the icon of its app, with its `art/icon.py` |
| `just model doctor` | is Blender here, and is it a version that will do |

For `list`, `look` and `mesh`, the path of any model file, from the root of the
repo, can take the place of the game. Results go to `build/models/`.
`just model help VERB` has the options.

## 1. How does the game see the piece?

Find it in the docs of the game, or ask, before any shape: the camera, how many
pixels the piece takes on the screen, and if it is drawn as a sprite or as a
mesh. Then choose the unit (a tile, a metre, the height of the hero). Write them
once in the `docs/` of the game, with the options of `look` that show them:

| Camera | Options | What is lost | Make larger or clearer |
|---|---|---|---|
| From the side | `--down 0` | depth: the two legs, or wheels, are one | the profile; the far limb darker, or apart from the near one |
| From above at an angle | `--down 55` | height, a face that looks ahead, what is under a hat or a roof | the head and what stands up; faces turned up |
| Straight from above | `--down 90` | all height, the face, the legs | roof, shoulders and nose; a color that says where the front is |
| From a corner | `--around 315 --down 30` | the two sides at the back | a tone for each of the three faces that show |
| From behind | `--around 90 --down 15` | the face and the front | the back: lights, a pack, hair, the width |
| Free, or first person | two or three of these | nothing is always hidden, and it comes near | all sides closed and finished, more pixels |

`--pixels N` is the size of one unit on the screen, 128 if you do not say it. A
piece 1.5 units wide that is 90 pixels across has `--pixels 60`. What stands
upright shrinks to the cosine of the angle down (0.57 at 55 degrees); what lies on
the ground and runs away from the camera, to its sine. The same camera with
`--around 90` shows a piece that goes away, and with `--around 270` one that comes:
no piece has to be turned. The sheet has no perspective, and its light is not that
of the game. The numbers of the table are a start:
use those of the game.

## 2. Agree, with one sample

Ask the user what the thing is, its outline, its main color and what moves, as a
choice of 2 or 3 with one recommended. Then make **one** piece, the one that is
seen most, and show its sheet. Model the others after the user says yes to it.

## 3. How much is enough

| | Prototype | Leave for the polish |
|---|---|---|
| Parts | 1 to 10 for an object, up to 25 with many joints | rivets, straps, chips, cracks |
| Triangles | under 600 for an object, under 1,000 for a character or a vehicle | thousands |
| Color | flat paint, two or three strong ones and one accent | materials made with nodes, worn edges, glow |
| Shape | boxes, rods, cones and balls that overlap | soft bodies, shapes cut at random |
| Poses | at rest, and the one that opens it most | each frame of a movement |

**Stop** when the first picture of the sheet says what it is, it is not taken for
another piece of the game, and the check has no `FAULT`. Two rounds after the
shape is right are enough. Write what is weak as a note for the polish.

## 4. Write the function

For a new game, copy `games/arena/art/kit.py` of game-kit to the `art/` of yours: `group`,
`box`, `rod` (also a wheel or a cone), `ball` and `prism` (a flat outline: a leaf,
a blade, a sign), with a table of colors, `PAINT`. The pieces go beside it in
`models.py`, which adds its colors. [assets/chest.py](assets/chest.py) is a whole
example in one file, with a lid on its hinge.

- The model faces +x and stands on z = 0.
- It is a function of its pose, `door(opened)`, `kart(steer)`, and it returns its
  root. Then each frame is one call.
- What moves as one goes under one `group`, with its origin **on the joint**: the
  hinge, the shoulder, the axis of a wheel. Then a pose is only angles.
- Parts **overlap**. Two that only touch show a gap when one turns, and a flicker
  or black spots where their faces share a plane: 0.01 or more in or out.
- Give the parts names: the check says them.
- Few sides are enough: 6 to 12 for something round, a bevel of one segment on
  what is large, and none on what is small. No subdivision.
- A tip ends in a radius of 0.002, not in one point.

Declare each piece in `MODELS`, a name and a function that takes nothing; one pose
more is one line more. Keep the names when the art gets better.

## 5. Shape, greys, color, detail

Run `look` with the options of the game after each step, and open the sheet: the
piece from the camera of the game, its outline, its greys, and then front, one
side, back, the other side, top and bottom. The first three are for the design,
with the first and the greys over a green ground: judge a green piece by its sides.
The sides show parts that float, are not centered or go under the ground.

1. **Big shapes**, three to six. Is it known by its outline alone? What else
   could it be?
2. **Greys.** Do the parts stand apart with no color? If not, make one lighter.
3. **Color.** The accent goes in two or three small places: in more, it is the
   main color.
4. **One or two details** that say what it is, on a side that the camera sees.

- What is thinner than 3 pixels on the screen is lost: make it thicker than in
  life.
- What hangs over covers what is under it. Make it narrower, or lean it back.
- What lies flat on the back shows only from behind: tilt it up or out.
- A head or a face may turn some degrees to the camera when its body does not.
- Look at each pose from that camera too. Wheels that steer hardly show from
  behind: there, the whole body or the driver has to lean.
- Look at it beside the other pieces: two of one color and outline are one.

`FAULT` names a part and where it is: open edges, or faces that look in. The
picture hardly shows it, but a 3D game would. Fix it at its shape. The check sees
each mesh alone: not a gap between parts, nor bars made as curves. It takes a
closed hole inside of a solid for a part inside out.

## 6. Put it in the game

In a game that has its own repository, in the root, the recipes take no GAME.

- **Sprites:** `../game-prototype/references/art.md`, then `just model atlas GAME`.
  Its `build.py` has the camera of the game: the same one as here.
- **Meshes:** `just model mesh` writes `assets/PIECE.mesh` of the game, in the
  format of `Scene` of agentica-micro, and the joints in
  its `screen/models.agc`, where the pieces of before stay (delete the file
  to begin again). Each `group` is one mesh, and a constant (`KART_WHEEL`) names it.
  The game reads the file with `Store.asset`.
  - It refuses, by name, all but a color, or one for each corner from a Color
    Attribute, and a roughness for paint, meshes in
    groups, and groups with no turn: export the pose at rest, and put a lean that
    is always there on the parts. A pose, or a turned piece, is for
    `look` only: when `MODELS` has one, give `mesh` the names of the others.
  - The second row of its sheet is the piece from its bytes: compare. That sheet is
    always from 55 degrees and 128 pixels. In the game it faces +z, and y is up.
  - A piece is 1 MiB at most. A flat face has corners of its own, 28 bytes each,
    so make balls smooth. What the game will tint is white: a tint only darkens.

## Gotchas

- With no window, `render.opengl`, `loopcut_slide` and `edge_bevelweight` fail.
  Make shapes with `bmesh`, not with the tools of the editor.
- `Mesh.use_auto_smooth` is gone since 4.1: smooth faces and mark sharp edges.
