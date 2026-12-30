## The check of `just model mesh` and the code that it writes, with no Blender.

import Binary from "std/binary"
import Mesh from "../model/mesh"

# A solid with four faces, which all look out.
CORNERS = [[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]

FACES = [0, 2, 1, 0, 1, 3, 0, 3, 2, 1, 2, 3]

struct Row
  data: Bytes
  said: String
end

def test_check_of_a_mesh() -> Result[Void]
  good = mesh(CORNERS, 1.0, 255, FACES)
  try Test.eq(try Mesh.check(good), Mesh.Counts(vertices: 4, triangles: 4))
  rows = [
    Row(data: Bytes.concat([]), said: "is outside"),
    Row(data: mesh(CORNERS.take(2), 1.0, 255, FACES), said: "has 2 vertices"),
    Row(data: mesh(CORNERS, 1.0, 255, FACES.take(4)), said: "has 4 indexes"),
    Row(data: good.take(good.length - 1), said: "bytes, not"),
    Row(data: mesh(CORNERS, 0.0, 255, FACES), said: "a normal with no length"),
    Row(data: mesh(CORNERS, 1.0, 128, FACES), said: "not solid"),
    Row(data: mesh(CORNERS, 1.0, 255, FACES.take(9) + [1, 2, 4]), said: "the index 4"),
    Row(data: mesh(CORNERS, 1.0, 255, FACES.reverse), said: "looks away"),
    Row(data: mesh(CORNERS, -1.0, 255, FACES.reverse), said: "inside out"),
    Row(data: mesh(CORNERS.map(->(at) { [at[0], at[1], 1.0e300] }), 1.0, 255, FACES), said: "not finite"),
  ]

  for row in rows
    case Mesh.check(row.data)
      ok(_) -> try Test.assert(false, "good, and not: #{row.said}")
      error(e) -> try Test.assert(e.message.include?(row.said), "#{e.message}, and not: #{row.said}")
    end
  end

  ok()
end

def test_pieces_become_files() -> Result[Void]
  data = Base64.strict_encode64(mesh(CORNERS, 1.0, 255, FACES))
  body = Mesh.Part(name: "body", parent: -1, at: [0.0, 0.5, 0.0], data: data)
  piece = Mesh.Piece(name: "robot", parts: [body, body.with(name: "arm", parent: 0)], off: 0, sheet: "robot.png")
  try Test.eq(Mesh.failures(piece), [])
  try Test.eq(Mesh.failures(piece.with(off: 9)).size, 1)
  try Test.eq(Mesh.failures(piece.with(parts: [body.with(data: "AAAA")])).size, 1)

  try Test.eq(Mesh.bytes(piece).drop(144), mesh(CORNERS, 1.0, 255, FACES))
  text = try Mesh.source("g", "", [piece])
  for line in [
    "# Written by `just model mesh g PIECE...`", "ROBOT = [", "ROBOT_ARM = 1", "from: 144, size: 144, parent: 0",
  ]
    try Test.assert(text.include?(line), "no #{line} in #{text}")
  end

  ok()
end

def test_a_piece_that_no_game_can_read() -> Result[Void]
  half = 524288
  for more in [0, 1]
    # A text is no mesh, and that is said too.
    parts = [half, half + more].map do |size|
      Mesh.Part(name: "body", parent: -1, at: [0.0, 0.0, 0.0], data: Base64.strict_encode64(("a" * size).bytes))
    end

    piece = Mesh.Piece(name: "robot", parts: parts, off: 0, sheet: "")
    large = Mesh.failures(piece).select { |said| said.start_with?("robot: its file has 1048577 bytes") }
    try Test.eq(large.size, more)
  end

  ok()
end

def test_the_other_pieces_stay() -> Result[Void]
  data = Base64.strict_encode64(mesh(CORNERS, 1.0, 255, FACES))
  body = Mesh.Part(name: "body", parent: -1, at: [0.0, 0.5, 0.0], data: data)
  robot = Mesh.Piece(name: "robot", parts: [body, body.with(name: "arm", parent: 0)], off: 0, sheet: "")
  crate = Mesh.Piece(name: "crate", parts: [body], off: 0, sheet: "")
  alone = try Mesh.source("", "", [robot])
  try Test.assert(alone.start_with?("# Written by `just model mesh PIECE...`"), alone)
  both = try Mesh.source("g", "", [robot, crate])
  try Test.eq(try Mesh.source("g", both, [robot]), both)
  try Test.eq(try Mesh.source("g", try Mesh.source("g", "", [robot]), [crate]), both)

  # As `agentica fmt` leaves it, a list can take several lines.
  lines = "# Note\nCRATE = [\n  Part(\n    from: 0,\n  ),\n]\nCRATE_LID = 1\n\nstruct Part\nend\n"
  kept = try Mesh.source("g", lines, [robot])
  try Test.assert(kept.include?("CRATE = [\n  Part(\n    from: 0,\n  ),\n]\nCRATE_LID = 1\nROBOT = ["), kept)

  # Changed by hand: a line before the first list, and empty lines.
  edited = "\nSTRAY = 1\n)\n\nCRATE = []\n\nCRATE_LID = 1\n\nDISC = []\n\nstruct Part\n  x = [\nend\n"
  kept = try Mesh.source("g", edited, [robot])
  try Test.assert(kept.include?("file.\nCRATE = []\nCRATE_LID = 1\nDISC = []\nROBOT = ["), kept)

  # `ROBOT_ARM` would be the arm of the robot and another piece.
  Test.error?(Mesh.source("g", both, [crate.with(name: "robot_arm")]))
end

private

# The normals look away from the middle of the solid, or to it when `way` is -1.0.
def mesh(corners: List[List[Float]], way: Float, alpha: Int, faces: List[Int]) -> Bytes
  vertices = corners.map do |at|
    normal = at.map { |side| (side - 0.25) * way * 4.0 }
    numbers = (at + normal).map(->(n) { Binary.write_f32_le(n.to_float32) })
    Bytes.concat(numbers.push(Bytes.from_list([10, 20, 30, alpha]).unwrap!))
  end

  head = [corners.size, faces.size].map(->(n) { Binary.write_u32_le(n.to_uint32!) })
  Bytes.concat(head + vertices + faces.map(->(i) { Binary.write_u16_le(i.to_uint16!) }))
end
