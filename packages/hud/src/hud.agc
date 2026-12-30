## What goes over the game: buttons, panels, bars and the box of the end. One call
## draws each thing, in a box of `layout.agc` and with the skin of the game.

import {Canvas} from "pkg/micro/boards/android/canvas"
import Layout from "layout"
import {Box, Button, Card} from "layout"

## The look, made once by each game. Colors are 0xAARRGGBB.
struct Skin
  text: Int
  # The letters of what is off.
  off: Int
  # Around the buttons, and their thick lower side.
  edge: Int
  under: Int
  # A button, and its light upper side.
  face: Int
  light: Int
  off_face: Int
  # Behind the buttons of a card, and behind the pieces over the game.
  panel: Int
  plate: Int
  # The box of `modal`, and what makes the game darker behind it.
  modal: Int
  shade: Int
  # The size of a title, and how round a button is.
  letter: Float
  round: Float
end

def button[T](skin: Skin, button: Button[T]) -> Void
  box = button.box
  ink = skin.text
  color = button.color
  if not button.on
    ink = skin.off
    color = skin.off
  end

  middle = Layout.middle_x(box)
  frame(skin, box, button.on)
  Canvas.rect(box.x + 8.0, box.y + 6.0, box.w - 16.0, 4.0, 2.0, color)
  Canvas.text(middle, box.y + 23.0, skin.letter, 0.5, ink, button.title)
  case button.icon
    some(icon) ->
      # The canvas does not measure a text: a letter is about half as wide as high.
      size = skin.letter - 3.0
      long = button.note.length.to_f * (size * 0.5 + 0.3) + 10.0
      if long <= box.w - 8.0
        left = middle - long / 2.0
        icon.call(left + 4.5, box.y + 34.0)
        Canvas.text(left + 10.0, box.y + 38.0, size, 0.0, ink, button.note)
        return
      end

    none -> nil
  end

  Canvas.text(middle, box.y + 38.0, skin.letter - 1.0, 0.5, ink, button.note)
end

## The body of a button with nothing in it, for one with a drawing of its own.
def frame(skin: Skin, box: Box, on: Bool) -> Void
  if on
    raised(skin, box, skin.face, skin.light)
  else
    raised(skin, box, skin.off_face, skin.off_face)
  end
end

## A panel with its title and its buttons.
def card[T](skin: Skin, card: Card[T]) -> Void
  box = card.box
  if card.title != ""
    Canvas.rect(box.x, box.y, box.w, box.h, skin.round, skin.panel)
    Canvas.text(box.x + 10.0, box.y + 18.0, skin.letter, 0.0, skin.text, card.title)
  end

  for one in card.buttons
    button(skin, one)
  end
end

## A box over a darker game, with a large title and some lines. Its buttons go
## over it, with `button`.
def modal(skin: Skin, screen: Box, box: Box, title: String, color: Int, lines: List[String]) -> Void
  Canvas.rect(screen.x, screen.y, screen.w, screen.h, 0.0, skin.shade)
  raised(skin, box, skin.modal, skin.light)
  middle = Layout.middle_x(box)
  Canvas.text(middle, box.y + 50.0, 30.0, 0.5, color, title)
  for i in 0...lines.size
    Canvas.text(middle, box.y + 82.0 + i.to_f * 24.0, skin.letter + 1.0, 0.5, skin.text, lines[i])
  end
end

## What is behind a piece that floats over the game: a pill, or a circle when the
## box is a square.
def plate(skin: Skin, box: Box) -> Void
  Canvas.rect(box.x, box.y, box.w, box.h, [box.h / 2.0, 15.0].min.unwrap!, skin.plate)
end

## A bar `w` long with its middle at `x`, full up to `part`, from 0.0 to 1.0.
def bar(skin: Skin, x: Float, y: Float, w: Float, part: Float, color: Int) -> Void
  Canvas.rect(x - w / 2.0 - 1.0, y - 1.0, w + 2.0, 5.0, 2.0, skin.edge)
  Canvas.rect(x - w / 2.0, y, w * part, 3.0, 1.0, color)
end

## An arrow to go back, in a box of 30 dp.
def back(skin: Skin, box: Box) -> Void
  x = Layout.middle_x(box)
  y = Layout.middle_y(box)
  Canvas.line(x + 3.0, y - 7.0, x - 4.0, y, 3.5, skin.text)
  Canvas.line(x - 4.0, y, x + 3.0, y + 7.0, 3.5, skin.text)
end

## Two bars, or a triangle to go on when it is paused, in a box of 30 dp.
def pause(skin: Skin, box: Box, paused: Bool) -> Void
  x = Layout.middle_x(box)
  y = Layout.middle_y(box)
  if paused
    Canvas.polygon([x - 5.0, y - 8.0, x + 9.0, y, x - 5.0, y + 8.0], skin.text)
    return
  end

  for left in [x - 4.5, x + 4.5]
    Canvas.line(left, y - 6.0, left, y + 6.0, 4.0, skin.text)
  end
end

## An arrow with a shade. `up` is 1.0, or -1.0 for one that points down.
def arrow(skin: Skin, x: Float, y: Float, up: Float, color: Int) -> Void
  pointer(x, y + 2.0, up, skin.under)
  pointer(x, y, up, color)
end

private

def pointer(x: Float, y: Float, up: Float, color: Int) -> Void
  Canvas.polygon([x, y - 12.0 * up, x + 13.0, y + 2.0 * up, x - 13.0, y + 2.0 * up], color)
  Canvas.rect(x - 5.0, y - 5.5 + 6.5 * up, 10.0, 11.0, 2.0, color)
end

# A box in relief: a soft shadow, a dark border, a thick lower side and a light
# upper one.
def raised(skin: Skin, box: Box, color: Int, light: Int) -> Void
  x = box.x
  y = box.y
  w = box.w
  h = box.h
  round = skin.round
  Canvas.rect(x - 2.0, y + 1.0, w + 4.0, h + 6.0, round + 2.0, 0x18000000)
  Canvas.rect(x - 1.0, y + 2.0, w + 2.0, h + 3.0, round + 1.0, 0x40000000)
  Canvas.rect(x, y, w, h, round, skin.edge)
  Canvas.rect(x + 2.0, y + 2.0, w - 4.0, h - 4.0, round - 2.0, skin.under)
  Canvas.rect(x + 2.0, y + 2.0, w - 4.0, h - 8.0, round - 2.0, light)
  Canvas.rect(x + 2.0, y + 4.0, w - 4.0, h - 10.0, round - 3.0, color)
end
