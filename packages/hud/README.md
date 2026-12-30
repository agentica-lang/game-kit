# hud

`hud` is what goes over a game: buttons, panels with buttons, small pieces that float, bars, and the box of the end of a match.

It has two modules. `layout` says where a thing is and what a finger touches: it needs no screen, so a game can test it in all the sizes of a phone. `hud` draws, with one call for each thing.

A box is made once and serves for both, so what is seen is what is touched. It is tied to a side of the screen, and stays there when the phone turns.

The look is a `Skin` that each game gives: its colors, how round a button is and the size of the letters.

The drawing needs the `Canvas` of agentica-micro, so it runs in the app and not on the PC.

## An example

Two buttons in the lower right corner, and a circle to go back:

```text
import {Canvas, Event} from "pkg/micro/boards/android/canvas"
import Hud from "pkg/hud/hud"
import Layout from "pkg/hud/layout"
import {Side} from "pkg/hud/layout"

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

enum Order
  Jump
  Shoot
end

def card(screen: Layout.Box) -> Layout.Card[Order]
  slots = Layout.Slots(columns: 2, rows: 1, slot_w: 100.0, slot_h: 58.0, title: 26.0, edge: 6.0)
  panel = Layout.panel(screen, slots, 8.0, 8.0)
  jump = Layout.Button(box: Layout.slot(panel, slots, 0), title: "Jump", color: 0xFFFFB02E, order: Order.Jump)
  shoot = Layout.Button(box: Layout.slot(panel, slots, 1), title: "Shoot", color: 0xFFFB4D5C, order: Order.Shoot)
  Layout.Card(box: panel, title: "What now?", buttons: [jump, shoot])
end

# In each frame:
screen = Layout.screen(Canvas.width(), Canvas.height())
back = Layout.at(screen, Side.Start, Side.Start, 30.0, 30.0, 8.0, 8.0)
Hud.plate(SKIN, back)
Hud.back(SKIN, back)
Hud.card(SKIN, card(screen))

# For an Event.Down(_, x, y): some(Order.Jump), some(Order.Shoot) or none.
Layout.pressed(card(screen), x, y)
```

## `layout`

| Call | What it does |
|---|---|
| `Layout.screen(w, h) -> Box` | The box of the whole screen |
| `Layout.at(within, across, down, w, h, dx, dy) -> Box` | A box tied to a side of another one: `Side.Start`, `Side.Middle` or `Side.End` across and down |
| `Layout.panel(screen, slots, right, below, left) -> Box` | A panel for so many buttons, in the lower right corner, `right` and `below` from the edges. On a narrow screen it gets narrower, to leave `left` free at the other side: 8 dp when it is not given |
| `Layout.slot(panel, slots, i) -> Box` | The box of the button `i` of a panel |
| `Layout.pressed(card, x, y) -> Optional[T]` | The order of the button under a finger. One that is off gives none |
| `Layout.inside?(box, x, y) -> Bool` | Is the finger in this box? |
| `Layout.middle_x(box)`, `Layout.middle_y(box)` | The middle of a box |

## `hud`

Each call takes the skin first.

| Call | What it draws |
|---|---|
| `Hud.button(skin, button)` | A button with its title, its note, an icon and a line of its color; grey when it is off |
| `Hud.frame(skin, box, on)` | Only the body of a button, for one with a drawing of its own |
| `Hud.card(skin, card)` | A panel with its title and its buttons |
| `Hud.modal(skin, screen, box, title, color, lines)` | A box over a darker game, for the end of a match |
| `Hud.plate(skin, box)` | What is behind a piece that floats: a pill or a circle |
| `Hud.bar(skin, x, y, w, part, color)` | A bar full up to `part`, such as the health of a monster |
| `Hud.back(skin, box)`, `Hud.pause(skin, box, paused)` | The icons to go back, and to pause or go on, for a box of 30 dp |
| `Hud.arrow(skin, x, y, up, color)` | A thick arrow that points up or down |
