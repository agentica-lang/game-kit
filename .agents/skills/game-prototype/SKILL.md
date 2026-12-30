---
name: game-prototype
description: Validates a game idea, in game-kit or in a repo that has it as a submodule, with the least that can be played on an Android phone - rules with tests, simple shapes, basic sound and one short round on agentica-micro. Use when the user wants to try, prototype or sketch a game or a mechanic ("vamos a probar un juego", "validate this idea"), or to make or change the sounds of a prototype. Not for making a 3D model (game-prototype-modeling), for better art, effects or speed in a game that is already fun (game-polish), for the full game (many levels, menus, balance), nor for changes to agentica-micro itself.
---

# Prototype a game

The result is a game on the user's phone that answers one question: is the
idea fun? Everything that does not help to answer it waits. This
skill is for any game: notes on one game go in its `docs/`.

A game has its own repository, with game-kit as a submodule and its `main.agc` in the
root (README of game-kit), and there the recipes take no NAME. The games of a
repository of many, as game-kit, are `games/NAME/`. Paths here are from the folder
of the game.

`games/arena` of game-kit is a small worked example: copy its shape, not its
rules.

## 1. Agree the what and the how first

Draw and code nothing until the user has said yes to a plan of one page:

- **What:** the reference game, what the player has at the start, what they
  touch, what they win and lose, how a match, a level or a run ends, and the numbers.
- **How:** the files, and the shapes or sprites and the sounds, each with its reason.
- **Out:** what this version leaves out.

Ask what look and sound they want, from where the game is seen (the side, above,
behind, free 3D), and if it is played in landscape or upright: the view and the
controls are made for one. A guess here is work thrown away. Then
build in steps that can each be played, and put each one on the phone.

### Work in passes

- Agree the level of detail before starting, for the art as for the rules.
- A pass is small and can be played. Show it early, and stop when it is better
  than before, not when it is perfect.
- Write down what to improve in the next pass. Once the idea is fun, those
  passes follow the skill `game-polish`.

### One review for the whole version

Only in a prototype: when a version has several parts, collect them in one branch
between them and `main`, with `just verify` green at each step and no review for
each part. Review once, when all are in and it can be played, from that branch to
`main`. Fixes of a serious fault get a new reviewer, three passes at most. A game
that is past the prototype has its reviews as `game-polish` says.

## 2. Files

A game is born separated by subject, in the folders that it needs and no more:
a game with no second VM or no sound has no place for it. Arena has one VM: no
`logic/` and no `link.agc`.

| In the folder of the game | Holds |
|---|---|
| `core/` | The whole game as pure functions: `new_world`, `apply(world, order)`, `step(world, dt)`. No screen, no sound, no clock. An order that is not allowed changes nothing. An automatic player goes here too |
| `logic/` | The loop of the second VM: it keeps the world, takes orders and sends the state 30 times a second |
| `link.agc` | The messages between the two VMs. It is of both, so it is in no folder. A copy of `boards/link/link.agc` of agentica-micro with the messages of the game |
| `screen/` | The first VM: what is drawn and touched. It reads the rules, sends the orders of the touches, and never steps the game or decides |
| `sound/` | Which sound goes with which event |
| `main.agc` | The choice of VM (`Link.parent()`), which puts the parts together |
| `smoke.agc`, `smoke.sh` | For `just smoke`, once the automatic player wins: the game plays alone on the phone. Run it before a review (skill `game-phone`) |
| `simulate.agc` | Many matches with no screen, to set the numbers |
| `test/` | One test per rule that matters, and a whole game by the automatic player: a plain way to play wins and a lazy one loses. The meaning of a touch has tests too |
| `docs/` | What is only true of this game: the design of its numbers, the positions on its screen, notes on its art |
| `art/`, `assets/` | The scripts that make images and sounds, and their output, both committed |

In `screen/`, each thing that is drawn has its file (the background, what moves,
the panels), and `play.agc` only has the loop. What a touch in the game means is
in `touch.agc`: pure functions that take the size of the screen and import no
host module, so that they have tests.

`tools/check_imports.agc` says what each folder may import. When that check or
the one of size fails, split by subject.

Start the screen from two packages that draw, and call `Canvas` only for what they
do not have:

- `sprites`: load an image with many cells, and draw one with its foot, tint,
  turn and size in one call.
- `hud`: buttons, panels, small pieces, bars and the box of the end. Copy the
  `Skin` of the README of `packages/hud` and change its colors. The box that is
  drawn is the box that is touched, tied to a side of the screen, so landscape
  and upright come from the same lines.

The other packages of `packages/` (loop, camera, particles, tile map, collisions)
calculate and draw nothing. Look there before writing the same again.

The game says how it ends: a box over it with won or lost, or the score, and
"again". Lose on purpose, without touching anything, to see it.

### Tests of formulas, when the game has them

Some games have rules that multiply each other (speed, grip and weight; attack,
defense and bonuses), and a few examples do not cover them. There, and only there, write laws
with the package `prop`: a sentence that is true for any values, such as "more
grip never makes a turn wider". Fix the seed. The package goes in the root
`agentica.toml` of the project, and then `tools/agentica update` (in the
repository of a game, `game-kit/tools/agentica update`):

```toml
prop = { git = "https://github.com/agentica-lang/packages", tag = "prop-0.5.0", subdir = "prop" }
```

A game with simple rules needs only its normal tests.

## 3. Art

Start with simple shapes: circles, boxes and lines of `Canvas`, one color for each
kind. They are enough to know if the idea is fun, and they change in a minute.
Use Blender in a prototype only when the user asks for it: once the idea is fun,
the art follows `game-polish`.

With Blender, scripts make the models (skill
[game-prototype-modeling](../game-prototype-modeling/SKILL.md)), and
`art/build.py` renders them and writes the atlases with a
`screen/atlas.agc` of cell numbers:

```sh
just model atlas NAME
```

Read [references/art.md](references/art.md) before writing the script of a new
game.

- Render a pale version and color it with the `tint` of `sprite_atlas`: one
  sprite serves all the colors. Render each color only when a part must keep
  its own.
- Look at the atlas image before using it.
- A sprite is sharp when its cell has the pixels that it takes on the screen: dp
  by the density of the phone. At 420 dpi that is 2.625, so 128 pixels are 48.762
  dp. All the images together take at most 17 MiB.
- On a map of tiles, draw them 2% bigger and take them one pixel in from the edge
  of their cell, or thin lines show between them. Render each turn of a tile; do
  not rotate.

## 4. Sound

Write each sound as a Strudel file in `art/sound/`, then:

```sh
just sounds NAME
```

It renders in plain Node, with no browser; music also needs `ffmpeg`. Four
effects and a loop of 16 seconds are enough. Read [references/sound.md](references/sound.md) before
writing or changing a sound: it has recipes and the limits of the phone. You
cannot hear the result: say so, and ask the user.

## 5. Try it

```sh
just verify       # format, types, tests, file sizes and imports
just run NAME     # builds, installs and opens it on the phone
```

`just run` takes no lock and installs the user's game. While other agents share
the phone, or to try it yourself, use a test turn of the skill
[game-phone](../game-phone/SKILL.md).

- Take a screenshot with `adb -d exec-out screencap -p` and look at it, after each
  step. Try both orientations.
- The user may be playing: do not send touches while they are.
- To reach a late state, change a temporary copy of the game, never the game,
  and delete the copy. Install it only as the test app (`just apk NAME aarch64
  test`).
- Give the game a debug box from the start (frames a second, times of both VMs,
  counts). For a claim about speed, run a copy with far more things on the
  screen than the game has and log its numbers.

## 6. Finish

Tell the user what was tried on the phone, what only tests cover, and what
nobody has checked. Ask what they felt while playing: that is the result of the
prototype. If it is fun, `game-polish` makes it better.

## Gotchas

- Only the first VM may call `Canvas` and `Sound`. A `Link.recv` with
  `link.timeout` means nothing yet; any other error means that the other VM is
  over.
- Send with a limit of 0 from the logic: when the pipe is full, the next state
  does.
- Read `Canvas.event()` until `Event.Idle` in each frame, or a drag falls
  behind the finger.
- `Canvas.present` does not wait for the screen to show the frame: move things
  by the clock, and wait for input with `Canvas.wait`.
- The default of a struct field must be a constant: build the first world in
  `new_world()`.
- `AndroidCanvas.vulkan(true)` can answer true and leave a frame to the painter of
  Android later: look in `adb -d logcat` before saying that Vulkan draws.
- A frame has 16.6 ms. Past it the game drops from 60 to 30 at once.
