## The opening of the developer: a spark runs along a fuse, and at its end the name lights up, with a snap. A touch
## ends it. The game loads what it needs next meanwhile, while the picture is still.

import Letters from "letters"

# The width of the light around the letters while they are hot, in parts of their height.
HOT_THICK = 0.6

## What the opening needs from the game. Positions and sizes are those of `width` and `height`, colors 0xAARRGGBB.
struct Screen
  width: Fn[Float]
  height: Fn[Float]
  # A color over all of the screen.
  fill: Fn[Int, Void]
  # From a point to another one with round ends, then the width and the color.
  line: Letters.Line
  # Its middle, its radius and the color.
  circle: Fn[Float, Float, Float, Int, Void]
  # Shows what was drawn, and starts the next frame, empty.
  present: Fn[Void]
  # Whether there was a touch since the last time.
  touched: Fn[Bool]
  # So many milliseconds, or less when there is a touch.
  wait: Fn[Int, Void]
  # Milliseconds, from any start.
  now: Fn[Int]
  # Start and end the sound `opening.ogg`.
  play: Fn[Void]
  stop: Fn[Void]
end

## Shows `name`, that of the developer, once. Each of `steps` works on `load`, once and in order, also when a touch
## ends it: the result has all of them. The first one runs before the spark, and the next ones, better of 0.1 s or
## less, while the name is still; those that do not fit, at the end. `after` is the color of the first frame of the
## game, where the picture goes.
def run[T](screen: Screen, sound: Bool, after: Int, load: T, steps: List[Fn[T, T]], name: String) -> T
  word = Letters.word(name)
  show(screen, word, after, 0.0)
  load = steps.take(1).reduce(load, ->(all, step) { step.call(all) })
  steps = steps.drop(1)
  if sound
    screen.play.call()
  end

  start = screen.now.call()
  now = 0.0
  still = false
  touched = screen.touched.call()
  while now < END and not touched
    if now < STILL or now >= LEAVES
      show(screen, word, after, now)
    elsif not still
      show(screen, word, after, STILL)
      still = true
    elsif steps.empty? or now > LEAVES - STEP
      screen.wait.call(PAUSE)
    else
      load = steps[0].call(load)
      steps = steps.drop(1)
    end

    now = (screen.now.call() - start).to_f / 1000.0
    touched = screen.touched.call()
  end

  if sound
    screen.stop.call()
  end

  if not touched
    screen.fill.call(after)
    screen.present.call()
  end

  load = steps.reduce(load, ->(all, step) { step.call(all) })
  # A second touch of now is not for the first screen of the game.
  _ = screen.touched.call()
  load
end

## The height of the letters, a little larger while they are hot, from 1.0 to 0.0.
def high(w: Float, h: Float, word: List[Letters.Letter], heat: Float) -> Float
  [h * 0.2, (w * 0.76) / Letters.wide(word)].min.unwrap! * (1.0 + 0.12 * heat * heat)
end

private

# In seconds: the spark starts, when the sound is heard, it is at the end of the fuse, nothing moves, the picture
# leaves, and it is over.
LIT = 0.2
SNAP = 1.2
STILL = 1.83
LEAVES = 2.33
END = 2.5
# What a step can take: none starts later than this before the picture leaves.
STEP = 0.1
# For the wait while nothing moves, in ms.
PAUSE = 16
# The one around them when they are cold.
THICK = 0.44

NIGHT = 0xFF1C100C
WARM = 0xFFFF7A1E
ROPE = 0xFF8A6A48
ROPE_DARK = 0xFF4A3222
ASH = 0xFF38241A
EMBER = 0xFFFF9A2E
HOT = 0xFFFFF6DC
CREAM = 0xFFFFE9C4
EDGE = 0xFFF27A1A
DEEP = 0xFF8A3208
PIECES = 44
GLOW = 14

struct Point
  x: Float
  y: Float
end

# One frame, of this moment.
def show(screen: Screen, word: List[Letters.Letter], after: Int, now: Float) -> Void
  w = screen.width.call()
  h = screen.height.call()
  screen.fill.call(NIGHT)
  if now < SNAP
    burn(screen, w, h, now)
  else
    light(screen, word, w, h, now - SNAP)
  end

  if now > LEAVES
    screen.fill.call(faded(after, (now - LEAVES) / (END - LEAVES)))
  end

  screen.present.call()
end

# A place of the fuse, from 0.0 at the edge of the screen to 1.0 at the middle of the name.
def on_fuse(w: Float, h: Float, part: Float) -> Point
  sway = Math.sin(part * 7.2 + 0.5) * (1.0 - part) * h * 0.17
  Point(x: w * (part * 0.54 - 0.04), y: h * (0.5 + 0.16 * (1.0 - part)) + sway)
end

# How far the spark is: a little faster at the end.
def burnt(now: Float) -> Float
  part = ((now - LIT) / (SNAP - LIT)).clamp(0.0, 1.0)
  part * (0.8 + 0.2 * part)
end

def burn(screen: Screen, w: Float, h: Float, now: Float) -> Void
  part = burnt(now)
  spark = on_fuse(w, h, part)
  if now >= LIT
    glow(screen, spark.x, spark.y, h * 0.6, 0.34)
  end

  before = on_fuse(w, h, 0.0)
  for i in 1..PIECES
    at = i.to_f / PIECES.to_f
    there = on_fuse(w, h, at)
    if at <= part
      screen.line.call(before.x, before.y, there.x, there.y, 2.4, ASH)
    else
      from = before
      if (i - 1).to_f / PIECES.to_f < part
        from = spark
      end

      screen.line.call(from.x, from.y, there.x, there.y, 7.0, ROPE_DARK)
      screen.line.call(from.x, from.y, there.x, there.y, 4.6, ROPE)
    end

    before = there
  end

  # The threads of the rope.
  for i in 0...(PIECES * 2)
    at = (i.to_f + 0.5) / (PIECES.to_f * 2.0)
    if at > part
      one = on_fuse(w, h, at)
      screen.line.call(one.x - 1.6, one.y + 2.0, one.x + 1.6, one.y - 2.0, 1.2, ROPE_DARK)
    end
  end

  return if now < LIT
  # What it has just burnt still glows.
  for i in 0...10
    back = part - i.to_f * 0.006
    if back > 0.0
      one = on_fuse(w, h, back)
      screen.circle.call(one.x, one.y, 2.6 - i.to_f * 0.2, faded(WARM, 1.0 - i.to_f * 0.1))
    end
  end

  trail(screen, w, h, now)
  beat = 1.0 + 0.25 * Math.sin(now * 71.0)
  turn = (now * 30.0).floor()
  for i in 0...7
    angle = noise(i + turn * 7) * 6.283
    long = (9.0 + 11.0 * noise(i * 3 + turn)) * beat
    screen.line.call(spark.x, spark.y, spark.x + Math.cos(angle) * long, spark.y + Math.sin(angle) * long, 1.8, EMBER)
  end

  screen.circle.call(spark.x, spark.y, 6.5 * beat, EMBER)
  screen.circle.call(spark.x, spark.y, 4.0 * beat, HOT)
end

# The sparks that jump from the fuse and fall.
def trail(screen: Screen, w: Float, h: Float, now: Float) -> Void
  for i in 0...70
    born = LIT + (i.to_f / 70.0) * (SNAP - LIT)
    age = now - born
    lasts = 0.18 + 0.28 * noise(i * 5)
    if age > 0.0 and age < lasts
      fly(screen, on_fuse(w, h, burnt(born)), noise(i) * 6.283, 60.0 + 150.0 * noise(i * 7), age, lasts)
    end
  end
end

def fly(screen: Screen, from: Point, angle: Float, speed: Float, age: Float, lasts: Float) -> Void
  x = from.x + Math.cos(angle) * speed * age
  y = from.y + Math.sin(angle) * speed * age + 260.0 * age * age
  left = 1.0 - age / lasts
  tail = 0.03
  screen.line.call(
    x,
    y,
    x - Math.cos(angle) * speed * tail,
    y - (Math.sin(angle) * speed + 520.0 * age) * tail,
    0.8 + 1.8 * left,
    mixed(WARM, HOT, left),
  )
end

# After the snap: the flash, the name that cools, and its sparks.
def light(screen: Screen, word: List[Letters.Letter], w: Float, h: Float, since: Float) -> Void
  heat = (1.0 - since / 0.55).clamp(0.0, 1.0)
  glow(screen, w / 2.0, h / 2.0, h * (0.85 + 0.25 * heat), 0.14 + 0.5 * heat)
  size = high(w, h, word, heat)
  Letters.draw(
    screen.line,
    word,
    w / 2.0,
    h / 2.0,
    size,
    THICK + (HOT_THICK - THICK) * heat,
    mixed(0xFF3A1A0C, DEEP, heat),
  )

  Letters.draw(screen.line, word, w / 2.0, h / 2.0, size, 0.33, mixed(EDGE, 0xFFFFC860, heat))
  Letters.draw(screen.line, word, w / 2.0, h / 2.0, size, 0.19, mixed(CREAM, HOT, heat))
  for i in 0...60
    lasts = 0.3 + 0.3 * noise(i * 5 + 1)
    if since < lasts
      angle = noise(i + 100) * 6.283
      from = Point(x: w / 2.0 + Math.cos(angle) * size * 2.2, y: h / 2.0)
      fly(screen, from, angle, 140.0 + 420.0 * noise(i * 11), since, lasts)
    end
  end

  white = (1.0 - since / 0.16).clamp(0.0, 1.0)
  if white > 0.0
    screen.fill.call(faded(HOT, white * 0.85))
  end
end

# A warm light on the dark: many full circles, from the largest one, so that no edge shows.
def glow(screen: Screen, x: Float, y: Float, radius: Float, strong: Float) -> Void
  for i in 0...GLOW
    near = i.to_f / GLOW.to_f
    screen.circle.call(x, y, radius * (1.0 - near), mixed(NIGHT, WARM, strong * near * near))
  end
end

# The same number for the same seed, 0.0 to 1.0.
def noise(seed: Int) -> Float
  wild = Math.sin(seed.to_f * 12.9898 + 4.1) * 43758.5453
  wild - wild.floor().to_f
end

def faded(color: Int, alpha: Float) -> Int = (alpha.clamp(0.0, 1.0) * 255.0).round() * 0x1000000 + color % 0x1000000

def mixed(from: Int, to: Int, part: Float) -> Int
  found = 0xFF
  for unit in [0x10000, 0x100, 1]
    a = ((from / unit) % 256).to_f
    b = ((to / unit) % 256).to_f
    found = found * 256 + (a + (b - a) * part).round()
  end

  found
end
