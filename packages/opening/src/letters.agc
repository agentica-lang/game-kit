## Letters of round strokes, all of one width: drawn twice, wide and narrow, they have an edge. No font has to
## come with the app. It has A to Z, a to z, the digits, `-` and `.`.

## From a point to another one, then the width and the color.
type Line = Fn[Float, Float, Float, Float, Float, Int, Void]

struct Letter
  wide: Float
  # Each one goes through its points, x and y, from the top at 0.0 to the foot at 1.0.
  strokes: List[List[Float]]
end

## Work it out once, and keep it.
def word(text: String) -> List[Letter] = text.chars().map(&letter)

## Draws it with `line`, with its middle at this point. `high` is from the middle of the top stroke to the one of
## the foot, and `thick` the width of a stroke, in parts of `high`.
def draw(line: Line, word: List[Letter], x: Float, y: Float, high: Float, thick: Float, color: Int) -> Void
  left = x - ((wide(word) - EDGE) * high) / 2.0
  top = y - high / 2.0
  for one in word
    for stroke in one.strokes
      from_x = left + stroke[0] * high
      from_y = top + stroke[1] * high
      for i in 1...(stroke.size / 2)
        to_x = left + stroke[i * 2] * high
        to_y = top + stroke[i * 2 + 1] * high
        line.call(from_x, from_y, to_x, to_y, thick * high, color)
        from_x = to_x
        from_y = to_y
      end
    end

    left = left + (one.wide + GAP) * high
  end
end

## In parts of `high`, with the edges.
def wide(word: List[Letter]) -> Float = word.reduce(EDGE - GAP, ->(all, one) { all + one.wide + GAP })

private

GAP = 0.36
EDGE = 0.4

# One that is not here leaves its place empty.
def letter(one: String) -> Letter
  case one
    "A" -> Letter(wide: 0.76, strokes: [[0.0, 1.0, 0.38, 0.0, 0.76, 1.0], [0.14, 0.64, 0.62, 0.64]])
    "B" ->
      Letter(
        wide: 0.54,
        strokes: [
          [0.0, 0.0, 0.28, 0.0] + arc(0.28, 0.235, 0.22, 0.235, -90.0, 90.0) + [0.0, 0.47],
          [0.0, 0.47, 0.28, 0.47] + arc(0.28, 0.735, 0.26, 0.265, -90.0, 90.0) + [0.0, 1.0, 0.0, 0.0],
        ],
      )
    "C" -> Letter(wide: 0.67, strokes: [arc(0.4, 0.5, 0.4, 0.5, -48.0, -312.0)])
    "D" ->
      Letter(
        wide: 0.66,
        strokes: [[0.0, 0.0, 0.2, 0.0] + arc(0.2, 0.5, 0.46, 0.5, -90.0, 90.0) + [0.0, 1.0, 0.0, 0.0]],
      )
    "E" -> Letter(wide: 0.5, strokes: [[0.5, 0.0, 0.0, 0.0, 0.0, 1.0, 0.5, 1.0], [0.0, 0.48, 0.42, 0.48]])
    "F" -> Letter(wide: 0.5, strokes: [[0.5, 0.0, 0.0, 0.0, 0.0, 1.0], [0.0, 0.5, 0.42, 0.5]])
    "G" -> Letter(wide: 0.8, strokes: [arc(0.4, 0.5, 0.4, 0.5, -48.0, -360.0) + [0.46, 0.5]])
    "H" -> Letter(wide: 0.64, strokes: [[0.0, 0.0, 0.0, 1.0], [0.64, 0.0, 0.64, 1.0], [0.0, 0.48, 0.64, 0.48]])
    "I" -> Letter(wide: 0.0, strokes: [[0.0, 0.0, 0.0, 1.0]])
    "J" -> Letter(wide: 0.42, strokes: [[0.42, 0.0] + arc(0.19, 0.76, 0.23, 0.24, 0.0, 160.0)])
    "K" -> Letter(wide: 0.6, strokes: [[0.0, 0.0, 0.0, 1.0], [0.58, 0.0, 0.0, 0.6], [0.2, 0.39, 0.6, 1.0]])
    "L" -> Letter(wide: 0.48, strokes: [[0.0, 0.0, 0.0, 1.0, 0.48, 1.0]])
    "M" -> Letter(wide: 0.8, strokes: [[0.0, 1.0, 0.0, 0.0, 0.4, 0.62, 0.8, 0.0, 0.8, 1.0]])
    "N" -> Letter(wide: 0.64, strokes: [[0.0, 1.0, 0.0, 0.0, 0.64, 1.0, 0.64, 0.0]])
    "O" -> Letter(wide: 0.84, strokes: [arc(0.42, 0.5, 0.42, 0.5, 0.0, 360.0)])
    "P" ->
      Letter(
        wide: 0.54,
        strokes: [[0.0, 1.0, 0.0, 0.0, 0.28, 0.0] + arc(0.28, 0.27, 0.26, 0.27, -90.0, 90.0) + [0.0, 0.54]],
      )
    "Q" -> Letter(wide: 0.84, strokes: [arc(0.42, 0.5, 0.42, 0.5, 0.0, 360.0), [0.54, 0.72, 0.84, 1.04]])
    "R" ->
      Letter(
        wide: 0.56,
        strokes: [
          [0.0, 1.0, 0.0, 0.0, 0.28, 0.0] + arc(0.28, 0.27, 0.26, 0.27, -90.0, 90.0) + [0.0, 0.54],
          [0.28, 0.54, 0.56, 1.0],
        ],
      )
    "S" ->
      Letter(
        wide: 0.56,
        strokes: [arc(0.28, 0.25, 0.26, 0.25, -30.0, -270.0) + arc(0.28, 0.75, 0.28, 0.25, -90.0, 150.0)],
      )
    "T" -> Letter(wide: 0.64, strokes: [[0.0, 0.0, 0.64, 0.0], [0.32, 0.0, 0.32, 1.0]])
    "U" -> Letter(wide: 0.62, strokes: [[0.0, 0.0] + arc(0.31, 0.69, 0.31, 0.31, 180.0, 0.0) + [0.62, 0.0]])
    "V" -> Letter(wide: 0.7, strokes: [[0.0, 0.0, 0.35, 1.0, 0.7, 0.0]])
    "W" -> Letter(wide: 1.0, strokes: [[0.0, 0.0, 0.25, 1.0, 0.5, 0.3, 0.75, 1.0, 1.0, 0.0]])
    "X" -> Letter(wide: 0.64, strokes: [[0.0, 0.0, 0.64, 1.0], [0.64, 0.0, 0.0, 1.0]])
    "Y" -> Letter(wide: 0.66, strokes: [[0.0, 0.0, 0.33, 0.5, 0.66, 0.0], [0.33, 0.5, 0.33, 1.0]])
    "Z" -> Letter(wide: 0.6, strokes: [[0.0, 0.0, 0.6, 0.0, 0.0, 1.0, 0.6, 1.0]])
    "a" -> Letter(wide: 0.56, strokes: [arc(0.28, 0.68, 0.28, 0.32, 0.0, 360.0), [0.56, 0.36, 0.56, 1.0]])
    "b" -> Letter(wide: 0.56, strokes: [arc(0.28, 0.68, 0.28, 0.32, 0.0, 360.0), [0.0, 0.0, 0.0, 1.0]])
    "c" -> Letter(wide: 0.48, strokes: [arc(0.28, 0.68, 0.28, 0.32, -45.0, -315.0)])
    "d" -> Letter(wide: 0.56, strokes: [arc(0.28, 0.68, 0.28, 0.32, 0.0, 360.0), [0.56, 0.0, 0.56, 1.0]])
    "e" -> Letter(wide: 0.56, strokes: [[0.0, 0.68, 0.56, 0.68] + arc(0.28, 0.68, 0.28, 0.32, 0.0, -315.0)])
    "f" ->
      Letter(wide: 0.36, strokes: [arc(0.36, 0.22, 0.2, 0.22, -90.0, -180.0) + [0.16, 1.0], [0.0, 0.36, 0.34, 0.36]])
    "g" ->
      Letter(
        wide: 0.56,
        strokes: [arc(0.28, 0.68, 0.28, 0.32, 0.0, 360.0), [0.56, 0.36] + arc(0.28, 1.1, 0.28, 0.27, 0.0, 145.0)],
      )
    "h" -> Letter(wide: 0.5, strokes: [[0.0, 0.0, 0.0, 1.0], arc(0.25, 0.63, 0.25, 0.27, 180.0, 360.0) + [0.5, 1.0]])
    "i" -> Letter(wide: 0.0, strokes: [[0.0, 0.36, 0.0, 1.0], [0.0, 0.0, 0.0, 0.01]])
    "j" -> Letter(wide: 0.16, strokes: [[0.16, 0.36] + arc(0.0, 1.14, 0.16, 0.22, 0.0, 90.0), [0.16, 0.0, 0.16, 0.01]])
    "k" -> Letter(wide: 0.46, strokes: [[0.0, 0.0, 0.0, 1.0], [0.44, 0.36, 0.0, 0.76], [0.17, 0.6, 0.46, 1.0]])
    "l" -> Letter(wide: 0.0, strokes: [[0.0, 0.0, 0.0, 1.0]])
    "m" ->
      Letter(
        wide: 0.84,
        strokes: [
          [0.0, 0.36, 0.0, 1.0],
          arc(0.21, 0.6, 0.21, 0.24, 180.0, 360.0) + [0.42, 1.0],
          arc(0.63, 0.6, 0.21, 0.24, 180.0, 360.0) + [0.84, 1.0],
        ],
      )
    "n" -> Letter(wide: 0.5, strokes: [[0.0, 0.36, 0.0, 1.0], arc(0.25, 0.63, 0.25, 0.27, 180.0, 360.0) + [0.5, 1.0]])
    "o" -> Letter(wide: 0.58, strokes: [arc(0.29, 0.68, 0.29, 0.32, 0.0, 360.0)])
    "p" -> Letter(wide: 0.56, strokes: [arc(0.28, 0.68, 0.28, 0.32, 0.0, 360.0), [0.0, 0.36, 0.0, 1.37]])
    "q" -> Letter(wide: 0.56, strokes: [arc(0.28, 0.68, 0.28, 0.32, 0.0, 360.0), [0.56, 0.36, 0.56, 1.37]])
    "r" -> Letter(wide: 0.33, strokes: [[0.0, 0.36, 0.0, 1.0], arc(0.26, 0.64, 0.26, 0.28, 180.0, 285.0)])
    "s" ->
      Letter(
        wide: 0.44,
        strokes: [arc(0.22, 0.52, 0.2, 0.16, -30.0, -270.0) + arc(0.22, 0.84, 0.22, 0.16, -90.0, 150.0)],
      )
    "t" -> Letter(wide: 0.34, strokes: [[0.14, 0.08] + arc(0.34, 0.8, 0.2, 0.2, 180.0, 90.0), [0.0, 0.36, 0.34, 0.36]])
    "u" -> Letter(wide: 0.5, strokes: [[0.0, 0.36] + arc(0.25, 0.73, 0.25, 0.27, 180.0, 0.0), [0.5, 0.36, 0.5, 1.0]])
    "v" -> Letter(wide: 0.5, strokes: [[0.0, 0.36, 0.25, 1.0, 0.5, 0.36]])
    "w" -> Letter(wide: 0.76, strokes: [[0.0, 0.36, 0.19, 1.0, 0.38, 0.5, 0.57, 1.0, 0.76, 0.36]])
    "x" -> Letter(wide: 0.48, strokes: [[0.0, 0.36, 0.48, 1.0], [0.48, 0.36, 0.0, 1.0]])
    "y" -> Letter(wide: 0.52, strokes: [[0.0, 0.36, 0.28, 0.98], [0.52, 0.36, 0.14, 1.36]])
    "z" -> Letter(wide: 0.46, strokes: [[0.0, 0.36, 0.46, 0.36, 0.0, 1.0, 0.46, 1.0]])
    "0" -> Letter(wide: 0.6, strokes: [arc(0.3, 0.5, 0.3, 0.5, 0.0, 360.0)])
    "1" -> Letter(wide: 0.22, strokes: [[0.0, 0.2, 0.22, 0.0, 0.22, 1.0]])
    "2" -> Letter(wide: 0.56, strokes: [arc(0.28, 0.28, 0.27, 0.28, 190.0, 390.0) + [0.0, 1.0, 0.56, 1.0]])
    "3" ->
      Letter(
        wide: 0.56,
        strokes: [arc(0.27, 0.25, 0.25, 0.25, -150.0, 90.0) + arc(0.27, 0.75, 0.29, 0.25, -90.0, 150.0)],
      )
    "4" -> Letter(wide: 0.62, strokes: [[0.46, 1.0, 0.46, 0.0, 0.0, 0.7, 0.62, 0.7]])
    "5" -> Letter(wide: 0.56, strokes: [[0.5, 0.0, 0.08, 0.0, 0.04, 0.46] + arc(0.26, 0.68, 0.3, 0.32, -135.0, 140.0)])
    "6" -> Letter(wide: 0.58, strokes: [arc(0.29, 0.68, 0.29, 0.32, 0.0, 360.0), [0.42, 0.0, 0.03, 0.57]])
    "7" -> Letter(wide: 0.54, strokes: [[0.0, 0.0, 0.54, 0.0, 0.16, 1.0]])
    "8" ->
      Letter(wide: 0.56, strokes: [arc(0.28, 0.24, 0.23, 0.24, 0.0, 360.0), arc(0.28, 0.74, 0.28, 0.26, 0.0, 360.0)])
    "9" -> Letter(wide: 0.58, strokes: [arc(0.29, 0.32, 0.29, 0.32, 0.0, 360.0), [0.55, 0.43, 0.16, 1.0]])
    "-" -> Letter(wide: 0.34, strokes: [[0.0, 0.6, 0.34, 0.6]])
    "." -> Letter(wide: 0.0, strokes: [[0.0, 0.99, 0.0, 1.0]])
    _ -> Letter(wide: 0.3, strokes: [])
  end
end

# In degrees, clockwise from the right.
def arc(x: Float, y: Float, wide: Float, high: Float, from: Float, to: Float) -> List[Float]
  steps = ((to - from).abs() / 10.0).ceil()
  (0..steps).to_a.flat_map do |i|
    angle = (from + ((to - from) * i.to_f) / steps.to_f) * 0.0174533
    [x + Math.cos(angle) * wide, y + Math.sin(angle) * high]
  end
end
