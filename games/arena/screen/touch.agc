# What the fingers mean. It imports no host module, so it has tests.
import Layout from "pkg/hud/layout"
import {Box, Side, inside?} from "pkg/hud/layout"
import Field from "../core/field"
import {Point} from "../core/field"
import Lens from "lens"

# The stick goes to its full strength at this distance, in dp.
STICK = 52.0
# A finger that moves less than this has not moved.
SLIP = 9.0
# The button of the power: its size, how far it is from the corner, and how far out
# of it a finger still finds it.
BUTTON = 84.0
EDGE = 34.0
NEAR = 18.0

# A finger on the screen, and where it came down.
struct Grip
  id: Int
  from_x: Float
  from_y: Float
  x: Float
  y: Float
end

struct Hands
  stick: Optional[Grip] = none
  power: Optional[Grip] = none
  # The finger of the power has gone far enough to aim.
  dragged: Bool = false
end

# What a finger that lifts throws. One that aimed and came back to its start
# throws nothing.
enum Throw
  Nothing
  Nearest
  Along(Point)
end

struct Lifted
  hands: Hands
  throw: Throw
end

# The button of the power.
def button(w: Float, h: Float) -> Box = Layout.at(Layout.screen(w, h), Side.End, Side.End, BUTTON, BUTTON, EDGE, EDGE)

def down(hands: Hands, id: Int, x: Float, y: Float, w: Float, h: Float) -> Hands
  grip = Grip(id: id, from_x: x, from_y: y, x: x, y: y)
  box = button(w, h)
  near = Box(x: box.x - NEAR, y: box.y - NEAR, w: box.w + NEAR * 2.0, h: box.h + NEAR * 2.0)
  if hands.power == none and inside?(near, x, y)
    hands.with(power: some(grip), dragged: false)
  elsif hands.stick == none and x < w / 2.0
    hands.with(stick: some(grip))
  else
    hands
  end
end

def move(hands: Hands, id: Int, x: Float, y: Float) -> Hands
  hands = hands.with(stick: moved(hands.stick, id, x, y), power: moved(hands.power, id, x, y))
  hands.with(dragged: hands.dragged or aim(hands) != none)
end

# The system takes a touch away with an `x` of -1.0: it throws nothing.
def up(hands: Hands, id: Int, x: Float) -> Lifted
  return Lifted(hands: hands.with(stick: none), throw: Throw.Nothing) if holds?(hands.stick, id)
  return Lifted(hands: hands, throw: Throw.Nothing) if not holds?(hands.power, id)

  throw = Throw.Nothing
  if x >= 0.0
    case aim(hands)
      some(way) -> throw = Throw.Along(way)
      none ->
        if not hands.dragged
          throw = Throw.Nearest
        end
    end
  end

  Lifted(hands: hands.with(power: none, dragged: false), throw: throw)
end

# Where the power is aimed, with a length of 1.0, or none for a finger that has not
# gone far.
def aim(hands: Hands) -> Optional[Point]
  case hands.power
    some(grip) -> Field.unit(pull(grip))
    none -> none
  end
end

# Where the robot goes, with a length of 1.0 at most.
def stick(hands: Hands) -> Point
  case hands.stick
    some(grip) -> pull(grip)
    none -> Point(x: 0.0, z: 0.0)
  end
end

# Where the stick is drawn: under the finger, or at the edge of its circle.
def knob(grip: Grip) -> Lens.Dot
  dx = grip.x - grip.from_x
  dy = grip.y - grip.from_y
  part = [STICK / [Math.sqrt(dx * dx + dy * dy), 1.0].max.unwrap!, 1.0].min.unwrap!
  Lens.Dot(x: grip.from_x + dx * part, y: grip.from_y + dy * part)
end

private

def pull(grip: Grip) -> Point
  dx = grip.x - grip.from_x
  dy = grip.y - grip.from_y
  long = Math.sqrt(dx * dx + dy * dy)
  return Point(x: 0.0, z: 0.0) if long < SLIP

  strength = [long / STICK, 1.0].min.unwrap!
  Field.plus(Point(x: 0.0, z: 0.0), Field.unit(Lens.way(dx, dy)).unwrap!, strength)
end

def holds?(grip: Optional[Grip], id: Int) -> Bool
  case grip
    some(held) -> held.id == id
    none -> false
  end
end

def moved(grip: Optional[Grip], id: Int, x: Float, y: Float) -> Optional[Grip]
  case grip
    some(held) if held.id == id -> some(held.with(x: x, y: y))
    _ -> grip
  end
end
