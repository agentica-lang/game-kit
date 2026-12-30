import Cells from "../src/cells"

# Cells of 192 pixels that show a tile and a half.
GRID = Cells.Grid(cell: 192, tile_pixels: 128, tile: 40.0)

def test_a_cell_is_put_by_its_foot() -> Result[Void]
  size = Cells.side(GRID) * 2.0
  try Test.eq(size, 120.0)
  try Test.eq(Cells.middle(size, 200.0, 0.75), 170.0)
  Test.eq(Cells.middle(size, 200.0, 0.5), 200.0)
end

def test_a_mirror_keeps_its_size() -> Result[Void]
  Test.eq([Cells.scale(60.0, false), Cells.scale(60.0, true)], [60.0, -60.0])
end
