---
name: game-polish
description: Takes a game of game-kit, or one that has it as a submodule, that is already fun to a better one, pass by pass - what each pass takes and how it is reviewed, animated sprites and their atlas, effects, sound and speed on an Android phone. Use when the user wants better graphics in general, more life, effects, or fewer slow frames in a game that can be played ("mejora los gráficos", "que se vea más animado", "va lento con muchos enemigos", "la siguiente pasada"). Not for a new game or mechanic (game-prototype), nor for the shape or the detail of a model (game-prototype-modeling for a simple one, game-polish-modeling for its final quality), nor for changes to agentica-micro itself.
---

# Make a game better, in passes

A pass leaves the game better than before, and it can be played. What is still
weak goes to the next pass: no pass has to be final.

This skill is for any game. What is only true of one game (its models, the
positions on its screen, what was measured in it) is in its `docs/`: read
it before a pass, and write there what the pass teaches about that game.
Paths are from the folder of the game: the root of its own repository, where the
recipes take no NAME, or `games/NAME/`.
The numbers here come from a tower defense made with this kit, on a middle phone of
2018 (1080x2160): use them as a start and measure your own.

## 1. Agree before making

Ask the user, before any model or code:

- **The concept** of each thing: what it is, its outline, its main color.
  Detail comes after: a detailed model of the wrong thing is thrown away.
- **The look and the level of detail.** Basic and lively beats film quality,
  and a moving clip says more than fine materials.
- **What moves**, and how: how it goes, acts, is hit and ends.
- **The orientation** that they play in, if the game does not say it yet.

Put each question as a simple choice: 2 or 3 options, one recommended, with what
it costs. Then show **one sample image and one moving clip**, at game size, on
the real background, beside the art of today. Make nothing more until the user says
yes to them.

## 2. One pass

1. Pick little: what the user noticed while playing, or the first of the open
   issues.
2. Make it rough in all its directions and frames, and look at them together.
   Polish later, and only what shows at game size.
3. Show it at once, as an image or a clip of some seconds. Two rounds after that
   are enough: stop when it is better, not when it is perfect.
4. Put it in the game, on the phone, first in the orientation that the user
   plays in, and then in the other.
5. Do the checks of section 4, then the review, then merge.
6. Install the merged game, a build of `main`, and let the user play. Ask what
   they noticed, and write what is weak as issues.

Install it as the skill [game-phone](../game-phone/SKILL.md) says.

Keep the names of the cells, and their sizes when the shape allows it: then
better art takes the place of the old one and the game does not change. Leave
the numbers of `core/` alone: the drawing decides nothing.

Keep the parts of the game apart: a rule has no host, the screen reads the rules
and sends orders, and sound has its own folder. A new effect, panel or debug box
is a new file of `screen/`, not more lines of the file that draws all. Draw it with
`packages/sprites` and `packages/hud`; what a second game would need too goes in
them, and the look stays in the `Skin` of the game. `just
verify` checks who imports whom and the size of each file (skill
`game-prototype`, section 2).

## 3. How the work is run

- A **coordinator** talks with the user and writes the briefs. It does not
  implement.
- **At most two agents** work at once, reviewers included. Each implementer has
  its own git worktree, branch and issue, and links the PR to the issue.
- An implementer keeps an **experience log** while it works, not from memory at
  the end: what it tried with its values, what it saw, what failed with the
  exact error, and what was measured against what is opinion. The skills are
  made from these logs.
- Each review pass has a **new reviewer**, with the code and not your opinion of
  it. At most three passes. The fixes of a pass go in one batch.
- A change past about 900 lines, without generated files, is two PRs, one on top
  of the other. Each one holds alone.
- The coordinator merges, if the user has agreed to that.
- **One phone, one turn at a time**, under a lock, as one script. The
  skill `game-phone` says how.
- `just apk` builds in the one checkout of agentica-micro, so it needs a lock
  too: `flock /tmp/game-kit-apk.lock just apk NAME`. A worktree that is not
  beside agentica-micro needs `MICRO_DIR`. Build before you take the phone.

## 4. Before asking for a review

Run `just smoke NAME` (skill `game-phone`).

The rules have tests, and so does what a touch in the game means (`screen/touch.agc`).
The drawing and the buttons have none, and the reviews found their
faults in what is seen and touched. Look for these on purpose:

- **What is drawn over what:** two things at the same depth, and one that hides
  another. Make the order a pure function, with a test for the tie.
- **Compare with the version before**, and not only what you changed. A number
  that surprises is a finding until it is explained: a difference of 1.0 in one
  cell was a lost shadow, and was taken for one pixel of an edge.
- **Put things together:** the largest ones side by side and one behind another,
  with all their marks. What hides a thing hides its marks, and may take its touch.
- **Pause, and end the game, with effects in the air.** Particles went on in
  pause.
- **Ask of each call that waits or queues:** what if it comes in every frame?
- **Is every cell drawn?** A quarter of the image memory was once a walk
  in a direction that the game never showed.
- **Is the same fault next door?** A fix for one sprite was missing in the other
  sprite of the same image.
- Put the old fault back once, to see that a new check does fail.

Say in the PR what was seen on the phone, what only a doctored copy showed, and
what nobody has checked.

## 5. Read when needed

| Read | Before |
|---|---|
| [../game-prototype-modeling/SKILL.md](../game-prototype-modeling/SKILL.md) | making or changing a model: the commands, the joints and the check |
| [../game-polish-modeling/SKILL.md](../game-polish-modeling/SKILL.md) | raising a model to its final quality, or an icon |
| [references/art.md](references/art.md) | changing a render, its light or an atlas |
| [references/drawing.md](references/drawing.md) | drawing a new sprite or effect in the game, or one larger than its place |
| `../game-phone/SKILL.md` | trying it on the phone, or saying anything about speed |
| `../game-prototype/references/sound.md` | making or changing a sound |

Sound: a person must hear it, no log can tell. Music is one OGG that
`Sound.play_music` loops; effects are clips.

## Not covered yet

Nobody has done these, so there is no recipe: more levels or maps, the balance
of a long game, menus, and new ground. Agree them
with the user as in section 1, keep a log, and add here what the work proves.
