# Art with Blender and Python

The least that a prototype needs. For detailed or animated art, read
`../../game-polish/references/art.md`.

Nothing is drawn by hand: the scripts are the source, and running them again
gives the same images.

1. **Shapes.** Skill
   [game-prototype-modeling](../../game-prototype-modeling/SKILL.md): big shapes
   and flat paint.
2. **Camera.** Orthographic, with the angle and the pixels that the docs of the
   game say, the same as for `just model look`. All sprites share it.
3. **Light.** One warm sun from the front left, and a pale sky. When the game is
   seen from above, the sun is high, so that the shadow stays inside of the cell.
4. **Render.** Cycles on the CPU, with denoising off and a clear film, takes a few
   seconds a cell and needs no more. Seen from above, a plane with
   `is_shadow_catcher` on gives the shadow on the ground; from the side there is
   none. EEVEE is faster but has no such plane.
5. **Atlas.** One PNG for each size of cell, and `screen/atlas.agc` with the number of
   the first cell of each sprite, written by the script. The game never has a
   number by hand.

One pose for each direction that the game shows is enough to try an idea, and a
left walk is the right one, mirrored in the game. Look at all the cells on one
image before using them.
