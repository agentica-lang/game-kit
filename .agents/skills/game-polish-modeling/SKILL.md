---
name: game-polish-modeling
description: Raises the 3D models of a game of game-kit, or of one that has it as a submodule, from simple to final quality with Blender scripts, one sample first - outline, values, a second scale of parts, materials, shade painted on the corners of a mesh - and judges each round at real size, the old one over the new one, inside a budget of memory. Use when the user wants more detail or better quality in a character, tower, vehicle, building, ground, 3D scene or app icon that is already there, or another shape of one that is already detailed, or says that two pieces look alike ("más detalle en los enemigos", "que el coche se vea mejor", "que las torres tengan calidad final", "estos dos se confunden"). Not for the first model of a new piece or the check of a mesh (game-prototype-modeling), nor for effects, sound, speed or the order of the passes of a game (game-polish).
compatibility: Needs Blender 4.3 to 4.5 in the PATH (tried with 4.3.2), ffmpeg, and a GPU for EEVEE. An integrated one is enough.
---

# Raise a model to its final quality

A good model says what it is at the size of the game, and its detail does not get
in the way. Most of what looks good up close is lost or is noise there.

The commands, the joints and the check of a mesh are in
[game-prototype-modeling](../game-prototype-modeling/SKILL.md); render, light and
atlas in [the art of game-polish](../game-polish/references/art.md). What is only
true of one game is in its `docs/`: read it before, and write there what
you learn of that game. Paths are from the folder of the game: the root of its own
repository, where the recipes take no NAME, or `games/NAME/`.

## 1. Order of the work

1. **Agree the bar.** Ask which two or three pieces of the game are done, and do
   not touch them. All the others are measured against these.
2. **One sheet of all**, twice as large, each piece on its real ground beside the
   bar. The gaps are plain there: write them as a list.
3. **A sample:** one piece of each kind (a tower, a monster, a bit of ground).
   Go on when the user likes the style, not before.
4. **By families, one PR each**, first what fills most of the screen. Two or three
   rounds for a piece, not ten.
5. Measure on the phone once, at the end of a part, all in one batch.

Keep a log while you work: what raised it, what did not show, rounds, cost.

## 2. The sheet of each round

The old row over the new one, on the real ground, at x1 and then x2. Judge at x1:
the view at x4 lies, as veins and nets look best there.

For cells of an atlas:

```sh
SHEET=assets/SHEET.png   # its cells are at X, Y and take W x H
X=0 Y=0 W=1024 H=128 GROUND=0x85C766   # the color behind them in the game
git show origin/main:$SHEET > tmp/old.png
ffmpeg -v error -y -i tmp/old.png -i $SHEET -filter_complex "
  [0]format=rgba,crop=$W:$H:$X:$Y[o];[1]format=rgba,crop=$W:$H:$X:$Y[n];[o][n]vstack,split[a][b];
  [a]drawbox=c=$GROUND:t=fill:replace=1[g];[g][b]overlay,split[one][two];
  [two]scale=iw*2:-1:flags=neighbor[big];[one]pad=iw*2:ih[small];[small][big]vstack" \
  -frames:v 1 tmp/round.png
```

- For a scene, use screenshots of both versions, with the same crop.
- What is behind decides: judge a monster on its road and beside its wall, not on
  grass. A drawing of the whole map from the cells, in numpy, takes seconds and
  shows what repeats. It saves more time than a faster render.
- After an atlas, compare its cells with the old ones by bytes: only those that
  you meant may change.
- **Keep the old one** when the new one is not clearly better at x1, also after
  much work. A simple piece with a clear outline and one color often gains nothing.

## 3. What pays, in this order

1. **Values.** One part much lighter than the rest: a pale head and hands on a
   dark body. If it melts into its ground, change the value before the shape.
2. **Outline.** Known when it is all black, with points or gaps.
3. **A second scale of parts:** a band, a wheel, toes, foam, each 3 pixels or more.
4. **Materials:** three or four that are not alike, and one accent.
5. **Fine wear.** Last, and often not at all.

- **One mass first.** Many separate pieces read as planks or bricks. Make one
  body, then cut a few large blocks and thin cracks in it. Few great rocks beat
  many small ones, and layers of uneven height beat rows of one height.
- **One spot by which it is known**, and quiet around it. Detail that breaks up
  that spot makes the piece worse: glowing veins all over a body, a net of light
  on a drop.
- **Two eyes make a creature** of a ring or a ball. It is the most gain for the
  least work: dark, with a glint, larger than in life, on a face turned a little
  to the camera.
- A light on the back or the top shows from every side; one in the chest hides
  behind an arm.
- What stands up is seen short from above: lean crystals and leaves back.
- Pairs that hang under something round read as fangs or legs: use one or many.
- **Rich where nothing happens, quiet where the game is read.** The road and the
  cells where one can build stay calm; walls and edges take the detail.
- In a scene the eye goes to one or two things. Lines of one strength on every
  wall pull it away: leave them on a few.

## 4. Look-alikes

- **In the game:** put all the outlines in black side by side. Two that share a
  base read as one: change the outline first, as detail or color does not separate
  them.
- **Of others:** name the known characters that yours could be taken for, with
  the same animal, colors and one mark. Change two of these things or more, and
  tell the user. Also in the icon, that is seen alone.

## 5. Shapes with more detail

Start from the model of the prototype and keep its joints and names. Put the new
shapes in a file beside its `kit.py`, not over it, or the simple models break.

- Four shapes give most of the detail: a box with worn edges, uneven
  corners and a tone of its own; a rock, a cube cut by some nine random
  planes and narrower at the top; a line of radius and height turned around
  an axis, from the bottom to the top, or it is inside out; and a bent bar
  through points with a radius each.
- To melt parts into a soft body, join them in one mesh,
  then a Remesh of voxels, 0.009 where a tile is 1, and a Smooth. A tip thinner than its
  voxel breaks off as a crumb, and `just model look` says `inside out`: end it in a
  larger radius. Try all the poses.
- Materials made with nodes only for sprites, and only if they show at real size.
- A pure glow has no faces. Give a crystal some light of its own and let it still
  take the sun; with too much it clips to white or yellow.
- With a smaller scale, divide the stride by it too, or the feet slide.
- Ground: all that is near a seam is the same in each tile. A patch that repeats
  has no stain of middle size. Plants grow in clumps of one kind; one on every
  tile is wallpaper. A large rock on a free cell looks like an obstacle.

## 6. Meshes: shade in the colors of the corners

`Scene` has one color for each corner, a sun and no shadows, so paint the shade in
those colors, in three steps:

- **Paint**: a color for each corner from its place and its normal, in a
  Color Attribute that the material reads. `just model mesh` exports it.
- **Marks**: cut the mesh along the edge of a spot, so that it is sharp.
- **Shade**: from each point throw some 48 rays over its normal, and
  darken it by how many hit a part that is near, and by whether something stands
  before the sun. A `BVHTree` of all the parts makes it fast. Long faces need a cut
  into shorter edges first, to carry a shadow.
- The shade needs the sun of the game and how the game turns the piece. When one of
  them changes, make the mesh again.
- What moves in another way takes no shadow of the sun, only the shade of its own
  parts.
- The true shadow is not always the good one: walls that shade each other made a
  whole canyon dark. Leave out what does not help.
- A tower on grass gets a flat dark shape at its foot, that moves with it.
- A soft creature has smooth normals; rock and walls keep flat faces.

## 7. Budgets, and what to cut first

Count before you render, and say old and new in the PR.

- **Images** take width x height x 4 bytes, whatever the PNG weighs. The limit of
  all of them is in `game-polish`. Keep the names and the sizes of the cells: then
  better art costs nothing and the game does not change.
- **Meshes** weigh by vertices, 28 bytes each, not by triangles. Corners merge
  only with the same place, normal and color: smooth normals and few bands of
  color save more than fewer faces. A piece is 1 MiB at most.
- Cut in this order: what no camera sees (backs, undersides, what is out of the
  screen in both orientations), what is far, small stones and plants, sides of
  round things. The face of the main character goes last.
- A clear image as large as the screen costs frames, also when the program has
  nothing more to do. Look at the frames a second, not only at the time to draw.

## 8. The work of Blender

- An integrated GPU is enough. A larger one gives the same cells to the eye, 2 or
  3 times faster, and that hardly matters: judging and the phone take the time.
- One Blender at a time, with `nice`, and only the pieces of this round. The first
  render of a process loads the shaders, so do all in one process.
- `just model look` after each change of shape, before you judge the beauty.

## 9. The icon of the app

- `art/icon.py` renders the two layers. Eyes, chin and accent stay in the circle of
  66 of the 108 dp, that no phone cuts; let the script stop when they do not.
- Judge it at 48 pixels, round and square, on a light and a dark screen: two eyes, a
  thick smile, one accent, a dark line around. No text.

## Gotchas

- A loop with random numbers whose range changes gives another result everywhere:
  keep the loop and drop what is out of sight.
- To cut edges until all are short may never end on long thin triangles: give a tube
  more rings.
- Refuse two materials with one name: the second got the color of the first, with
  no error.
- Work out the normals of a thin sheet before you give it a thickness, or it is
  inside out.
- Try all the directions and aims for the edge of the cell before the atlas, that
  fails only after minutes.
- A test program may leave out what you changed: `just smoke` can play with no
  scene. See in its log that it loads your piece before you trust it.
