# opening

`opening` is what shows before the first screen of a game: a spark runs along a fuse, and at its end the name of the developer lights up, with a snap. It takes 2.5 seconds, a touch ends it, and the game loads its images and sounds meanwhile.

It draws with the functions that the game gives it, so it needs no screen and its times have tests.

## Use it

1. Add `opening = { path = "game-kit/packages/opening" }` to `agentica.toml`, and run `agentica update`.
2. Copy the sound: `cp game-kit/packages/opening/assets/opening.ogg assets/`, from the folder of the game. Only its `assets/` go into its app. Play it as music: it takes none of the 16 clips.
3. Call it before the first screen:

```text
import {AndroidCanvas as Android, Canvas} from "pkg/micro/boards/android/canvas"
import Opening from "pkg/opening/opening"

screen = Opening.Screen(
  width: -> { Canvas.width() },
  height: -> { Canvas.height() },
  fill: ->(color) { Canvas.rect(0.0, 0.0, Canvas.width(), Canvas.height(), 0.0, color) },
  line: ->(x1, y1, x2, y2, wide, color) { Canvas.line(x1, y1, x2, y2, wide, color) },
  circle: ->(x, y, radius, color) { Canvas.circle(x, y, radius, color) },
  present: -> { Canvas.present() },
  # Reads the events, and says whether there was an Event.Down or an Event.Back.
  touched: -> { touched?() },
  wait: ->(ms) { Canvas.wait(ms) },
  now: -> { Time.monotonic_ms() },
  # In the part `sound`: Sound.play_music("opening.ogg", 0.9, false) and Sound.stop_music().
  play: -> { Audio.play_opening() },
  stop: -> { Audio.stop_opening() },
)
# The letters are slow with no Vulkan. A false may only be too early, so it asks again, for a second at most.
images = ->(all: Loaded) {
  since = Time.monotonic_ms()
  while not Android.vulkan(true) and Time.monotonic_ms() - since < 1000
    Canvas.wait(50)
  end

  all.with(art: some(load_art()))
}
loaded = Opening.run(screen, effects, SKY, Loaded(), [images, meshes, clip, clip], name: "Your Studio")
```

`effects` is whether the player wants sounds, and `SKY` the color of the first frame of the game, where the picture goes.

Each step takes what is loaded so far and gives it with something more. All of them run once and in order, also after a touch. The first one runs before the spark, with the fuse on the screen: put there the Vulkan of the example, and what takes long. The next ones run in the half second when the name is still: four or so of 0.1 s fit, and the rest run at the end, with the game waiting behind the color `SKY`. The touches until then are read and dropped, so none is for the first screen.

## The name

`name` is what lights up. `src/letters.agc` has `A` to `Z`, `a` to `z`, the digits, `-` and `.`: any other character, such as a space, leaves its place empty. The size comes from the width of the name, so a long one is smaller.

To add a letter, give its width and its strokes, each a list of points `x, y`, where 0.0 is the top of a capital, 0.36 the one of a small letter and 1.0 the foot; `arc` gives the points of a curve, in degrees, clockwise from the right. Put it in the `ALPHABET` of the tests too.

## The sound

`art/opening.strudel` is its source. In the folder of this package, with the first line only once:

```sh
npm ci --prefix ../../.agents/skills/game-prototype/scripts --ignore-scripts
node ../../.agents/skills/game-prototype/scripts/strudel.mjs art/opening.strudel assets/opening.ogg
```

The snap is at 1.0 s of it and at 1.2 s of the picture, as the music of a phone starts a moment late.
