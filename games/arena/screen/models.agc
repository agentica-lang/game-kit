# Written by `just model mesh arena PIECE...`: change the model, not this file.
ROBOT = [
  Part(file: "robot.mesh", from: 0, size: 10352, parent: -1, x: 0.0, y: 0.36, z: 0.0),
  Part(file: "robot.mesh", from: 10352, size: 14720, parent: 0, x: 0.0, y: 0.42, z: 0.0),
  Part(file: "robot.mesh", from: 25072, size: 6656, parent: 0, x: 0.29, y: 0.34, z: 0.0),
  Part(file: "robot.mesh", from: 31728, size: 6728, parent: 0, x: -0.29, y: 0.34, z: 0.0),
  Part(file: "robot.mesh", from: 38456, size: 3704, parent: 0, x: 0.12, y: 0.0, z: 0.0),
  Part(file: "robot.mesh", from: 42160, size: 3704, parent: 0, x: -0.12, y: 0.0, z: 0.0),
]
ROBOT_BODY = 0
ROBOT_HEAD = 1
ROBOT_ARM_LEFT = 2
ROBOT_ARM_RIGHT = 3
ROBOT_LEG_LEFT = 4
ROBOT_LEG_RIGHT = 5
DUMMY = [
  Part(file: "dummy.mesh", from: 0, size: 5912, parent: -1, x: 0.0, y: 0.0, z: 0.0),
  Part(file: "dummy.mesh", from: 5912, size: 26816, parent: 0, x: 0.0, y: 0.1, z: 0.0),
]
DUMMY_BASE = 0
DUMMY_BODY = 1
FLOOR = [Part(file: "floor.mesh", from: 0, size: 22624, parent: -1, x: 0.0, y: 0.0, z: 0.0)]
CRATE = [Part(file: "crate.mesh", from: 0, size: 12584, parent: -1, x: 0.0, y: 0.0, z: 0.0)]
DISC = [Part(file: "disc.mesh", from: 0, size: 3824, parent: -1, x: 0.0, y: 0.0, z: 0.0)]
DASH = [Part(file: "dash.mesh", from: 0, size: 752, parent: -1, x: 0.0, y: 0.0, z: 0.0)]
BOLT = [Part(file: "bolt.mesh", from: 0, size: 1664, parent: -1, x: 0.0, y: 0.0, z: 0.0)]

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
