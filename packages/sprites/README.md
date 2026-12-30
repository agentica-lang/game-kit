# sprites

`sprites` draws the cells of an image: the frames of a walk, the tiles of a map, the shots.

`load` takes the numbers of the image once: how many cells in a row, how many pixels each one, and how many of them make a tile of the game. Then `draw` is one call for a cell, with its size already right. A cell larger than a tile, such as a tall tower, keeps its scale beside the others.

The place is in dp of the screen. With a camera, ask `Camera2D.to_screen` for it.

It needs the `Canvas` of agentica-micro, so it runs in the app and not on the PC. Where a cell goes is in `cells.agc`, which needs no screen and has the tests.

## An example

A tower of a cell and a half, and a monster that walks to the left:

```text
import Sprites from "pkg/sprites/sprites"

# Cells of 192 pixels, 9 in a row; 128 pixels are a tile, of 48 dp.
towers = Sprites.load("towers.png", 9, 192, 128, 48.0)
monsters = Sprites.load("monsters.png", 14, 128, 128, 48.0)

# In each frame. The feet are at 0.68 of the cell.
Sprites.draw(towers, 3, x, y, foot: 0.68)
Sprites.draw(monsters, 16 + frame, x, y, foot: 0.68, mirror: true, tint: 0xFF8CC4FF)
```

## API

| Call | What it does |
|---|---|
| `Sprites.load(name, columns, cell, tile_pixels, tile) -> Sheet` | An image of the assets and its cells. Make it once and keep it |
| `Sprites.draw(sheet, index, x, y, ...)` | One cell at a point. By name: `foot`, `tint`, `scale`, `mirror`, `inset`, `turn` |
| `Sprites.sized(sheet, tile) -> Sheet` | The same image for tiles of another size, such as in a menu |
