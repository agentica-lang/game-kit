# input

`input` reads a game controller from one frame to the next, in pure Agentica.

A button is down, just pressed or just released. A stick has a round dead zone, and goes from 0.0 at its edge to 1.0 at the end, so a slow walk is possible and a corner is not faster.

It imports no host. The game reads the controller once a frame, such as with `Gamepad` of agentica-micro, and passes what it says.

## An example

South is held for two frames and let go, and then the left stick is half way out:

```agentica
import Input from "pkg/input/input"
import {Button} from "pkg/input/input"

def main() -> Void
  buttons = Input.Buttons()
  for mask in [1, 1, 0]
    buttons = Input.next_frame(buttons, mask)
    puts("#{Input.pressed?(buttons, Button.South)} #{Input.released?(buttons, Button.South)}")
  end

  puts(Input.stick(0.1, 0.1))
  puts(Input.stick(0.625, 0.0))
end
```

```output
true false
false false
false true
Stick(x: 0.0, y: 0.0)
Stick(x: 0.5, y: 0.0)
```

## API

### `Button`

The buttons by their place on the controller: `South` (the A of an Xbox one), `East`, `West`, `North`, `LeftShoulder`, `RightShoulder`, `LeftTrigger`, `RightTrigger`, `Select`, `Start`, `LeftStick`, `RightStick`, `Up`, `Down`, `Left`, `Right`.

### `Buttons`

The masks of this frame, `now`, and of the one before. Start with `Input.Buttons()`, nothing down.

### `Input.next_frame(buttons: Buttons, mask: Int) -> Buttons`

The buttons one frame later. `mask` is what `Gamepad.buttons` of agentica-micro gives: the buttons that are down, and those pressed since the last read. So a tap shorter than a frame is pressed in one frame and released in the next. A button let go and pressed again between two reads looks held.

### `Input.down?`, `Input.pressed?`, `Input.released?`

Each takes `(buttons: Buttons, button: Button)`. `pressed?` and `released?` are true in one frame only, also for a button that is held.

### `Stick`

Where a stick points: `x` to the right and `y` down, with a length of 1.0 at most.

### `Input.stick(x: Float, y: Float) -> Stick`

The stick from its two axes, each from -1.0 to 1.0. Inside `DEAD_ZONE`, 0.25, it is at rest.

### `Input.arrows(buttons: Buttons) -> Stick`

The four arrows as a stick, at rest or at its end.

### `Input.at_rest?(stick: Stick) -> Bool`

Whether it points nowhere.
