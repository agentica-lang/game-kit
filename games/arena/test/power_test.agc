## The power, the dummies, and the finger that aims.

import Field from "../core/field"
import {Point} from "../core/field"
import Rules from "../core/rules"
import Lens from "../screen/lens"
import Touch from "../screen/touch"

HERE = Point(x: 0.0, z: 0.0)
RIGHT = Point(x: 1.0, z: 0.0)

def test_a_tap_kills_the_nearest_and_it_comes_back() -> Result[Void]
  world = field([Point(x: 5.0, z: 0.0), Point(x: 0.0, z: 3.0)])
  news: List[Rules.News] = []
  for _ in 0...Rules.LIFE
    world = Rules.shoot(world, none)
    # Another shot must wait.
    try Test.eq(Rules.shoot(world, none), world)
    for _ in 0...60
      world = Rules.step(world, HERE, 0.016)
      news = news + world.news
    end
  end

  second = Point(x: 0.0, z: 3.0)
  hits = (1...Rules.LIFE).map { |_| Rules.News.Hit(second) }
  try Test.eq(news, hits.push(Rules.News.Died(second)))
  try Test.eq(world.dummies.map { |dummy| Rules.stands?(dummy) }, [true, false])

  # A robot in its place holds it back.
  held = later(world.with(robot: world.robot.with(at: second)), 5.0)
  try Test.assert(held.dummies[1].down >= Rules.RISE, "it comes up over the robot")
  back = later(world, 5.0).dummies[1]
  Test.eq([back.life, world.dummies[0].life], [Rules.LIFE, Rules.LIFE])
end

def test_a_tap_prefers_who_it_can_hit() -> Result[Void]
  crate = Field.CRATES[0]
  behind = Point(x: crate.x, z: crate.z - 1.3)
  free = Point(x: crate.x + 4.0, z: crate.z + 3.0)
  from = Point(x: crate.x, z: crate.z + 1.2)
  for stands in [[behind, free], [free, behind]]
    world = field(stands)
    way = Rules.shoot(world.with(robot: world.robot.with(at: from)), none).bolts[0].way
    try Test.assert(way.x > 0.5, "it shoots #{way}")
  end

  # With no other, the one behind the crate.
  world = field([behind])
  way = Rules.shoot(world.with(robot: world.robot.with(at: from)), none).bolts[0].way
  near(way.z, -1.0, 0.001)
  ok()
end

def test_a_crate_stops_the_shot() -> Result[Void]
  crate = Field.CRATES[0]
  from = Point(x: crate.x, z: crate.z + 3.0)
  up = Point(x: 0.0, z: -1.0)
  near(Rules.reach(from, up), 2.5 - Rules.BOLT_RADIUS, 0.001)
  near(Rules.reach(HERE, RIGHT), Rules.RANGE, 0.001)
  near(Rules.reach(Point(x: 10.0, z: 0.0), RIGHT), 2.0 - Rules.BOLT_RADIUS, 0.001)

  world = field([Point(x: crate.x, z: crate.z - 1.3)])
  world = Rules.shoot(world.with(robot: world.robot.with(at: from)), some(up))
  world = later(world, 1.0)
  try Test.eq(world.bolts, [])
  Test.eq(world.dummies[0].life, Rules.LIFE)
end

# From all over the arena: nothing is in the way before the end, and something is
# at it.
def test_no_shot_goes_through_a_crate() -> Result[Void]
  for column in 0...23
    for row in 0...13
      from = Point(x: column.to_f * 1.03 - 11.3, z: row.to_f * 1.01 - 6.1)
      next if blocked?(from, 0.001)

      for turn in 0...16
        angle = turn.to_f * 0.39269908
        way = Point(x: Math.sin(angle), z: Math.cos(angle))
        far = Rules.reach(from, way)
        walked = 0.0
        while walked < far
          at = Field.plus(from, way, walked)
          try Test.assert(not blocked?(at, -0.001), "from #{from} to #{way}: through a crate at #{at}")
          walked = walked + 0.1
        end

        stopped = far == Rules.RANGE or blocked?(Field.plus(from, way, far), 0.001)
        try Test.assert(stopped, "from #{from} to #{way}: it stops at #{far} for nothing")
      end
    end
  end

  near(Rules.reach(Point(x: 3.1, z: -3.5), Point(x: -1.0, z: 0.0)), 2.92, 0.001)
  ok()
end

def test_the_shot_goes_where_the_finger_aims() -> Result[Void]
  for size in [[823.0, 411.0], [411.0, 823.0]]
    w = size[0]
    h = size[1]
    box = Touch.button(w, h)
    x = box.x + box.w / 2.0
    y = box.y + box.h / 2.0
    for drag in [[-60.0, -30.0], [25.0, 20.0], [-10.0, 50.0], [40.0, -40.0]]
      hands = Touch.move(Touch.down(Touch.Hands(), 7, x, y, w, h), 7, x + drag[0], y + drag[1])
      case Touch.up(hands, 7, x + drag[0]).throw
        Touch.Throw.Along(way) ->
          bolt = Rules.shoot(field([]), some(way)).bolts[0]
          eye = Lens.over(HERE, w, h)
          to = Lens.seen(eye, w, h, Field.plus(bolt.at, bolt.way, 0.2), 0.0)
          across = to.x - w / 2.0
          down = to.y - h / 2.0
          long = Math.sqrt(across * across + down * down)
          far = Math.sqrt(drag[0] * drag[0] + drag[1] * drag[1])
          near(across / long, drag[0] / far, 0.02)
          near(down / long, drag[1] / far, 0.02)
        _ -> try Test.assert(false, "#{drag} does not aim")
      end
    end
  end

  ok()
end

def test_what_a_finger_on_the_button_throws() -> Result[Void]
  start = Touch.down(Touch.Hands(), 1, 760.0, 340.0, 823.0, 411.0)
  near = Touch.move(start, 1, 763.0, 342.0)
  aimed = Touch.move(start, 1, 800.0, 340.0)
  try Test.eq(Touch.up(near, 1, 763.0).throw, Touch.Throw.Nearest)
  try Test.eq(Touch.up(aimed, 1, 800.0).throw, Touch.Throw.Along(RIGHT))
  # Back to the start, or taken away by the system: nothing.
  try Test.eq(Touch.up(Touch.move(aimed, 1, 760.0, 340.0), 1, 760.0).throw, Touch.Throw.Nothing)
  try Test.eq(Touch.up(aimed, 1, -1.0).throw, Touch.Throw.Nothing)

  # The stick has its own finger, and goes on.
  both = Touch.down(aimed, 2, 100.0, 300.0, 823.0, 411.0)
  both = Touch.move(both, 2, 100.0 + Touch.STICK, 300.0)
  lifted = Touch.up(both, 1, 800.0)
  try Test.eq(lifted.throw, Touch.Throw.Along(RIGHT))
  Test.eq(Touch.stick(lifted.hands), RIGHT)
end

private

# Is a shot here on a crate or on the wall, each one larger by `more`?
def blocked?(at: Point, more: Float) -> Bool
  edge = Rules.BOLT_RADIUS + more
  return true if at.x.abs > Field.WIDE / 2.0 - edge or at.z.abs > Field.DEEP / 2.0 - edge
  Field.CRATES.any? { |crate| (at.x - crate.x).abs < 0.5 + edge and (at.z - crate.z).abs < 0.5 + edge }
end

def field(stands: List[Point]) -> Rules.World
  world = Rules.new_world()
  one = world.dummies[0]
  world.with(robot: world.robot.with(at: HERE), dummies: stands.map { |at| one.with(at: at) })
end

def later(world: Rules.World, seconds: Float) -> Rules.World
  for _ in 0...(seconds / 0.02).round()
    world = Rules.step(world, HERE, 0.02)
  end

  world
end

def near(a: Float, b: Float, most: Float) -> Void
  Test.assert((a - b).abs <= most, "#{a} is not #{b}").unwrap!
end
