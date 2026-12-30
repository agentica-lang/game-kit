## Where a cell of an image goes on the screen. It imports no host module, so it
## has tests.

## The size of the cells of an image. A cell of `tile_pixels` pixels shows one tile
## of the game, of `tile` dp on the screen, and a larger cell shows more.
struct Grid
  cell: Int
  tile_pixels: Int
  tile: Float
end

## The side of a cell on the screen, in dp.
def side(grid: Grid) -> Float = (grid.tile * grid.cell.to_f) / grid.tile_pixels.to_f

## The middle of a cell of `size` dp, down the screen, with the part `foot` of its
## height above `y`.
def middle(size: Float, y: Float, foot: Float) -> Float = y - size * (foot - 0.5)

## The scale of a cell of `size` dp, for one of 1 dp. It is negative for a mirrored one.
def scale(size: Float, mirror: Bool) -> Float
  return -size if mirror
  size
end
