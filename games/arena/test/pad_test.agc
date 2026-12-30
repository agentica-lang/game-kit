## The controller, alone and together with the fingers.

import Field from "../core/field"
import {Point} from "../core/field"
import Rules from "../core/rules"
import Lens from "../screen/lens"
import Pad from "../screen/pad"
import Touch from "../screen/touch"

HERE = Point(x: 0.0, z: 0.0)
RIGHT = Point(x: 1.0, z: 0.0)
UP = Point(x: 0.0, z: -1.0)
REST = Pad.Reading(connected: true)
GONE = Pad.Reading()
SOUTH = 1
SHOULDER = 32
TRIGGER = 128
ARROW_UP = 4_096
ARROW_RIGHT = 32_768

struct Row
  reading: Pad.Reading
  way: Point
end

def test_the_left_stick_and_the_arrows_walk() -> Result[Void]
  for row in [
    Row(reading: REST.with(left_x: 0.24), way: HERE),
    Row(reading: REST.with(left_x: 1.0), way: RIGHT),
    Row(reading: REST.with(left_y: -1.0), way: UP),
    Row(reading: REST.with(buttons: ARROW_RIGHT), way: RIGHT),
    Row(reading: REST.with(buttons: ARROW_UP), way: UP),
    # The stick goes before the arrows.
    Row(reading: REST.with(left_x: 1.0, buttons: ARROW_UP), way: RIGHT),
  ]
    try Test.eq(Pad.stick(after([row.reading]), Touch.Hands()), row.way)
  end

  slow = Field.length(Pad.stick(after([REST.with(left_x: 0.26)]), Touch.Hands()))
  try Test.assert(slow > 0.0 and slow < 0.02, "just out of its zone it goes at #{slow}")

  # A corner is not faster, and it is a corner also on the screen.
  corner = Pad.stick(after([REST.with(left_x: 1.0, left_y: 1.0)]), Touch.Hands())
  near(Field.length(corner), 1.0)
  eye = Lens.over(HERE, 823.0, 411.0)
  to = Lens.seen(eye, 823.0, 411.0, Field.plus(HERE, corner, 0.01), 0.0)
  Test.assert(((to.x - 411.5) / (to.y - 205.5) - 1.0).abs < 0.01, "it goes to #{to}")
end

def test_what_the_buttons_throw() -> Result[Void]
  aimed = REST.with(right_x: 1.0)
  # A tap inside one frame, and then one held: a throw for each.
  try Test.eq(throws([REST.with(buttons: SOUTH), REST]), [Touch.Throw.Nearest])
  held = (0...60).map { |_| REST.with(buttons: TRIGGER) }
  try Test.eq(throws(held), [Touch.Throw.Nearest])
  try Test.eq(throws([REST.with(buttons: SOUTH + SHOULDER + TRIGGER)]), [Touch.Throw.Nearest])
  try Test.eq(throws([REST.with(buttons: ARROW_UP + 2)]), [])

  # The aim is the one of the frame of the throw.
  try Test.eq(throws([aimed.with(buttons: SHOULDER)]), [Touch.Throw.Along(RIGHT)])
  try Test.eq(throws([aimed, REST.with(buttons: SHOULDER)]), [Touch.Throw.Nearest])
  # The stick that comes back throws nothing.
  Test.eq(throws([aimed, aimed, REST]), [])
end

def test_the_controller_and_a_finger_at_once() -> Result[Void]
  hands = Touch.down(Touch.Hands(), 1, 100.0, 300.0, 823.0, 411.0)
  hands = Touch.move(hands, 1, 100.0 + Touch.STICK, 300.0)
  # The finger walks and the controller aims.
  pad = after([REST.with(right_y: -1.0)])
  try Test.eq(Pad.stick(pad, hands), RIGHT)
  try Test.eq(Pad.aim(pad, hands), some(UP))

  # The controller walks and the finger aims.
  hands = Touch.up(hands, 1, 152.0).hands
  hands = Touch.move(Touch.down(hands, 2, 760.0, 340.0, 823.0, 411.0), 2, 800.0, 340.0)
  pad = after([REST.with(left_y: -1.0)])
  try Test.eq(Pad.stick(pad, hands), UP)
  try Test.eq(Pad.aim(pad, hands), some(RIGHT))
  Test.eq(Touch.up(hands, 2, 800.0).throw, Touch.Throw.Along(RIGHT))
end

def test_the_last_one_used_leads() -> Result[Void]
  walking = REST.with(left_x: 1.0)
  pad = Pad.next_frame(Pad.new_pad(), REST, false)
  try Test.assert(not pad.leads, "a controller at rest leads")
  pad = Pad.next_frame(pad, walking, false)
  try Test.assert(pad.leads, "a controller in use does not lead")
  pad = Pad.next_frame(pad, walking, true)
  try Test.assert(pad.leads, "a finger takes the lead from a stick that is out")
  pad = Pad.next_frame(pad, REST, false)
  try Test.assert(pad.leads, "it does not stay")
  pad = Pad.next_frame(pad, REST, true)
  try Test.assert(not pad.leads, "a finger does not lead")
  pad = Pad.next_frame(pad, walking, true)
  Test.assert(not pad.leads, "a controller takes the lead from a finger that moves")
end

# With both sticks out and a button down.
def test_a_controller_that_goes_away_stops_all() -> Result[Void]
  busy = REST.with(left_x: 1.0, right_x: 1.0, buttons: TRIGGER + ARROW_UP)
  pad = after([busy, GONE])
  try Test.eq(Pad.stick(pad, Touch.Hands()), HERE)
  try Test.eq(Pad.aim(pad, Touch.Hands()), none)
  try Test.assert(not pad.leads, "it leads when it is gone")
  try Test.eq(throws([busy, GONE, GONE]), [Touch.Throw.Along(RIGHT)])

  world = Rules.step(Rules.new_world(), Pad.stick(after([busy]), Touch.Hands()), 0.02)
  try Test.assert(world.robot.moving, "it does not walk")
  Test.assert(not Rules.step(world, Pad.stick(pad, Touch.Hands()), 0.02).robot.moving, "it walks on")
end

private

def after(readings: List[Pad.Reading]) -> Pad.Pad
  pad = Pad.new_pad()
  for reading in readings
    pad = Pad.next_frame(pad, reading, false)
  end

  pad
end

def throws(readings: List[Pad.Reading]) -> List[Touch.Throw]
  pad = Pad.new_pad()
  found: List[Touch.Throw] = []
  for reading in readings
    pad = Pad.next_frame(pad, reading, false)
    found = found.push(Pad.throw(pad))
  end

  found.select { |throw| throw != Touch.Throw.Nothing }
end

def near(a: Float, b: Float) -> Void
  Test.assert((a - b).abs < 0.001, "#{a} is not #{b}").unwrap!
end
