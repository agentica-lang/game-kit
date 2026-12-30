## A game controller from one frame to the next: which buttons are down, just
## pressed and just released, and sticks with a dead zone. Pure data in, pure
## data out: the game reads the host and passes what it says.

## A stick nearer to its middle than this is at rest.
DEAD_ZONE = 0.25

## The buttons by their place on the controller: `South` is the A of an Xbox
## one, and the cross of a PlayStation one.
enum Button
  South
  East
  West
  North
  LeftShoulder
  RightShoulder
  LeftTrigger
  RightTrigger
  Select
  Start
  LeftStick
  RightStick
  Up
  Down
  Left
  Right
end

## The buttons in this frame and in the one before.
struct Buttons
  now: Int = 0
  before: Int = 0
end

## Where a stick points: `x` to the right and `y` down, with a length of 1.0 at
## most.
struct Stick
  x: Float = 0.0
  y: Float = 0.0
end

## The buttons one frame later. `mask` is what `Gamepad.buttons` of
## agentica-micro gives, read once a frame.
def next_frame(buttons: Buttons, mask: Int) -> Buttons = Buttons(now: mask, before: buttons.now)

def down?(buttons: Buttons, button: Button) -> Bool = has?(buttons.now, button)

## It is down, and was not in the frame before.
def pressed?(buttons: Buttons, button: Button) -> Bool = has?(buttons.now, button) and not has?(buttons.before, button)

## It is not down, and was in the frame before.
def released?(buttons: Buttons, button: Button) -> Bool
  has?(buttons.before, button) and not has?(buttons.now, button)
end

## The stick with its dead zone, which is round: its length goes from 0.0 at the
## edge of the zone to 1.0 at the end, and its direction stays.
def stick(x: Float, y: Float) -> Stick
  long = Math.sqrt(x * x + y * y)
  return Stick() if long <= DEAD_ZONE

  strength = [(long - DEAD_ZONE) / (1.0 - DEAD_ZONE), 1.0].min.unwrap!
  Stick(x: (x / long) * strength, y: (y / long) * strength)
end

## The four arrows as a stick, at rest or at its end.
def arrows(buttons: Buttons) -> Stick
  stick(
    side(buttons, Button.Right) - side(buttons, Button.Left),
    side(buttons, Button.Down) - side(buttons, Button.Up),
  )
end

def at_rest?(stick: Stick) -> Bool = stick.x == 0.0 and stick.y == 0.0

private

def side(buttons: Buttons, button: Button) -> Float
  return 1.0 if down?(buttons, button)
  0.0
end

def has?(mask: Int, button: Button) -> Bool = mask.bit_and(bit(button)) != 0

def bit(button: Button) -> Int
  case button
    Button.South -> 1
    Button.East -> 2
    Button.West -> 4
    Button.North -> 8
    Button.LeftShoulder -> 16
    Button.RightShoulder -> 32
    Button.LeftTrigger -> 64
    Button.RightTrigger -> 128
    Button.Select -> 256
    Button.Start -> 512
    Button.LeftStick -> 1_024
    Button.RightStick -> 2_048
    Button.Up -> 4_096
    Button.Down -> 8_192
    Button.Left -> 16_384
    Button.Right -> 32_768
  end
end
