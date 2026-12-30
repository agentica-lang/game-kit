# The loop: the fingers, a step of the game and a frame.
import {AndroidCanvas as Android, Canvas, Event} from "pkg/micro/boards/android/canvas"
import Rules from "../core/rules"
import Audio from "../sound/audio"
import {draw_bars, draw_button, draw_stick} from "controls"
import Figures from "figures"
import Lens from "lens"
import Meter from "meter"
import Sparks from "sparks"
import {Stage} from "stage"
import Touch from "touch"
import {draw_aim, draw_arena, draw_bolt, draw_dummy, draw_robot} from "units"

SKY = 0xFF2B3350
WHITE = 0xFFFFFFFF
# The longest step of the game, in seconds: a slow frame does not jump.
LONGEST = 0.05

def run(stage: Stage, audio: Audio.Audio) -> Void
  cast = Figures.all()
  world = Rules.new_world()
  hands = Touch.Hands()
  sparks: List[Sparks.Spark] = []
  last = Time.monotonic_ns()
  meter = Meter.Meter(since: last)
  # The frames with no 3D.
  blind = 0
  while true
    throws: List[Touch.Throw] = []
    event = Canvas.event()
    while event != Event.Idle
      case event
        Event.Back -> return
        Event.Down(id, x, y) -> hands = Touch.down(hands, id, x, y, Canvas.width(), Canvas.height())
        Event.Move(id, x, y) -> hands = Touch.move(hands, id, x, y)
        Event.Up(id, x, _) ->
          lifted = Touch.up(hands, id, x)
          hands = lifted.hands
          throws = throws.push(lifted.throw)
        _ -> nil
      end

      event = Canvas.event()
    end

    now = Time.monotonic_ns()
    dt = [(now - last).to_f / 1000000000.0, LONGEST].min.unwrap!
    last = now
    world = Rules.step(world, Touch.stick(hands), dt)
    for throw in throws
      world = thrown(world, throw)
    end

    sparks = Sparks.after(sparks, world.news, dt)
    Audio.play(audio, world.news, 0.94 + ((now / 1000) % 13).to_f / 100.0)
    Canvas.clear(SKY)
    if stage.ready.call()
      draw(stage, cast, world, hands, sparks)
    else
      blind = blind + 1
      ask(blind)
    end

    Meter.draw(meter)
    meter = Meter.measured(meter, now, Time.monotonic_ns())
    Canvas.present()
  end
end

private

def thrown(world: Rules.World, throw: Touch.Throw) -> Rules.World
  case throw
    Touch.Throw.Nothing -> world
    Touch.Throw.Nearest -> Rules.shoot(world, none)
    Touch.Throw.Along(way) -> Rules.shoot(world, some(way))
  end
end

# A run can start before its window is there, so a no is only an answer after some
# frames. Then it asks once in a while.
def ask(blind: Int) -> Void
  if blind > 60
    Canvas.text(Canvas.width() / 2.0, Canvas.height() / 2.0, 20.0, 0.5, WHITE, "This phone cannot show 3D")
    return if blind % 60 != 0
  end

  _ = Android.vulkan(true)
end

def draw(
  stage: Stage,
  cast: Figures.Figures,
  world: Rules.World,
  hands: Touch.Hands,
  sparks: List[Sparks.Spark],
) -> Void
  robot = world.robot
  eye = Lens.over(robot.at, Canvas.width(), Canvas.height())
  stage.camera.call(eye)
  draw_arena(stage, cast)
  aim = Touch.aim(hands)
  case aim
    some(way) -> draw_aim(stage, cast, robot.at, way)
    none -> nil
  end

  for dummy in world.dummies
    draw_dummy(stage, cast, dummy)
  end

  draw_robot(stage, cast, robot, aim)
  for bolt in world.bolts
    draw_bolt(stage, cast, bolt)
  end

  Sparks.draw_sparks(stage, cast, sparks)
  draw_bars(eye, world)
  draw_stick(hands)
  draw_button(hands, robot)
end
