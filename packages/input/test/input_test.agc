import Input from "../src/input"
import {Button} from "../src/input"

# The order of the mask of `Gamepad.buttons`, from its lowest bit.
ORDER = [
  Button.South,
  Button.East,
  Button.West,
  Button.North,
  Button.LeftShoulder,
  Button.RightShoulder,
  Button.LeftTrigger,
  Button.RightTrigger,
  Button.Select,
  Button.Start,
  Button.LeftStick,
  Button.RightStick,
  Button.Up,
  Button.Down,
  Button.Left,
  Button.Right,
]

def test_each_bit_is_one_button() -> Result[Void]
  for i in 0...ORDER.size
    buttons = Input.next_frame(Input.Buttons(), 1.shift_left(i))
    try Test.eq(ORDER.select { |button| Input.down?(buttons, button) }, [ORDER[i]])
  end

  ok()
end

# South: a tap inside one frame, then held for three frames.
def test_a_press_and_a_release_are_seen_once() -> Result[Void]
  buttons = Input.Buttons()
  seen: List[String] = []
  for mask in [0, 1, 0, 1, 1 + 32, 1, 0, 0]
    buttons = Input.next_frame(buttons, mask)
    word = "-"
    if Input.pressed?(buttons, Button.South)
      word = "pressed"
    elsif Input.released?(buttons, Button.South)
      word = "released"
    elsif Input.down?(buttons, Button.South)
      word = "down"
    end

    seen = seen.push(word)
  end

  Test.eq(seen, ["-", "pressed", "released", "pressed", "down", "down", "released", "-"])
end

def test_the_dead_zone_is_round() -> Result[Void]
  for way in [[1.0, 0.0], [0.0, -1.0], [0.6, 0.8], [-0.8, 0.6]]
    try near(length(pushed(way, Input.DEAD_ZONE - 0.001)), 0.0)
    outside = pushed(way, Input.DEAD_ZONE + 0.001)
    try Test.assert(not Input.at_rest?(outside), "at rest just outside the zone")
    try near(length(outside), 0.001 / (1.0 - Input.DEAD_ZONE))
    try near(length(pushed(way, (1.0 + Input.DEAD_ZONE) / 2.0)), 0.5)
    whole = pushed(way, 1.0)
    try near(whole.x, way[0])
    try near(whole.y, way[1])
  end

  # Both axes inside a square zone, and out of the round one.
  Test.assert(not Input.at_rest?(Input.stick(0.2, 0.2)), "a square zone")
end

def test_a_corner_is_no_longer_than_an_end() -> Result[Void]
  for corner in [Input.stick(1.0, 1.0), Input.arrows(Input.Buttons(now: 8_192 + 32_768))]
    try near(corner.x, 0.70711)
    try near(corner.y, 0.70711)
  end

  Test.eq(Input.arrows(Input.Buttons(now: 16_384 + 32_768)), Input.Stick())
end

private

def pushed(way: List[Float], long: Float) -> Input.Stick = Input.stick(way[0] * long, way[1] * long)

def length(stick: Input.Stick) -> Float = Math.sqrt(stick.x * stick.x + stick.y * stick.y)

def near(a: Float, b: Float) -> Result[Void] = Test.assert((a - b).abs < 0.0001, "#{a} is not #{b}")
