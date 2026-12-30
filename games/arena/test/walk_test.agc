## The robot on the ground, its feet, the camera and the stick.

import Field from "../core/field"
import {Point} from "../core/field"
import Rules from "../core/rules"
import Figures from "../screen/figures"
import Gait from "../screen/gait"
import Lens from "../screen/lens"
import Models from "../screen/models"
import Touch from "../screen/touch"

def test_turn_of_a_way() -> Result[Void]
  for way in 0...72
    angle = way.to_f * 5.0 - 177.0
    rad = angle / 57.29577951
    near(Field.degrees(Point(x: Math.sin(rad) * 3.0, z: Math.cos(rad) * 3.0)), angle, 0.01)
  end

  # By the short side.
  near(Field.turned(170.0, -170.0, 5.0), 175.0, 0.001)
  near(Field.turned(-170.0, 170.0, 50.0), -190.0, 0.001)
  ok()
end

def test_walls_and_crates_stop_the_robot() -> Result[Void]
  for way in [Point(x: 1.0, z: 0.0), Point(x: -0.7, z: 0.7), Point(x: 0.3, z: -0.95), Point(x: -1.0, z: -0.1)]
    world = Rules.new_world()
    for _ in 0...600
      world = Rules.step(world, way, 0.05)
      at = world.robot.at
      try Test.assert(at.x.abs <= Field.WIDE / 2.0 and at.z.abs <= Field.DEEP / 2.0, "out at #{at}")
      for crate in Field.CRATES
        inside = (at.x - crate.x).abs < 0.5 + 0.2 and (at.z - crate.z).abs < 0.5 + 0.2
        try Test.assert(not inside, "in a crate at #{at}")
      end
    end
  end

  ok()
end

def test_the_foot_on_the_ground_stays_there() -> Result[Void]
  world = Rules.new_world()
  held = 0
  for _ in 0...100
    before = world.robot
    world = Rules.step(world, Point(x: 1.0, z: 0.0), 0.016)
    old = Gait.foot(before.walked / Gait.SIZE)
    foot = Gait.foot(world.robot.walked / Gait.SIZE)
    if old.y == 0.0 and foot.y == 0.0
      held = held + 1
      near(before.at.x + old.z * Gait.SIZE, world.robot.at.x + foot.z * Gait.SIZE, 0.0001)
    end
  end

  Test.assert(held > 30, "a foot was on the ground #{held} times")
end

def test_the_stick_goes_where_the_finger_goes() -> Result[Void]
  for size in [[823.0, 411.0], [411.0, 823.0]]
    w = size[0]
    h = size[1]
    hands = Touch.down(Touch.Hands(), 4, 80.0, h - 100.0, w, h)
    hands = Touch.move(hands, 4, 110.0, h - 140.0)
    way = Touch.stick(hands)
    eye = Lens.over(Point(x: 0.0, z: 0.0), w, h)
    from = Lens.seen(eye, w, h, Point(x: 0.0, z: 0.0), 0.0)
    to = Lens.seen(eye, w, h, Field.plus(Point(x: 0.0, z: 0.0), way, 0.2), 0.0)
    near(from.x, w / 2.0, 0.01)
    near(from.y, h / 2.0, 0.01)
    # 30 to the right and 40 up, also on the screen.
    near((to.x - from.x) / (from.y - to.y), 0.75, 0.02)
    near(Field.length(way), 50.0 / Touch.STICK, 0.01)
    try Test.eq(Touch.stick(Touch.up(hands, 4, 110.0).hands), Point(x: 0.0, z: 0.0))
  end

  # The right half is not for the stick, and a finger that has not moved goes nowhere.
  try Test.eq(Touch.down(Touch.Hands(), 1, 700.0, 100.0, 823.0, 411.0), Touch.Hands())
  Test.eq(Touch.stick(Touch.down(Touch.Hands(), 1, 100.0, 100.0, 823.0, 411.0)), Point(x: 0.0, z: 0.0))
end

def test_the_camera_stays_in_the_arena() -> Result[Void]
  far = Lens.over(Point(x: 11.0, z: 6.0), 823.0, 411.0)
  corner = Lens.seen(far, 823.0, 411.0, Point(x: Field.WIDE / 2.0, z: 0.0), 0.0)
  Test.assert(corner.x > 700.0 and corner.x < 823.0, "the wall is at #{corner.x}")
end

def test_each_part_has_its_mesh() -> Result[Void]
  parts = Figures.parts()
  cast = Figures.all()
  for figure in [cast.robot, cast.floor, cast.crate, cast.disc, cast.dash, cast.bolt, cast.dummy]
    try Test.eq(parts.drop(figure.first).take(figure.parts.size), figure.parts)
    last = figure.parts.last
    try Test.eq((try File.binread("games/arena/assets/#{last.file}")).length, last.from + last.size)
  end

  # It looks to +z, so its left is at +x.
  Test.assert(Models.ROBOT[Models.ROBOT_ARM_LEFT].x > 0.0, "the left arm is at the right")
end

private

def near(a: Float, b: Float, most: Float) -> Void
  Test.assert((a - b).abs <= most, "#{a} is not #{b}").unwrap!
end
