import Layout from "../src/layout"
import {Box, Side} from "../src/layout"

SLOTS = Layout.Slots(columns: 4, rows: 2, slot_w: 76.0, slot_h: 58.0, title: 26.0, edge: 6.0)

# A phone on its side, upright, and a narrow one.
def screens() -> List[Box] = [Layout.screen(823.0, 411.0), Layout.screen(411.0, 823.0), Layout.screen(360.0, 780.0)]

def button(box: Box, on: Bool, order: Int) -> Layout.Button[Int]
  Layout.Button(box: box, title: "", color: 0, on: on, order: order)
end

def test_a_box_stays_at_its_side_when_the_screen_turns() -> Result[Void]
  for screen in screens()
    try Test.eq(Layout.at(screen, Side.Start, Side.Start, 30.0, 20.0, 8.0, 9.0), Box(x: 8.0, y: 9.0, w: 30.0, h: 20.0))
    corner = Layout.at(screen, Side.End, Side.End, 30.0, 20.0, 8.0, 9.0)
    try Test.eq([corner.x + 38.0, corner.y + 29.0], [screen.w, screen.h])
    middle = Layout.at(screen, Side.Middle, Side.Middle, 30.0, 20.0, 0.0, 5.0)
    try Test.eq([Layout.middle_x(middle) * 2.0, Layout.middle_y(middle) * 2.0 - 10.0], [screen.w, screen.h])
    # A box in a box.
    try Test.eq(Layout.at(corner, Side.Start, Side.End, 5.0, 5.0).y, corner.y + 15.0)
  end

  ok()
end

def test_the_buttons_of_a_panel_fit_in_all_the_screens() -> Result[Void]
  for screen in screens()
    panel = Layout.panel(screen, SLOTS, 64.0, 8.0)
    try Test.assert(panel.x >= 7.99 and panel.y > 0.0, "the panel is cut: #{panel}")
    boxes = (0...8).map { |i| Layout.slot(panel, SLOTS, i) }
    buttons = (0...8).map { |i| button(boxes[i], true, i) }
    for i in 0...8
      box = boxes[i]
      try Test.assert(box.w >= 48.0 and box.h >= 48.0, "small for a thumb: #{box}")
      try Test.assert(Layout.inside?(panel, box.x + box.w, box.y + box.h), "a button leaves the panel")
      # The one that is drawn is the one that is touched, and only that one.
      card = Layout.Card(box: panel, buttons: buttons)
      try Test.eq(Layout.pressed(card, Layout.middle_x(box), Layout.middle_y(box)), some(i))
      try Test.eq(Layout.pressed(card, box.x - 1.0, box.y), none)
    end
  end

  ok()
end

def test_a_panel_leaves_its_own_margin_at_the_left() -> Result[Void]
  narrow = Layout.screen(360.0, 780.0)
  try Test.eq(Layout.panel(narrow, SLOTS, 64.0, 100.0).x, 8.0)
  Test.eq(Layout.panel(narrow, SLOTS, 64.0, 8.0, 20.0).x, 20.0)
end

def test_a_button_that_is_off_takes_no_touch() -> Result[Void]
  box = Box(x: 10.0, y: 10.0, w: 50.0, h: 50.0)
  Test.eq(Layout.pressed(Layout.Card(box: box, buttons: [button(box, false, 1)]), 20.0, 20.0), none)
end
