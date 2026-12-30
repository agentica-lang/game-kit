---
name: game-phone
description: Runs a game of game-kit, or one that has it as a submodule, on the Android phone - installs it, takes screenshots and films, sends touches, makes the game play alone with `just smoke`, and measures frames and milliseconds, one agent at a time and without disturbing the user who plays. Use before any adb command, install or `just run`, and when the user asks to try, install, record or measure a game ("pruébalo en el móvil", "instálalo", "mándame un vídeo", "a cuántos fps va"). Not for making art or effects (game-polish), nor for a crash inside agentica-micro itself.
---

# A game on the phone

The phone is one, and it belongs to the user, who may be playing. So: build
first, take the phone for one short script, and never touch their apps.
The positions and measures of each game are in its `docs/phone.md`.

NAME is the folder of the game in `games/`. A game in the root of its own repository
has none: leave it out (`just smoke`, `just apk aarch64 test`), and what is built is
called `game` (`build/game.apk`, `build/smoke/game/`).

Each game is its own app, and a test turn uses another one, with its own store:

| | Id | Name | APK |
|---|---|---|---|
| The user's game | `com.agenticalang.games.NAME` | The label | `just apk NAME` |
| The test app | `com.agenticalang.games.NAME.test` | The label and "test" | `just apk NAME aarch64 test` |

The label is NAME with a capital. The file `app` of the game can give another id and
label, and in the root it always has the id (`README.md`): look there before you
write an id by hand.

Do not install or uninstall the user's game, nor `com.agenticalang.micro`, the
app of agentica-micro itself, unless the user asks.

Try first the orientation that the user plays in, and then the other. Turn the
phone while the game goes on too.

## Install the merged game

Only when the user asks, in a checkout of `main` that is up to date. The install
keeps the store of the game:

```sh
adb="${ANDROID_HOME:-$HOME/android/sdk}/platform-tools/adb -d"   # -d: never an emulator
$adb start-server
# In the root of its repository: just apk, the id= of `app`, and build/game.apk.
flock /tmp/game-kit-apk.lock just apk NAME
id=com.agenticalang.games.NAME
flock "${PHONE_LOCK:-/tmp/game-kit-phone.lock}" sh -c "
  $adb install --no-incremental -r build/NAME.apk &&
  $adb shell am start -S -n $id/com.agenticalang.micro.MainActivity"
```

Two locks, files in `/tmp` that `flock` makes, keep agents and terminals of one
computer apart: `game-kit-apk.lock` for a build, as all of them write in the one
checkout of agentica-micro, and `game-kit-phone.lock` for the phone. A bare `just
run` takes none: do not use it while other agents share the phone.

## The game alone: `just smoke`

`just smoke GAME` builds `smoke.agc` of the game, one that plays alone, and
gives it one turn on the phone as the test app of GAME. It fails on
a fault in the log, a screen or a game that stops, a text that the touches
should have put in the log, or frames or states of the game a second under the
limits. Run it before a review and after a change to the drawing, the touches,
the loop or the version of agentica-micro; it takes about 3 minutes. Read its
images too: it cannot tell a wrong picture.

A real finger spoils a run, and the script looks for one only before the turn.
When the game stops with no fault, look in `log.txt` for `Power setBoost: 0`
away from the touches of the script: some phones write one for each
touch, and many in a row for a drag. Make the game log why a round was left.

`build/smoke/GAME/` gets the images, a film, `build.txt` and the whole
`log.txt`. A game needs two files for it, beside its `main.agc`:

- `smoke.agc`: the game itself, that starts in a late state, waits some seconds for
  the touches and then lets the automatic player play. Once a second it prints
  `smoke fps=N states=N WORLD`: the frames, the states of the game that the screen
  got (with one VM, its steps), and text that changes while the game goes on. In a
  pause WORLD has ` paused=true`: that second and the one after it do not count for
  the rates.
- `smoke.sh`: the steps of the turn, as below, with the limits and the texts that
  the log must have in its comments:

  ```sh
  # MEDIAN_MIN=50
  # WORST_MIN=40
  # STATES_MIN=20
  # EXPECT=paused=true
  tap 540 1320; sleep 3      # play
  tap 1020 60; sleep 2.5     # pause
  tap 1020 60; sleep 30      # go on
  shot late
  ```

## Crowds: `just stress`

`just stress GAME` builds `stress.agc`, the game with crowds of a
fixed size and no touches, and prints the median, the 95th and the worst time of
each part, the time of the GPU where Android knows it, and the share of a core of
each thread. It judges nothing: compare two runs, old and new. A stage is two
counts and its seconds. The counts are of two kinds of thing, those that the game
wants, such as foes and shots. No example of `stress.agc` ships yet: what it reads
and prints is below.

```sh
just stress NAME normal              # 25 of the first kind and 21 of the second, 15 s
just stress NAME crowd               # 400 and 100, 15 s
just stress NAME                     # both
just stress NAME "200 50 15"         # COUNT COUNT SECONDS; at least 12 s
JAVA=1 just stress NAME normal       # the painter of Android, and not Vulkan
PROFILE=1 just stress NAME crowd     # build/stress/NAME/profile-400-100/vm-*
PROFILE=1 FORMAT=folded just stress NAME crowd  # stacks, for a flame graph
```

The profile makes the program slower: take the times from a run without it.

`stress.agc` reads the asset `stress.txt`, one stage in each line, and draws with
the painter of Android when there is an asset `java.txt`. The script turns the
screen: the program waits until it is in landscape, and only then prints
`stress: ready`. From there the stages run one after another, each for its SECONDS, as the
script measures by the clock. It prints these lines, with the times in
microseconds, and leaves out the first moments of a stage:

```text
stress: vulkan true
stress: ready
stress: 25/21 step rate=30.1
stress: 25/21 step median=520 p95=1500 worst=9900
stress: 25/21 lost=0
stress: end
```

On an error the last line is `stress: end with REASON`: the script shows it and
fails.

## One turn, one script

Build first, then take the phone. `scripts/phone_turn.sh` takes the lock,
installs the test app with an empty store, opens it in portrait, runs your steps,
prints the errors of the log, and always removes the test app and puts back the
rotation and the app that was in front. It refuses an APK that is not a test app.
For landscape, start the steps with `put user_rotation 1; sleep 1`.

```sh
export MICRO_DIR=$(realpath "${MICRO_DIR:-../agentica-micro}")
flock /tmp/game-kit-apk.lock just apk NAME aarch64 test
.agents/skills/game-phone/scripts/phone_turn.sh OUT steps.sh build/NAME-test.apk
```

An APK takes agentica-micro as its checkout is, whatever its branch:
look at `git -C $MICRO_DIR status -sb` before you build, and say in the PR when
it is not `main`. The checkout has to be 0.8.0 or newer. The `micro` tag of
`agentica.toml` is only for the `.agc` modules.

Run it in the background: it can wait 9 minutes for the phone, more than a
command in the foreground may last. Exit 0 means that every step passed, the log
has no fault, the test app is gone and the rotation is back. OUT gets the images,
the films, `log.txt` and `before.txt`, the log from before the turn: a crash
that the user has just seen is there.

After a hard kill (`kill -9`, a lost cable) nothing is put back. Remove the test
app with `adb -d uninstall ID`, and set the rotation by hand with `adb -d shell
settings put system`: `user_rotation` and then `accelerometer_rotation`.

`steps.sh` is read by bash and has `tap X Y` (in pixels), `shot NAME`, `film
SECONDS NAME`, which goes on while the next steps run, and `$app` and
`$activity`, the id and the screen of the test app:

```sh
tap 540 1320; sleep 1      # play (the positions are of your game)
tap 540 74                 # the debug box
film 10 play; sleep 5; shot middle
wait                       # the end of the film
put user_rotation 1; sleep 1; shot landscape
```

The numbers are pixels, here of a screen of 1080x2160 with 2.625 for each dp: `adb
-d shell wm size` and `wm density`, over 160, give those of the phone. Keep the
positions of a game (buttons, places to touch) in its `docs/phone.md`. A
drag is `phone shell input swipe 600 900 300 600 600` (from, to,
milliseconds).

To try a language on Android 13 or newer, change only that of the test app, then start it again:
`phone shell cmd locale set-app-locales "$app" --user 0 --locales pt-BR`

- The script takes the lock (`PHONE_LOCK`, by default `/tmp/game-kit-phone.lock`):
  never put another `flock` around it. The second one waits for the first, and it
  held the phone for 5 minutes. For a command of your own use `flock -o`, so that
  no child keeps the lock.
- A turn lasts about two minutes at most: the steps
  are stopped at 100 seconds.
- The script stops when a finger touched the screen in the last 30 seconds: the
  user may be playing. The taps of adb do not count. It also stops when the
  phone is locked: ask the user to unlock it, or use the emulator.
- Never wait with `pgrep -f NAME` inside a lock: it finds itself, and it held
  the phone for 10 minutes. Wait for a PID or a file.
- Read a film frame by frame for what lasts under half a second:

```sh
ffmpeg -ss 4 -i play.mp4 -vf "fps=30,scale=320:-1,tile=8x7" -frames:v 1 f.png
```

## When the phone cannot be used: the emulator

For how the game looks and what a touch does, when the phone is locked, away or
in the user's hands. It draws with the processor and plays no sound: say nothing
about speed or sound from it, and do not run `just smoke` there, whose limits are
of the phone. It needs its own APK:

```sh
flock /tmp/game-kit-apk.lock just apk NAME x86_64 test
.agents/skills/game-phone/scripts/emulator.sh \
  .agents/skills/game-phone/scripts/phone_turn.sh OUT steps.sh build/NAME-test.apk
```

It starts the virtual device `agentica35`, or the one that `AVD` names: an x86_64
image that you make once with `avdmanager`. `SIZE` is its screen, 1080x2160 with
none: give the one of the phone, and the same positions work. It takes about 40
seconds, and is unlocked. A second run waits for the first. It keeps nothing, and
stops when the command ends. A stop by a signal can take two minutes, for the
cleanup of the command; after a hard kill, stop it with
`adb -s emulator-5580 emu kill`. While it is up, a bare `adb` does not know which
device to use: write `adb -d` for the phone. For a phone on Wi-Fi, set
`ANDROID_SERIAL` (the scripts and `just run` take it) and leave out `-d`.
An APK for a phone fails there with
`INSTALL_FAILED_NO_MATCHING_ABIS`, and `build/NAME-test.apk` is now the one of
the emulator: build again before you install on the phone.

## The showcase: everything on one screen

When the user wants to see all the pieces, effects and sounds, the game shows
them too slowly. Make a showcase: a copy of the game, as in
[references/measure.md](references/measure.md), whose first
state already has one of each piece at work, and nothing that ends it.

- Change only what the logic starts from and what it adds at each step. The rules
  and the drawing stay the ones of the game, or it shows another game.
- Build the first state with the orders of the rules, and run it first with no
  screen: every piece is there and does its work.
- Tell the user which piece is where, and what to look and listen for.
- The user needs time to look, so it is not a turn of `phone_turn.sh`. Install it
  and hold the lock, for one hour at most, so that no turn of another agent takes
  its place (the others give up after 9 minutes: tell them). `$adb` is the one of
  the first section:

  ```sh
  # In the root of its repository: the id= of `app`, and build/game-test.apk.
  id=com.agenticalang.games.NAME
  (exec 9>>"${PHONE_LOCK:-/tmp/game-kit-phone.lock}"; flock -w 540 9 || exit 1
   $adb install --no-incremental -r build/NAME-test.apk 9>&- &&
   $adb shell am start -S -n $id.test/com.agenticalang.micro.MainActivity 9>&- || exit 1
   exec sleep 3600) & echo $! >/tmp/game-kit-showcase.pid
  ```

  When the user has finished, `kill "$(cat /tmp/game-kit-showcase.pid)"` and
  `$adb uninstall $id.test`.

## Read when needed

| Read | Before |
|---|---|
| [references/measure.md](references/measure.md) | saying anything about speed, or making a copy to see a late state or a crowd |

## Write a check that can fail

`just smoke` said OK to a dead game: it looked at something on the screen
that moves by the clock, while the logic was stopped. For a new check or limit:

- Ask what still moves when the thing that it guards is dead.
- Break the game on purpose once for each verdict, and read what it says.
- Try it on saved logs, with a case just under and one just over each limit.
- Run what reads numbers with `LC_ALL=C`: `awk` in Spanish reads 3.9 as 3.
