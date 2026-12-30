# What goes over the arena: the stick, the button of the power and the bars.
import {Canvas} from "pkg/micro/boards/android/canvas"
import Hud from "pkg/hud/hud"
import Layout from "pkg/hud/layout"
import {Point} from "../core/field"
import Rules from "../core/rules"
import Lens from "lens"
import {Eye} from "stage"
import Touch from "touch"

SKIN = Hud.Skin(
  text: 0xFFFFFFFF,
  off: 0xFF8D88A3,
  edge: 0xFF1E1A2B,
  under: 0xFF1A1630,
  face: 0xFF453D66,
  light: 0xFF7B70A8,
  off_face: 0xFF2E2942,
  panel: 0xE0262138,
  plate: 0xA81E1A2B,
  modal: 0xFF262138,
  shade: 0xA0100D1C,
  letter: 14.0,
  round: 12.0,
)
RED = 0xFFFF5A4E
ORANGE = 0xFFFFA63A
BAR = 46.0

def draw_stick(hands: Touch.Hands) -> Void
  case hands.stick
    some(grip) ->
      knob = Touch.knob(grip)
      Canvas.circle(grip.from_x, grip.from_y, Touch.STICK + 14.0, 0x40FFFFFF)
      Canvas.circle(knob.x, knob.y, 26.0, 0xB0FFFFFF)
    none -> nil
  end
end

# It fills up until the power is ready, and its middle goes with the finger.
def draw_button(hands: Touch.Hands, robot: Rules.Robot) -> Void
  box = Touch.button(Canvas.width(), Canvas.height())
  x = Layout.middle_x(box)
  y = Layout.middle_y(box)
  ready = 1.0 - robot.reload / Rules.RELOAD
  Canvas.circle(x, y, Touch.BUTTON / 2.0, 0x70100D1C)
  color = ORANGE
  if ready < 1.0
    color = 0xFF9A6A40
  end

  case hands.power
    some(grip) ->
      knob = Touch.knob(grip)
      x = x + knob.x - grip.from_x
      y = y + knob.y - grip.from_y
    none -> nil
  end

  Canvas.circle(x, y, 34.0 * ready, color)
  Canvas.polygon([x + 4.0, y - 17.0, x - 11.0, y + 3.0, x - 1.0, y + 3.0], 0xFFFFFFFF)
  Canvas.polygon([x - 4.0, y + 17.0, x + 11.0, y - 3.0, x + 1.0, y - 3.0], 0xFFFFFFFF)
end

# The life of each dummy over its head, and the reload over the robot.
def draw_bars(eye: Eye, world: Rules.World) -> Void
  for dummy in world.dummies
    if Rules.stands?(dummy)
      bar(eye, dummy.at, 1.7, dummy.life.to_f / Rules.LIFE.to_f, RED)
    end
  end

  if world.robot.reload > 0.0
    bar(eye, world.robot.at, 1.95, 1.0 - world.robot.reload / Rules.RELOAD, ORANGE)
  end
end

private

def bar(eye: Eye, at: Point, y: Float, part: Float, color: Int) -> Void
  dot = Lens.seen(eye, Canvas.width(), Canvas.height(), at, y)
  Hud.bar(SKIN, dot.x, dot.y, BAR, part, color)
end
