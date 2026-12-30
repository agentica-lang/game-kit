# What stands and flies in the arena, drawn in 3D.
import Field from "../core/field"
import {Point} from "../core/field"
import Rules from "../core/rules"
import {Figures, draw, put} from "figures"
import Gait from "gait"
import {Place, Stage} from "stage"

SHADOW = 0xFF4F8040
WHITE = 0xFFFFFFFF
FLASH = 0xFFFF8878
BOLT = 0xFF8AF4FF
AIM = 0xFFEFFFE0
# How large a dummy is drawn, and how high a shot flies.
DUMMY_SIZE = 1.3
SHOT_Y = 0.85
# The arm is at this side of the robot: a shot comes out of it, and is in the
# middle after so far.
ARM = 0.42
MIDDLE = 2.0
# Before this it is in the arm, and is not seen.
MUZZLE = 0.5
# A dead dummy falls and is gone in these seconds.
FALL = 0.35
SINK = 0.7

def draw_arena(stage: Stage, cast: Figures) -> Void
  # Its long side goes to the camera, as models look that way.
  put(stage, cast.floor, Place(yaw: 90.0))
  for crate in Field.CRATES
    put(stage, cast.crate, Place(x: crate.x, z: crate.z))
  end
end

# One that aims looks there, with its arm up.
def draw_robot(stage: Stage, cast: Figures, robot: Rules.Robot, aim: Optional[Point]) -> Void
  shade(stage, cast, robot.at, 1.05)
  yaw = robot.yaw
  arm = robot.aimed / Rules.AIMED
  case aim
    some(way) ->
      yaw = Field.degrees(way)
      arm = [arm, 0.01].max.unwrap!
    none -> nil
  end

  place = Place(x: robot.at.x, z: robot.at.z, yaw: yaw, size: Gait.SIZE)
  draw(stage, cast.robot, place, Gait.pose(robot.walked, robot.moving, arm))
end

def draw_dummy(stage: Stage, cast: Figures, dummy: Rules.Dummy) -> Void
  size = DUMMY_SIZE
  lean = 0.0
  if Rules.stands?(dummy)
    lean = swing(dummy.hit)
  else
    dead = Rules.RETURN - dummy.down
    if dummy.down < Rules.RISE
      size = DUMMY_SIZE * (1.0 - dummy.down / Rules.RISE)
    else
      return if dead > SINK
      lean = 88.0 * [dead / FALL, 1.0].min.unwrap!
      size = DUMMY_SIZE * [(SINK - dead) / (SINK - FALL), 1.0].min.unwrap!
    end
  end

  shade(stage, cast, dummy.at, size * 0.8)
  tint = WHITE
  if dummy.hit < 0.09
    tint = FLASH
  end

  place = Place(x: dummy.at.x, z: dummy.at.z, size: size, tint: tint)
  # It looks to the camera, so the way of the shot needs no turn.
  body = Place(pitch: lean * dummy.way.z, roll: -lean * dummy.way.x)
  draw(stage, cast.dummy, place, [Place(), body])
end

def draw_bolt(stage: Stage, cast: Figures, bolt: Rules.Bolt) -> Void
  return if bolt.gone < MUZZLE

  aside = ARM * [1.0 - bolt.gone / MIDDLE, 0.0].max.unwrap!
  # The right of who looks along `way`.
  at = Field.plus(bolt.at, Point(x: -bolt.way.z, z: bolt.way.x), aside)
  shade(stage, cast, at, 0.35)
  for i in 0...3
    tail = Field.plus(at, bolt.way, i.to_f * -0.17)
    put(stage, cast.bolt, Place(x: tail.x, y: SHOT_Y, z: tail.z, size: 0.36 - i.to_f * 0.09, tint: BOLT))
  end
end

# A line of dashes on the ground as far as the shot goes, and where it ends.
def draw_aim(stage: Stage, cast: Figures, from: Point, way: Point) -> Void
  far = Rules.reach(from, way)
  yaw = Field.degrees(way)
  step = 0.8
  while step < far - 0.3
    at = Field.plus(from, way, step)
    put(stage, cast.dash, Place(x: at.x, y: 0.02, z: at.z, yaw: yaw, size: 0.7, tint: AIM))
    step = step + 0.55
  end

  end_at = Field.plus(from, way, far)
  put(stage, cast.disc, Place(x: end_at.x, y: 0.02, z: end_at.z, size: 0.45, tint: AIM))
end

private

def shade(stage: Stage, cast: Figures, at: Point, size: Float) -> Void
  put(stage, cast.disc, Place(x: at.x, y: 0.01, z: at.z, size: size, tint: SHADOW))
end

# How far a dummy leans so long after a hit, in degrees.
def swing(hit: Float) -> Float
  return 0.0 if hit > 1.2
  34.0 * Math.sin(hit * 15.0) * Math.exp(hit * -4.5)
end
