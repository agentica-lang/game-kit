# game-kit

Packages (`packages/`) and tools (`tools/`) to make games, 2D or 3D, in Agentica,
with a sample (`games/`). `README.md` has the list and the commands; run
`just verify` before a push. Read the skill of `.agents/skills/` that fits before
you start:

| Skill | For |
|---|---|
| `game-prototype` | a new game or mechanic, with the least that can be played; sounds |
| `game-prototype-modeling` | a simple 3D model with Blender, fast, with `just model`: its shape, flat colors and a check |
| `game-polish-modeling` | a model at its final quality: detail, materials, painted shade, look-alikes, budgets, the icon |
| `game-polish` | passes, animated sprites, effects, sound and speed in a game that is already fun |
| `game-phone` | anything on the phone: install, screenshots, `just smoke`, speed |

Before writing `.agc` code load two skills of the Agentica repository:
[agentica-programming](https://github.com/agentica-lang/agentica/tree/master/skills/agentica-programming) and
[agentica-code-guidelines](https://github.com/agentica-lang/agentica/tree/master/skills/agentica-code-guidelines).

- A package is pure: it imports no host module (`Canvas`, `Sound`, `Store`) and
  no other package. The game holds the glue. Only `packages/sprites` and
  `packages/hud` draw: they import `Canvas` from the package `canvas`, and what
  they calculate is in a file with no host, with tests.
- A game has its files by part: `core/` (rules, pure), `logic/`, `screen/`,
  `sound/`, and its programs beside them. The screen only reads the rules and
  sends orders. `tools/check_imports.agc` has what each part may import.
- A file of a game or a package has at most 500 lines of code
  (`tools/check_file_size.agc`). A new cap, a higher one or an exclusion needs
  the owner's OK.
- A failure of these two checks (`just imports`, `just size`) asks for a better
  separation: split by subject, never squeeze lines.
- A game may live in its own repository, with this one as a submodule
  (`README.md`). So the recipes (`kit.just`), tools and scripts find what is of
  the kit from their own place, and the game, `build/` and `agentica.toml` from the
  folder that `just` runs in. A project with `main.agc` in its root is one game, and
  any other one has `games/NAME/`: `one` of `kit.just` is the only place that asks.
  `tools/test/project_test.agc` has both.
- Packages are `path` dependencies of the root `agentica.toml`: no versions, no
  changelogs; a tag is of the whole repository. A change to a package updates
  the games that use it in the same PR. When a call changes, the PR says so: a
  game in another repository meets it when it moves its submodule.
- A new package gets a `README.md`, a test in `test/`, a line in the root
  `agentica.toml` and a row in `README.md`.
- `AGENTICA_VERSION` is the version that builds the games. The VM of the `micro`
  tag must read its bytecode: the same format, from the version that
  agentica-micro pins on. `canvas` has the tag that `micro` takes it with: when a
  new `micro` tag moves it, move it in the root and in the packages that draw
  (`agentica update` in the folder of each one).
- Nothing here covers `smoke.sh`, `stress.sh` nor `just simulate`, and no example of
  their programs ships yet: try a change to them from a game that has them.
- Skills are for any game. What is only true of one game (its design, models,
  screen positions, measures) goes in the `docs/` of that game.
- Every bare `end` is followed by an empty line. Few comments.
