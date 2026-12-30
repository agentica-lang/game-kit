## Pieces for `Scene` of agentica-micro: a check of the bytes of each part, the
## file of each piece, and the code with the joints of all.

import Binary from "std/binary"

# The most that `Scene.mesh` takes.
MOST_VERTICES = 65536

MOST_INDEXES = 196608

HEAD = 8

VERTEX = 28

## The most that `Store.asset` reads: a piece is one file.
MOST_BYTES = 1048576

## The pixels of the picture that may change, as two pictures of one piece can
## differ in one at an edge. The smallest part that is seen has more.
MOST_OFF = 8

## `off` is how many pixels of the picture of the piece are not the same when it is
## drawn from its bytes.
struct Piece
  name: String
  parts: List[Part]
  off: Int
  sheet: String
end

## `at` is the joint, from the one of its parent, and `data` is Base64.
struct Part
  name: String
  parent: Int
  at: List[Float]
  data: String
end

struct Counts
  vertices: Int
  triangles: Int
end

struct Point
  x: Float
  y: Float
  z: Float
end

## What is wrong in a piece, and none for one that is good.
def failures(piece: Piece) -> List[String]
  wrong: List[String] = []
  for part in piece.parts
    case check(Base64.decode64(part.data))
      ok(_) -> nil
      error(e) -> wrong = wrong.push("#{piece.name}: #{part.name} #{e.message}")
    end
  end

  size = bytes(piece).length
  if size > MOST_BYTES
    wrong = wrong.push("#{piece.name}: its file has #{size} bytes, more than #{MOST_BYTES}: a game cannot read it")
  end

  if piece.off > MOST_OFF
    wrong = wrong.push("#{piece.name}: #{piece.off} pixels are not the same from its bytes: see #{piece.sheet}")
  end

  wrong
end

## The counts of a mesh that `Scene.mesh` takes, with its faces out.
def check(data: Bytes) -> Result[Counts]
  vertices = (try Binary.read_u32_le(data, 0)).to_i
  indexes = (try Binary.read_u32_le(data, 4)).to_i
  return error("has #{vertices} vertices, not 3 to #{MOST_VERTICES}") if vertices < 3 or vertices > MOST_VERTICES
  if indexes < 3 or indexes > MOST_INDEXES or indexes % 3 != 0
    return error("has #{indexes} indexes, not three for each triangle, up to #{MOST_INDEXES}")
  end

  size = HEAD + vertices * VERTEX + indexes * 2
  return error("has #{data.length} bytes, not #{size}") if data.length != size

  places: List[Point] = []
  normals: List[Point] = []
  for i in 0...vertices
    at = HEAD + i * VERTEX
    normal = try point(data, at + 12)
    return error("has a normal with no length") if dot(normal, normal) < 0.5
    return error("has a color that is not solid") if data[at + 27] != 255

    places = places.push(try point(data, at))
    normals = normals.push(normal)
  end

  volume = 0.0
  for i in 0...(indexes / 3)
    corners: List[Int] = []
    for k in 0...3
      index = (try Binary.read_u16_le(data, HEAD + vertices * VERTEX + (i * 3 + k) * 2)).to_i
      return error("has the index #{index}, past its #{vertices} vertices") if index >= vertices
      corners = corners.push(index)
    end

    a = places[corners[0]]
    face = cross(less(places[corners[1]], a), less(places[corners[2]], a))
    if corners.any? { |corner| dot(face, normals[corner]) < 0.0 - FLAT }
      return error("has a face that looks away from its normal")
    end

    volume = volume + dot(a, face)
  end

  return error("is inside out") if volume <= 0.0

  ok(Counts(vertices: vertices, triangles: indexes / 3))
end

## The file of a piece: the mesh of each part, one after another.
def bytes(piece: Piece) -> Bytes = Bytes.concat(piece.parts.map { |part| Base64.decode64(part.data) })

## The `.agc` file with the joints of these pieces, and of the others that `before`,
## the file that was there, has. An error when two parts have one name in it.
def source(where: String, before: String, pieces: List[Piece]) -> Result[String]
  blocks = blocks_of(before)
  for piece in pieces
    blocks = blocks.put(piece.name.upcase, ([parts_text(piece)] + index_lines(piece)).join("\n"))
  end

  code = blocks.values.join("\n")
  names = code.split("\n").select { |line| constant?(line) }.map { |line| line.split(" = ")[0] }
  for name in names
    return error("two parts are #{name}: give one of them another name") if names.count { |one| one == name } > 1
  end

  words = ["just model mesh", where, "PIECE..."].select { |word| not word.empty? }.join(" ")
  ok("# Written by `#{words}`: change the model, not this file.\n#{code}\n\n#{PART}")
end

private

# A face with almost no area has no side.
FLAT = 0.0000001

PART = <<~TEXT
  # What moves as one. Its joint is at `x`, `y`, `z` from the one of its parent, a
  # place in the same list or -1. Its mesh is `size` bytes of the asset `file`.
  struct Part
    file: String
    from: Int
    size: Int
    parent: Int
    x: Float
    y: Float
    z: Float
  end
TEXT

def point(data: Bytes, at: Int) -> Result[Point]
  x = (try Binary.read_f32_le(data, at)).to_f
  y = (try Binary.read_f32_le(data, at + 4)).to_f
  z = (try Binary.read_f32_le(data, at + 8)).to_f
  return error("has a number that is not finite") if not (x - x + y - y + z - z == 0.0)

  ok(Point(x: x, y: y, z: z))
end

def less(a: Point, b: Point) -> Point = Point(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z)

def dot(a: Point, b: Point) -> Float = a.x * b.x + a.y * b.y + a.z * b.z

def cross(a: Point, b: Point) -> Point
  Point(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x)
end

def constant?(line: String) -> Bool = not line.start_with?(" ") and line.include?(" = ")

# The constants of each piece in a file of `source`, by the name of its list. They
# end at the struct, and what is before the first list is of no piece.
def blocks_of(text: String) -> Map[String, String]
  blocks: Map[String, String] = {}
  piece = ""
  for line in text.split("\n")
    break if line.start_with?("struct ")
    next if line == "" or line.start_with?("#")

    if constant?(line) and line.include?(" = [")
      piece = line.split(" = ")[0]
      blocks = blocks.put(piece, line)
    elsif piece != ""
      blocks = blocks.put(piece, "#{blocks[piece]}\n#{line}")
    end
  end

  blocks
end

def parts_text(piece: Piece) -> String
  from = 0
  lines: List[String] = []
  for part in piece.parts
    size = Base64.decode64(part.data).length
    place = "parent: #{part.parent}, x: #{part.at[0]}, y: #{part.at[1]}, z: #{part.at[2]}"
    lines = lines.push("  Part(file: \"#{piece.name}.mesh\", from: #{from}, size: #{size}, #{place}),")
    from = from + size
  end

  "#{piece.name.upcase} = [\n#{lines.join("\n")}\n]"
end

# The place of each part in the list, by its name. A piece of one part needs none.
def index_lines(piece: Piece) -> List[String]
  return [] if piece.parts.size == 1

  (0...piece.parts.size).map { |i| "#{piece.name.upcase}_#{piece.parts[i].name.upcase} = #{i}" }
end
