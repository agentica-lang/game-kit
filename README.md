# game-kit

Packages and tools to make games, 2D or 3D, in
[Agentica](https://github.com/agentica-lang/agentica), with a sample.
The games run on Android with
[agentica-micro](https://github.com/agentica-lang/agentica-micro).

- `packages/`: pure packages that draw nothing and know no screen, `sprites` and
  `hud`, which draw, and `opening`, which draws with the functions that a game
  gives it. Each has a `README.md` with its API.
- `games/`: the sample. A game has its own repository, with this one inside
  ([how](#a-game-in-its-own-repository)).

A game reads the packages in place, so an edit is seen at once. The packages
have no versions of their own: a tag is of the whole repository.

| Package | What it does |
|---|---|
| [game-loop](packages/game-loop) | Fixed-timestep loop with interpolation |
| [camera-2d](packages/camera-2d) | Pan, zoom and visibility |
| [collision-2d](packages/collision-2d) | Boxes, circles, segments and rays |
| [animation](packages/animation) | Sprite clips and tweens |
| [particles-2d](packages/particles-2d) | Particle pool and emitters |
| [pathfinding-2d](packages/pathfinding-2d) | A* over a grid |
| [tilemap](packages/tilemap) | Grid of tiles over an atlas |
| [input](packages/input) | Buttons and sticks of a game controller, from one frame to the next |
| [sprites](packages/sprites) | Draws a cell of an image: size, foot, tint, mirror, turn |
| [hud](packages/hud) | Buttons, panels, bars and the box of the end, drawn and touched with the same boxes |
| [opening](packages/opening) | The opening of the developer: a fuse, a snap and a name, while the game loads |

| Game | What it is |
|---|---|
| [arena](games/arena) | A small demo in 3D: a robot in an arena seen from above |

## Commands

```sh
just verify          # format, types, tests, file sizes and imports
just build arena     # build/arena/main.agcb
just apk arena       # build/arena.apk for a phone
just apk arena x86_64  # the same for an emulator
just apk arena aarch64 test  # build/arena-test.apk, the app of the tests
just bundle arena    # build/arena.aab for Google Play, signed with your key
just run arena       # build, install and open on the connected phone
just smoke NAME      # it plays alone on the phone, and the log is judged
just stress NAME     # crowds of a fixed size on the phone, and the time of each part
just simulate NAME   # many matches with no screen, in a table
```

The last three need files of the game that `arena` does not have: `smoke.agc` and
`smoke.sh`, `stress.agc`, or `simulate.agc`.

A project with `main.agc` in its root is one game. There the recipes take no name:
`just apk`, `just apk aarch64 test`, `just smoke`, `just simulate 3 1`, `just model
icon`. What they build is always called `game`: `build/game.apk`,
`build/game-test.apk`, `build/game.aab`, `build/game/main.agcb`.

The recipes are in `kit.just`. They need the Agentica of `AGENTICA_VERSION`.
`apk`, `bundle`, `run`, `smoke` and `stress` also need a checkout of agentica-micro in
`../agentica-micro` (or `MICRO_DIR`), 0.8.0 or newer and not older
than the `micro` tag of `agentica.toml`, and its Android tools.

Each game is its own app on the phone, with its own store. The file `app`, beside
its `main.agc`, says what is not as in the second column,
one `KEY=value` in each line, with no spaces around the `=` and no comments. These
settings come only from there, not from the `MICRO_APP_*` of the environment:

| Key | Without it | What it is |
|---|---|---|
| `id` | `com.agenticalang.games.NAME`; a game in the root must have it | Another id is another app, with an empty store. It cannot end in `.test`, as those of the tests do |
| `name` | `NAME`, with a capital, or `Game` | The label |
| `orientation` | `any` | `landscape` or `portrait` keeps it that way |
| `version` | the one of agentica-micro | What people see, such as `1.2.0` |
| `code` | `1` | A number, higher in each upload to a store |
| `internet` | `yes` | `no` leaves out the permission for the network |

`just bundle` signs with the key of the store, which stays out of the repository
([how to make one](https://www.agentica-lang.com/agentica-micro/android/)):

```sh
(
  read -rs MICRO_APP_KEY_PASS && export MICRO_APP_KEY_PASS
  MICRO_APP_KEY=~/keys/upload.p12 MICRO_APP_KEY_ALIAS=upload \
    flock /tmp/game-kit-apk.lock just bundle NAME
)
```

All builds write in the one checkout of agentica-micro, so two at a time spoil each
other. `smoke` and `stress` take the lock `/tmp/game-kit-apk.lock` for theirs. The
other recipes take none: put `flock` and that file before them, as here, when
another build may be running. All but `bundle` sign with the debug key.

`icon/`, beside it, is its icon, a `res` folder of Android; without it
the app has the one of Agentica Micro. It needs a `drawable/icon.png`, or a
`drawable/icon.xml` with the names of its two layers, written by hand, as
`just model icon` writes only the layers:

```xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/icon_back" />
    <foreground android:drawable="@drawable/icon_front" />
</adaptive-icon>
```

## A game in its own repository

A game can live in another repository that has this one as a git submodule. Its
recipes, tools and skills are those of here, with no copy, and read the game,
`agentica.toml` and `build/` of that repository. The game is in its root:

```text
main.agc  link.agc  smoke.agc  smoke.sh  stress.agc  simulate.agc  search.agc  app
core/  logic/  screen/  sound/  test/  art/  assets/  icon/  docs/
game-kit/  kit.just  justfile  agentica.toml
```

It has those that it needs. `just imports` refuses any other `.agc` file or folder
with one, but for what git ignores and a folder with its own `agentica.toml`.

```sh
git submodule add https://github.com/agentica-lang/game-kit.git game-kit
ln -s game-kit/kit.just kit.just
cat > justfile <<'END'
kit := "game-kit"

import "kit.just"

default:
    @just --list
END
printf '%s\n' deps/ /build/ /tmp/ node_modules/ > .gitignore
mkdir -p .agents/skills .claude
for skill in game-kit/.agents/skills/*; do
    ln -s "../../$skill" ".agents/skills/$(basename "$skill")"
done
ln -s ../.agents/skills .claude/skills
```

Its `agentica.toml` has the packages that it uses by path, such as
`hud = { path = "game-kit/packages/hud" }`, with `override = true` for those that
have it in the one of here, `micro` with the same tag, and the same `[style]`,
`blank_line_after_end = true`. `game-kit/tools/agentica update` writes its
`agentica.lock`. `just verify` there checks the game, and not the packages nor
the tools. The submodule points to a commit of `main`, a tag when there is one.

A clone needs `--recurse-submodules`, and `actions/checkout` in CI
`submodules: true`.

## Art and sound

Scripts make the images and sounds of a game, and their output is committed, so
only a change to them needs these tools:

```sh
just model look arena  # the pieces of art/models.py, and a check; Blender 4.3
just model atlas NAME  # the images of a 2D game, with its art/build.py
just model icon NAME   # the icon of its app, with its art/icon.py
just model mesh arena robot  # pieces for a 3D game
just sounds arena      # Node 20, Strudel
```

`just sounds` installs [Strudel](https://strudel.cc) apart, from npm, under its own
license, AGPL-3.0: none of its code is in this repository, which is MIT.

## A new game

Make a repository as above, with `main.agc`, the file `app` with its `id=`, and
the folders that the game needs (skill `game-prototype`). Import the screen from
`pkg/micro/boards/android/canvas` and the packages from `pkg/PACKAGE/MODULE`.

The games use the `Canvas` of agentica-micro, so they do not run on the
official `agentica` yet. The packages do, but for the two that draw.
