# What the screen asks of `Scene`, which only `main.agc` may import. A mesh is its
# place in the list of `figures.agc`.

struct Place
  x: Float = 0.0
  y: Float = 0.0
  z: Float = 0.0
  yaw: Float = 0.0
  pitch: Float = 0.0
  roll: Float = 0.0
  size: Float = 1.0
  tint: Int = 0xFFFFFFFF
end

struct Stage
  ready: Fn[Bool]
  camera: Fn[Eye, Void]
  # Both give the number of what they drew, for the parts that are joined to it.
  draw: Fn[Int, Place, Int]
  part: Fn[Int, Int, Place, Int]
end

# A camera that looks at a point.
struct Eye
  x: Float
  y: Float
  z: Float
  at_x: Float
  at_y: Float
  at_z: Float
  degrees: Float
end
