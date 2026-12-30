## What `just model mesh` writes for the two kinds of paint. It needs Blender,
## which CI does not have.

RED = [255, 0, 0, 255]

BLUE = [0, 0, 255, 255]

# The piece of paint.py in flat paint: 8 bytes, 12 vertices of 28 with the color
# in the last 4, and the indexes.
FLAT = [
  "DAAAAAwAAAAAAAAAAAAAAAAAAAAAAAAAAACAvwAAAAD/vAD/AACAPwAAAAAAAAAAAAAAAAAAgL8AAAAA/7wA/wAAAAAAAAAAAACA",
  "PwAAAAAAAIC/AAAAAP+8AP8AAAAAAAAAAAAAAAAAAIC/AAAAAAAAAAD/vAD/AAAAAAAAAAAAAIA/AACAvwAAAAAAAAAA/7wA/wAA",
  "AAAAAIA/AAAAAAAAgL8AAAAAAAAAAP+8AP8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAgL//vAD/AAAAAAAAgD8AAAAAAAAAAAAAAAAA",
  "AIC//7wA/wAAgD8AAAAAAAAAAAAAAAAAAAAAAACAv/+8AP8AAAAAAAAAAAAAgD82zRM/Ns0TPzbNEz//vAD/AACAPwAAAAAAAAAA",
  "Ns0TPzbNEz82zRM//7wA/wAAAAAAAIA/AAAAADbNEz82zRM/Ns0TP/+8AP8AAAEAAgADAAQABQAGAAcACAAJAAoACwA=",
]

struct Ran
  status: Int
  said: String
end

def test_paint_of_a_piece() -> Result[Void]
  return Test.skip("`just model doctor` finds no Blender that will do") if (try model(["doctor"])).status != 0

  bare = try model(["mesh", "tools/test/paint.py", "bare"])
  try Test.eq(bare.status, 1)
  try Test.assert(bare.said.include?("block has no color for each corner named paint"), bare.said)
  good = try model(["mesh", "tools/test/paint.py", "flat", "corners"])
  try Test.assert(good.status == 0, good.said)
  flat = Base64.decode64(FLAT.join(""))
  try Test.eq(try File.binread("build/models/flat.mesh"), flat)

  painted = [flat.take(8)]
  # The first face has one color, and the other three the other.
  for i in 0...12
    painted = painted.push(flat.drop(8 + i * 28).take(24)).push(try Bytes.from_list([RED, BLUE, BLUE, BLUE][i / 3]))
  end

  Test.eq(try File.binread("build/models/corners.mesh"), Bytes.concat(painted.push(flat.drop(8 + 12 * 28))))
end

def model(words: List[String]) -> Result[Ran]
  child = try Process.spawn_captured(System.executable(), ["tools/model/model.agc"] + words)
  output = try Process.output(child, 50000)
  ok(Ran(status: try Process.wait(child, 50000), said: output.stderr))
end
