# Copies and speed

## A doctored copy

To see a late state or a crowd, change a copy and never the game:

```sh
# COPY: an absolute path outside of the repository
mkdir COPY
git ls-files -z --recurse-submodules | tar --null -T - -c | tar x -C COPY
cd COPY && flock /tmp/game-kit-apk.lock just apk NAME aarch64 test
```

It needs `MICRO_DIR`, as in [the skill](../SKILL.md). Start it late in
`new_world`, and give orders with `Rules.apply` in `logic/logic.agc`. Slow
down what is too short to catch (a jump, a shot): with a flight of 2 s and not 0.3,
a pause in the air is easy. Say in the PR what came from a copy, and delete it.

## Speed

Measure before you choose what to change: the pipe between the two VMs was the
main suspect, and it was 2% of the frame.

- Compare **milliseconds of work**, then frames a second. `Canvas.present` waits
  only while the frame before still waits for the screen, so the work of a frame
  may hold that wait: a frame time near 16.6 ms is not all Agentica code.
- Fix the number of things on the screen in each phase of the test. If it grows with time,
  count and time are mixed. Drop the part that crosses a change of phase.
- Mark the phases of a frame with `Time.monotonic_ns()` (2 us each) in a list,
  and print one line each 2 seconds.
- Run old and new as A B A B, and watch a part that must not change. Runs repeat
  within 2%.
- The longest frame matters too, and one screenshot is one second: take three.
- `adb -d shell dumpsys gfxinfo PACKAGE framestats` gives the time of the GPU with
  no change to the app.
- A log line that names a cause may lie. "Vulkan fell back" was once a frame
  with more texts than it takes, refused before any call to Vulkan.

Look first for work that is done for each thing in each frame, and for what a
table can hold: to find the place of each of 200 units on its road and draw it was
once more than half of a frame. Write what you measure in the `docs/` of the
game.
