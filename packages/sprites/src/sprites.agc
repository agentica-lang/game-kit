## Images with many cells of one size, and one call to draw a cell.

import {Canvas} from "pkg/micro/boards/android/canvas"
import Cells from "cells"

struct Sheet
  grid: Cells.Grid
  # The side of a cell on the screen, in dp.
  size: Float
  # With an inset of 0 and of 1. A cell of them has a side of 1 dp, so that they serve for any size.
  cells: List[Canvas.Sheet]
end

## A PNG of the assets with `columns` cells in a row, of `cell` pixels each.
## `tile_pixels` of them show one tile of the game, of `tile` dp on the screen.
def load(name: String, columns: Int, cell: Int, tile_pixels: Int, tile: Float) -> Sheet
  image = Canvas.load(name)
  grid = Cells.Grid(cell: cell, tile_pixels: tile_pixels, tile: tile)
  cells = [0, 1].map { |inset| Canvas.sheet(image, columns, cell, inset, 1.0, 0.5) }
  Sheet(grid: grid, size: Cells.side(grid), cells: cells)
end

## The same sheet for tiles of another size.
def sized(sheet: Sheet, tile: Float) -> Sheet
  grid = sheet.grid.with(tile: tile)
  sheet.with(grid: grid, size: Cells.side(grid))
end

## The cell `index`, from 0, across and then down, at a point of the screen in
## dp. The rest goes by name:
##
## - `foot`: the part of the cell above the point. The default is its middle.
## - `tint`: 0xAARRGGBB, multiplied into the image.
## - `scale`: times the size of the sheet.
## - `mirror`: right and left change places.
## - `inset`: 1 leaves out a pixel at each edge, where the next cell can show; or 0.
## - `turn`: degrees clockwise.
def draw(
  sheet: Sheet,
  index: Int,
  x: Float,
  y: Float,
  foot: Float = 0.5,
  tint: Int = 0xFFFFFFFF,
  scale: Float = 1.0,
  mirror: Bool = false,
  inset: Int = 0,
  turn: Float = 0.0,
) -> Void
  size = sheet.size * scale
  middle = Cells.middle(size, y, foot)
  Canvas.cell(sheet.cells[inset], index, x, middle, Cells.scale(size, mirror), turn, tint)
end
