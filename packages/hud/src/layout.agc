## Where the pieces of a screen are, and which one a finger touches. The box that
## is drawn is the box that is touched. It imports no host module, so a game can
## test its screen on the PC, in all its sizes.

## In dp, from the upper left corner.
struct Box
  x: Float = 0.0
  y: Float = 0.0
  w: Float = 0.0
  h: Float = 0.0
end

## Which side of a box something is tied to: across, the left or the right, and
## down, the upper or the lower.
enum Side
  Start
  Middle
  End
end

## A button, and the order that a touch on it gives.
struct Button[T]
  box: Box
  title: String
  note: String = ""
  # What draws an icon of 9 dp around a point, before the note where it fits.
  icon: Optional[Fn[Float, Float, Void]] = none
  color: Int
  # One that is off is grey and takes no touch.
  on: Bool = true
  order: T
end

## A panel of buttons. With no title it has no panel behind.
struct Card[T]
  box: Box
  title: String = ""
  buttons: List[Button[T]] = []
end

## The buttons of a panel, in columns and rows. `slot_w` and `slot_h` have the
## space around a button too.
struct Slots
  columns: Int
  rows: Int
  slot_w: Float
  slot_h: Float
  # The height of the title, and the space at the other sides.
  title: Float
  edge: Float
end

def screen(w: Float, h: Float) -> Box = Box(w: w, h: h)

def inside?(box: Box, x: Float, y: Float) -> Bool
  x >= box.x and x < box.x + box.w and y >= box.y and y < box.y + box.h
end

def middle_x(box: Box) -> Float = box.x + box.w / 2.0

def middle_y(box: Box) -> Float = box.y + box.h / 2.0

## A box of `w` by `h` tied to a side of another one, so it stays there when the
## screen turns. `dx` and `dy` are how far from that side, and from the middle
## they go right and down.
def at(within: Box, across: Side, down: Side, w: Float, h: Float, dx: Float = 0.0, dy: Float = 0.0) -> Box
  Box(x: within.x + tied(across, within.w, w, dx), y: within.y + tied(down, within.h, h, dy), w: w, h: h)
end

## The panel for these buttons in the lower right corner, `right` and `below` from
## the edges. A narrow screen makes the buttons narrower, to leave `left` free too.
def panel(screen: Box, slots: Slots, right: Float, below: Float, left: Float = 8.0) -> Box
  wide = slots.columns.to_f * slots.slot_w + slots.edge * 2.0
  high = slots.title + slots.rows.to_f * slots.slot_h + slots.edge
  w = [wide, screen.w - right - left].min.unwrap!
  at(screen, Side.End, Side.End, w, high, right, below)
end

## The box of the button `i` of a panel, across and then down.
def slot(panel: Box, slots: Slots, i: Int) -> Box
  slot_w = (panel.w - slots.edge * 2.0) / slots.columns.to_f
  Box(
    x: panel.x + slots.edge + (i % slots.columns).to_f * slot_w + 2.0,
    y: panel.y + slots.title + (i / slots.columns).to_f * slots.slot_h,
    w: slot_w - 4.0,
    h: slots.slot_h - 8.0,
  )
end

## The order of the button under a finger.
def pressed[T](card: Card[T], x: Float, y: Float) -> Optional[T]
  for button in card.buttons
    return some(button.order) if button.on and inside?(button.box, x, y)
  end

  none
end

private

def tied(side: Side, room: Float, size: Float, far: Float) -> Float
  case side
    Side.Start -> far
    Side.Middle -> (room - size) / 2.0 + far
    Side.End -> room - size - far
  end
end
