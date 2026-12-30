#!/usr/bin/env bash
# `just smoke GAME`: GAME plays alone on the phone, and the log is judged.
#   smoke.sh GAME
# smoke.agc of the game is the program that plays alone. While it plays it
# prints once a second `smoke fps=N states=N WORLD`: the states of the game that
# the screen got in that second, and text that changes while the game goes on.
# Its smoke.sh has the steps of phone_turn.sh, and as comments its limits
# and the text that the log must have: MEDIAN_MIN=N, WORST_MIN=N (frames a
# second), STATES_MIN=N (median of the states) and EXPECT=TEXT.
# It plays as the test app of GAME, which is removed at the end: the app of the
# owner and its store are not touched.
# Needs `agentica`, `micro_dir` and `place`, the folder of the game, from the
# recipe. Leaves build/smoke/GAME/.
set -euo pipefail
[ $# = 1 ] || { sed -n '2,13p' "$0" >&2; exit 2; }
game=$1
# The project that `just` runs in, and not the kit, which can be a submodule of it.
root=$PWD
scripts=$(cd "$(dirname "$0")" && pwd)
# Both builds change their folder.
micro_dir=$(realpath "$micro_dir")
steps=${place}smoke.sh
[ -f "$steps" ] && [ -f "${place}smoke.agc" ] ||
    { echo "smoke $game: it needs ${place}smoke.agc and $steps" >&2; exit 2; }
setting() { sed -n "s/^# $1=//p" "$steps"; }
median_min=$(setting MEDIAN_MIN)
worst_min=$(setting WORST_MIN)
states_min=$(setting STATES_MIN)
[ -n "$median_min" ] && [ -n "$worst_min" ] && [ -n "$states_min" ] ||
    { echo "$steps needs MEDIAN_MIN, WORST_MIN and STATES_MIN" >&2; exit 2; }

dir=$root/build/smoke/$game
rm -rf "$dir"
mkdir -p "$dir/program"
"$agentica" compile "${place}smoke.agc" -o "$dir/program/main.agcb"
[ ! -d "${place}assets" ] || cp -R "${place}assets" "$dir/program/"
# The checkout of agentica-micro is shared, so the build takes the lock.
export micro_dir dir root game
# Whatever the end, its last line says what agentica-micro was built.
trap 'grep "^agentica-micro: " "$dir/build.txt" || true' EXIT
flock /tmp/game-kit-apk.lock bash -euo pipefail -c '
    echo "agentica-micro: $(git -C "$micro_dir" rev-parse --abbrev-ref HEAD) $(git -C "$micro_dir" rev-parse --short HEAD)"
    MICRO_DIR=$micro_dir just --justfile "$root/justfile" _pack "$game" "$dir/program/main.agcb" test aarch64 "$dir/smoke.apk"
' >"$dir/build.txt" 2>&1 || { tail -n 20 "$dir/build.txt" >&2; echo "smoke $game: FAIL: the build" >&2; exit 1; }

# The end is the same for each game: two images that must differ, as a game
# that plays moves, and the time of the end in the log.
{
    cat "$steps"
    echo 'shot end_1; sleep 2; shot end_2'
    echo 'phone shell log -t smoke end'
} >"$dir/steps.sh"
turn=0
"$scripts/phone_turn.sh" "$dir" "$dir/steps.sh" "$dir/smoke.apk" || turn=$?

log=$dir/log.txt
# No end in the log: the turn did not get to the game, and it has said why.
if ! grep -q ' smoke *: end' "$log" 2>/dev/null; then
    echo "smoke $game: FAIL: the run did not finish" >&2
    exit 1
fi

failed=0
fail() {
    echo "smoke $game: FAIL: $1" >&2
    failed=1
}
[ $turn = 0 ] || fail "a fault or a step that failed, see above and $log"
if cmp -s "$dir/end_1.png" "$dir/end_2.png"; then
    fail "the screen stopped: end_1.png and end_2.png are the same"
fi
while IFS= read -r text; do
    grep -F -q -- "$text" "$log" || fail "the log has no \"$text\""
done < <(setting EXPECT)

# The longest time with no measure, the end being the last one, and with the
# same world, both in ms. The first two measures have the loading of the game,
# and they do not count for the rates. In another locale than C, awk may read
# 12.7 as 12.
read -r count gap still <<<"$(LC_ALL=C awk '
    / smoke fps=| smoke *: end/ {
        split($2, t, ":")
        now = t[1] * 3600 + t[2] * 60 + t[3]
        if (seen && now < last) now += 86400
        if (seen && now - last > gap) gap = now - last
        seen = 1
        last = now
        if (/ smoke fps=/) {
            count++
            text = $0
            sub(/.* smoke fps=[0-9]+ states=[0-9]+/, "", text)
            if (text != world) {
                world = text
                since = now
            } else if (now - since > still) still = now - since
        }
    }
    END { printf "%d %.0f %.0f\n", count, gap * 1000, still * 1000 }
' "$log")"
# The measures of one field, the lowest first.
seconds() { echo "$(($1 / 1000)).$(($1 % 1000 / 100))"; }
# A game draws less in its pause: a second with `paused=true` does not count, nor the one after it.
sorted() { awk '/ smoke fps=/ { rest = / paused=true/; if (!rest && !was) print; was = rest }' "$log" |
    grep -o " smoke fps=[0-9]* states=[0-9]*" | cut -d= -f"$1" | cut -d' ' -f1 | tail -n +3 | sort -n || true; }
median_of() { awk '{ rate[NR] = $1 } END { print rate[int((NR + 1) / 2)] }'; }
rates=$(sorted 2)
if [ -z "$rates" ]; then
    fail "no frames were measured: the game did not start or stopped at once"
else
    [ "$gap" -le 3000 ] || fail "the game froze or closed: $(seconds "$gap") s with no measure"
    [ "$still" -le 6000 ] || fail "the game did not go on: the same world for $(seconds "$still") s"
    median=$(median_of <<<"$rates")
    states=$(sorted 3 | median_of)
    worst=$(head -n 1 <<<"$rates")
    echo "frames a second: median $median (at least $median_min), worst second $worst (at least $worst_min), $count seconds"
    [ "$median" -ge "$median_min" ] || fail "too few frames a second: median $median"
    [ "$worst" -ge "$worst_min" ] || fail "too slow a second: $worst frames"
    echo "states a second: median $states (at least $states_min)"
    [ "$states" -ge "$states_min" ] || fail "the game is slow: median $states states a second"
    echo "last: $(grep -o ' smoke fps=.*' "$log" | tail -n 1)"
fi
[ $failed = 0 ] && echo "smoke $game: OK, see $dir"
exit $failed
