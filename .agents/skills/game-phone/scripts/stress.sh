#!/usr/bin/env bash
# Runs stress.agc of GAME on the phone, and prints the times of each stage.
#   stress.sh GAME [STAGE...]     STAGE is normal, crowd or "COUNT COUNT SECONDS"
# The counts are of two kinds of thing, those that stress.agc of the game wants.
# just stress sets agentica, micro_dir and place, the folder of the game.
# PROFILE=1 writes OUT/profile-COUNT-COUNT/vm-*,
# with FORMAT report or folded. JAVA=1 draws with the painter of Android
# and not with Vulkan. Results go to
# build/stress/GAME, or to OUT. ARCH is x86_64 for emulator.sh.
set -euo pipefail
game=$1
shift
[ $# -gt 0 ] || set -- normal crowd
stages=()
for stage in "$@"; do
    case $stage in
        normal) stage="25 21 15" ;;
        crowd) stage="400 100 15" ;;
    esac
    stages+=("$stage")
done
set -- "${stages[@]}"
# The project that `just` runs in, and not the kit, which can be a submodule of it.
root=$PWD
scripts=$(cd "$(dirname "$0")" && pwd)
dir=${OUT:-$root/build/stress/$game}
rm -rf "$dir/program"
mkdir -p "$dir/program/assets"
"$agentica" compile "${place}stress.agc" -o "$dir/program/main.agcb"
[ ! -d "${place}assets" ] || cp -R "${place}assets" "$dir/program/"
printf '%s\n' "$@" >"$dir/program/assets/stress.txt"
[ -z "${JAVA:-}" ] || echo on >"$dir/program/assets/java.txt"
total=0
for stage in "$@"; do
    [[ $stage =~ ^[0-9]+\ [0-9]+\ [0-9]+$ ]] || { echo "\"$stage\" is not \"COUNT COUNT SECONDS\"" >&2; exit 2; }
    seconds=${stage##* }
    [ "$seconds" -ge 12 ] || { echo "a stage takes at least 12 s, not $seconds" >&2; exit 2; }
    total=$((total + seconds))
done
export micro_dir dir root game
flock /tmp/game-kit-apk.lock bash -euo pipefail -c '
    echo "agentica-micro: $(git -C "$micro_dir" rev-parse --abbrev-ref HEAD) $(git -C "$micro_dir" rev-parse --short HEAD)"
    MICRO_DIR=$micro_dir just --justfile "$root/justfile" _pack "$game" "$dir/program/main.agcb" test \
        "${ARCH:-aarch64}" "$dir/stress.apk" "${PROFILE:+profile}"
' >"$dir/build.txt" 2>&1 || { tail -n 20 "$dir/build.txt" >&2; exit 1; }
head -n 1 "$dir/build.txt"

# The time of each thread, in ticks of 10 ms, and what the system measured of the frames.
cat >"$dir/steps.sh" <<'STEPS'
put user_rotation 1
threads() { phone shell "cat /proc/\$(pidof $app)/task/*/stat 2>/dev/null" | tr -d '\r' >"$out/$1.threads" || true; }
began=$SECONDS
until grep -q 'agentica *: stress: \(ready\|end\)' "$out/log.txt"; do sleep 0.2; done
! grep -q 'agentica *: stress: end' "$out/log.txt" || exit 1
at=$(date +%s%N)
while read -r foes towers seconds; do
    name=$foes-$towers
    [ ! -e "$out/$name.after.threads" ] || name=$name-$SECONDS
    sleep 3
    phone shell dumpsys gfxinfo "$app" reset >/dev/null
    threads "$name.before"
    if [ -n "${PROFILE:-}" ]; then
        folder=/sdcard/Android/data/$app/files/profile
        phone shell "rm -rf $folder; mkdir -p $folder; setprop debug.agentica.profile ${FORMAT:-report}"
    fi
    from=$(date +%s%N)
    sleep $((seconds - 8))
    shot "$name"
    if [ -n "${PROFILE:-}" ]; then
        phone shell setprop debug.agentica.profile off
        sleep 1
        rm -rf "$out/profile-$name"
        phone pull "$folder" "$out/profile-$name" >/dev/null
    fi
    threads "$name.after"
    echo "$((($(date +%s%N) - from) / 1000000))" >"$out/$name.ms"
    phone shell dumpsys gfxinfo "$app" >"$out/$name.gfx"
    at=$((at + seconds * 1000000000))
    left=$(((at - $(date +%s%N)) / 1000000))
    [ $left -le 0 ] || sleep "$((left / 1000)).$(printf %03d $((left % 1000)))"
done <"$out/program/assets/stress.txt"
until grep -q 'agentica *: stress: end' "$out/log.txt"; do sleep 0.5; done
! grep -q 'agentica *: stress: end with' "$out/log.txt" || exit 1
STEPS
rm -f "$dir"/*.threads "$dir"/*.gfx "$dir"/*.ms
TURN_SECONDS=$((total + 60 + total / 4)) "$scripts/phone_turn.sh" "$dir" "$dir/steps.sh" "$dir/stress.apk" ||
    { grep -o 'stress: end with .*' "$dir/log.txt" >&2; exit 1; }
grep -o 'vulkan: .*\|stress: vulkan .*' "$dir/log.txt" | sort | uniq -c || true
if [ -z "${JAVA:-}" ] && grep -q 'stress: vulkan false' "$dir/log.txt"; then
    echo "Vulkan did not draw: JAVA=1 measures the painter of Android" >&2
    exit 1
fi
"$scripts/stress_table.sh" "$dir"
