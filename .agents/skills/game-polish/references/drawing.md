# Drawing it in the game

The first part is for any game, and the second one for a game seen from above at
an angle, on tiles.

## Any game

### Pixels

- A sprite that moves by parts of a pixel can show a line of the next cell. Take
  it one pixel in from the edge (`inset`), **and draw it smaller by the same
  pixels**, or it stretches. Tiles that touch keep their larger scale.
- There is no `Math.atan2`, `Math.atan` nor `Math.acos` in Agentica 0.50.1: draw a
  sprite in 8 or 16 directions, and take the nearest.
- `case` takes no constant of a module as a pattern (`CHECK-PATTERN-TYPE`): use
  `if`.

### Walk

The frame comes from the distance walked, not from the clock, and two things keep
the feet from sliding:

- The stride of the model is a constant that `build.py` writes to
  `screen/atlas.agc`.
- A foot on the ground goes back at an even speed, and a sine swing does not do
  that. Place the foot first, and find the angles of the leg from it.
  `screen/gait.agc` of `games/arena` in game-kit does it for a 3D model.

With 8 frames a foot still trembles inside of each one: more frames cost memory.

### What leaves the state

When the rules drop a thing from the state, the drawing finds it: gone from the
list, and not one of those that left the screen (a pure function, with tests). Do not
count on seeing each state.

### Effects

- Tie an effect to what happens in the game, and not to a message: the logic
  sends a state every 33 ms, in pause and after the end too.
- Compute the point where a flight ends in one place, for what flies and for what
  happens there.
- A trail needs no memory: draw the puff at earlier points of the same flight.
- A blast is one particle with its own `kind`, and its age picks the frame. One
  particle for each state is enough of a tail.
- The pool of particles has a limit. When it is full, new ones replace old ones:
  count what the busiest moment throws. The rules and an automatic player play it
  on the PC in a second, with no screen.
- Flat round sparks hide what matters: keep them few and small.

## Seen from above at an angle, on tiles

### Sprites taller than their tile

- A taller sprite gets a larger cell at the same pixels for each tile (192 for
  1.5 tiles), and its foot stays on the tile. `Sprites.load` takes the
  columns, the cell size and the pixels of a tile, and `Sprites.draw` draws from
  it (`packages/sprites`).
- Draw all that stands on the ground together, from the back to the front, by
  the foot. Inside of a row, sort by column, or a shadow falls on
  the neighbor by the order of building.
- Two with the same foot, one that falls and one that stands: the order of the
  list decides. Choose it, and test the tie.
- Then draw what must always show: marks, bars, shots. At the foot of a sprite
  they are hidden by the one in front.
- What hides also takes touches: give the part of a tile that a tall sprite
  covers to that sprite, and the rest to the tile. What a touch
  means is a pure function of `screen/touch.agc`, with tests; try both by touch too.
- Look at two tall sprites in a column and in a row, with all their marks, and at
  something that moves behind them.
- Make the margin of the test of what is on the screen as large as the tallest sprite.

### Walk down the screen

The ground is squeezed by the sine of the camera, 0.82 at 55 degrees, so the same
stride covers fewer tiles.
