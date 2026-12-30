import Letters from "../src/letters"
import Opening from "../src/opening"

# Wide and high: a phone at 2:1 and one at 16:9, a tablet at 4:3, and a phone upright.
SCREENS = [[823.0, 411.0], [731.0, 411.0], [1024.0, 768.0], [411.0, 823.0]]

ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-."

def test_a_name_is_inside_the_screen() -> Result[Void]
  for name in ["Jig", "Your Studio", "A Studio With a Long Name"]
    for size in SCREENS
      try inside(Letters.word(name), size)
    end
  end

  ok()
end

def test_every_letter_is_drawn_in_its_width() -> Result[Void]
  for name in ALPHABET.chars()
    one = Letters.word(name)[0]
    try Test.assert(not one.strokes.empty?, "#{name} is missing")
    for stroke in one.strokes
      for i in 0...(stroke.size / 2)
        x = stroke[i * 2]
        try Test.assert(x > -0.05 and x < one.wide + 0.05, "#{name} has a point at #{x}")
      end
    end
  end

  ok()
end

private

def inside(word: List[Letters.Letter], size: List[Float]) -> Result[Void]
  ends: Channel[List[Float]] = Channel.new(10000)
  Letters.draw(
    ->(x1, y1, x2, _, thick, _) {
      half = thick / 2.0
      _ = ends.send([x1 - half, x1 + half, x2 - half, x2 + half, y1 - thick, y1 + thick], 0)
      nil
    },
    word,
    size[0] / 2.0,
    size[1] / 2.0,
    Opening.high(size[0], size[1], word, 1.0),
    Opening.HOT_THICK,
    0,
  )

  try Test.assert(not ends.empty?(), "nothing is drawn")
  while not ends.empty?()
    one = ends.recv(0).unwrap!
    try Test.assert(one.take(4).all? { |x| x > 0.0 and x < size[0] }, "#{one} of #{size}")
    try Test.assert(one.drop(4).all? { |y| y > 0.0 and y < size[1] }, "#{one} of #{size}")
  end

  ok()
end
