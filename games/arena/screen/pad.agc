# What a game controller means, together with the fingers. It imports no host
# module, so it has tests.
import Input from "pkg/input/input"
import {Button} from "pkg/input/input"
import Field from "../core/field"
import {Point} from "../core/field"
import Lens from "lens"
import Touch from "touch"

THROWERS = [Button.RightTrigger, Button.RightShoulder, Button.South]

# What the host says in one frame: each stick goes from -1.0 to 1.0, with y down.
struct Reading
  buttons: Int = 0
  left_x: Float = 0.0
  left_y: Float = 0.0
  right_x: Float = 0.0
  right_y: Float = 0.0
end

struct Pad
  buttons: Input.Buttons
  walk: Input.Stick
  aim: Input.Stick
end

def new_pad() -> Pad = Pad(buttons: Input.Buttons(), walk: Input.Stick(), aim: Input.Stick())

# The controller one frame later.
def next_frame(pad: Pad, reading: Reading) -> Pad
  buttons = Input.next_frame(pad.buttons, reading.buttons)
  walk = Input.stick(reading.left_x, reading.left_y)
  if Input.at_rest?(walk)
    walk = Input.arrows(buttons)
  end

  Pad(buttons: buttons, walk: walk, aim: Input.stick(reading.right_x, reading.right_y))
end

# Where the robot goes, with a length of 1.0 at most: the finger moves it while the
# controller does not.
def stick(pad: Pad, hands: Touch.Hands) -> Point
  return Touch.stick(hands) if Input.at_rest?(pad.walk)

  walk = pad.walk
  Lens.pull(walk.x, walk.y, Math.sqrt(walk.x * walk.x + walk.y * walk.y))
end

# Where the power is aimed, with a length of 1.0: the finger goes first.
def aim(pad: Pad, hands: Touch.Hands) -> Optional[Point]
  case Touch.aim(hands)
    some(way) -> some(way)
    none -> Field.unit(Lens.way(pad.aim.x, pad.aim.y))
  end
end

# What the controller throws in this frame: along the aim that is drawn.
def throw(pad: Pad, hands: Touch.Hands) -> Touch.Throw
  return Touch.Throw.Nothing if not THROWERS.any? { |button| Input.pressed?(pad.buttons, button) }

  case aim(pad, hands)
    some(way) -> Touch.Throw.Along(way)
    none -> Touch.Throw.Nearest
  end
end
