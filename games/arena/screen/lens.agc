# The camera of the game, and where it shows a point of the ground. It imports no
# host module, so it has tests.
import Field from "../core/field"
import {Point} from "../core/field"
import {Eye} from "stage"

# Few degrees from far away: what stands near an edge leans less.
DEGREES = 28.0
# How far down it looks: 55 degrees, as its sine and cosine.
DOWN = 0.819152
AHEAD = 0.573576
# How much of the arena is seen, at least, up and across.
HIGH = 8.0
ACROSS = 9.0
# It shows so much out of the wall.
EDGE = 1.2
# The half of its view at a distance of 1.
TAN = 0.249328

struct Dot
  x: Float
  y: Float
end

# The camera over the robot that stays in the arena, for a screen of this size.
def over(at: Point, w: Float, h: Float) -> Eye
  high = [HIGH, (ACROSS * h) / w].max.unwrap!
  far = high / 2.0 / TAN
  x = kept(at.x, Field.WIDE / 2.0 + EDGE, (high * w) / h / 2.0)
  z = kept(at.z, Field.DEEP / 2.0 + EDGE, high / DOWN / 2.0)
  Eye(x: x, y: far * DOWN, z: z + far * AHEAD, at_x: x, at_y: 0.0, at_z: z, degrees: DEGREES)
end

# The point of the screen, in dp, for a point of the arena.
def seen(eye: Eye, w: Float, h: Float, at: Point, y: Float) -> Dot
  up = y - eye.y
  back = at.z - eye.z
  deep = -up * DOWN - back * AHEAD
  scale = h / 2.0 / TAN / deep
  Dot(x: w / 2.0 + (at.x - eye.x) * scale, y: h / 2.0 - (up * AHEAD - back * DOWN) * scale)
end

# The way on the ground that goes this way on the screen, where the depth looks
# shorter.
def way(dx: Float, dy: Float) -> Point = Point(x: dx, z: dy / DOWN)

# The same way with a length of `strength`.
def pull(dx: Float, dy: Float, strength: Float) -> Point
  here = Point(x: 0.0, z: 0.0)
  Field.plus(here, Field.unit(way(dx, dy)).unwrap_or(here), strength)
end

private

def kept(at: Float, edge: Float, half: Float) -> Float
  room = [edge - half, 0.0].max.unwrap!
  at.clamp(-room, room)
end
