#!/usr/bin/env bash
# One turn on the shared phone, with the test app of a game.
#   phone_turn.sh OUT_DIR STEPS.sh TEST.apk
# STEPS.sh is sourced: tap X Y, shot NAME, film SECONDS NAME, put SETTING VALUE.
# TEST.apk is build/NAME-test.apk of `just apk NAME ARCH test`. It starts with an
# empty store and is removed at the end; the rotation and the app in front are
# then as before. An APK that is not a test app is refused.
# Needs adb and aapt2 (ADB, AAPT2 or ANDROID_HOME) and flock. PHONE_LOCK,
# PHONE_WAIT and TURN_SECONDS change the lock file, the wait for it and the limit
# of the steps. ANDROID_SERIAL names the device; with none it is the one phone,
# never an emulator.
set -euo pipefail
# An adb server that starts here would keep it.
unset MICRO_APP_KEY_PASS
[ $# = 3 ] || { sed -n '2,11p' "$0" >&2; exit 2; }
for file in "$2" "$3"; do
    [ -f "$file" ] || { echo "no file $file" >&2; exit 2; }
done
out=$(mkdir -p "$1" && cd "$1" && pwd)
steps=$(realpath "$2")
try=$(realpath "$3")
sdk=${ANDROID_HOME:-$HOME/android/sdk}
adb=${ADB:-$sdk/platform-tools/adb}
aapt2=${AAPT2:-$(printf '%s\n' "$sdk"/build-tools/*/aapt2 | sort -V | tail -n 1)}
app=$("$aapt2" dump packagename "$try")
[[ $app == *.test ]] ||
    { echo "$3 is $app, not a test app: just apk NAME ARCH test" >&2; exit 2; }
activity=$app/com.agenticalang.micro.MainActivity
limit=${TURN_SECONDS:-100}
# Java names the app that crashed in the line after FATAL EXCEPTION.
name="(com\.agenticalang\.[A-Za-z0-9_.]+|${app//./\\.})"
faults="AndroidRuntime: Process: $name,|ANR in $name( |\$)|Fatal signal|panicked"
faults+='|\b(RUNTIME|LOAD)-[A-Z]'
export out steps adb app activity

# Descriptor 9 is the lock: a child that outlives the turn must not hold it.
phone() { timeout --foreground 110 "$adb" "$@" </dev/null 9>&-; }
put() { phone shell settings put system "$1" "$2"; }
tap() { phone shell input tap "$1" "$2"; }
shot() {
    phone exec-out screencap -p >"$out/$1.png"
    # exec-out gives 0 when screencap fails.
    [ "$(head -c 4 "$out/$1.png" | tail -c 3)" = PNG ] ||
        { echo "no image $1" >&2; return 1; }
}
film() {
    films+=("$2")
    rm -f "$out/$2.mp4"
    {
        phone shell screenrecord --time-limit "$1" "/sdcard/turn_$2.mp4"
        phone pull "/sdcard/turn_$2.mp4" "$out/$2.mp4" >/dev/null
    } &
}
# True when the test app is not on the phone.
remove() {
    # A bare `return` in a trap gives the status from before the trap.
    phone uninstall "$app" >/dev/null 2>&1 && return 0
    local left
    left=$(phone shell pm list packages "$app" | tr -d '\r') &&
        ! grep -qxF "package:$app" <<<"$left"
}
# The activity that answers the launcher for the package $1, or the home screen.
launcher() {
    phone shell cmd package resolve-activity --brief -a android.intent.action.MAIN \
        -c "android.intent.category.$1" ${2:-} | tr -d '\r' | tail -n 1
}
export -f phone put tap shot film
play='films=()
source "$steps"
wait
for name in "${films[@]}"; do
    [ -s "$out/$name.mp4" ] || { echo "no film $name" >&2; exit 1; }
done'

"$adb" start-server
if [ -z "${ANDROID_SERIAL:-}" ]; then
    ANDROID_SERIAL=$("$adb" devices |
        awk '$2 == "device" && $1 !~ /^emulator-/ { print $1 }')
    [[ -n $ANDROID_SERIAL && $ANDROID_SERIAL != *$'\n'* ]] ||
        { echo "there is not one phone, set ANDROID_SERIAL:" >&2; "$adb" devices >&2; exit 1; }
fi
export ANDROID_SERIAL
exec 9>>"${PHONE_LOCK:-/tmp/game-kit-phone.lock}"
flock -w "${PHONE_WAIT:-540}" 9 || { echo "the phone is busy" >&2; exit 1; }

phone shell input keyevent KEYCODE_WAKEUP
sleep 1
if ! phone shell dumpsys power | grep 'mWakefulness=Awake' >/dev/null ||
    phone shell dumpsys window | grep 'isKeyguardShowing=true' >/dev/null; then
    echo "the phone is off or locked: ask the user to unlock it" >&2
    exit 1
fi

# A tap of adb has the device -1; a finger has another one.
input=$(phone shell dumpsys input)
idle=$(grep 'MotionEvent(' <<<"$input" | grep -v 'deviceId=-1,' |
    grep -o 'age=[0-9]*' | cut -d= -f2 | sort -n | head -1 || true)
if [ "${idle:-999999}" -lt 30000 ]; then
    echo "somebody touched the phone ${idle} ms ago" >&2
    exit 1
fi

phone logcat -d >"$out/before.txt"
if grep -E "$faults" "$out/before.txt"; then
    echo "errors from before this turn, in $out/before.txt" >&2
fi

activities=$(phone shell dumpsys activity activities)
front=$(sed -n '/ResumedActivity/ { s|.* u[0-9]* \([^ /]*\)/.*|\1|p; q }' <<<"$activities")
home=$(launcher HOME)
auto=$(phone shell settings get system accelerometer_rotation | tr -d '\r')
turn=$(phone shell settings get system user_rotation | tr -d '\r')
runner=
reader=
finish() {
    status=$?
    trap '' INT TERM HUP
    trap - EXIT
    # With no --foreground adb has its own group, which a Ctrl-C does not reach.
    phone() { timeout 110 "$adb" "$@" </dev/null 9>&-; }
    [ -z "$runner" ] || kill "$runner" 2>/dev/null || true
    if [ -n "$reader" ]; then
        # The log arrives late: wait for a last line before the reader stops.
        phone shell log -t phone_turn over || true
        over=1
        for _ in {1..50}; do
            ! grep -q 'phone_turn *: over' "$out/log.txt" || { over=0; break; }
            sleep 0.2
        done
        [ $over = 0 ] || { echo "the log stopped before the end" >&2; status=1; }
        kill "$reader" 2>/dev/null || true
    fi
    if grep -E "$faults" "$out/log.txt"; then
        echo "errors in $out/log.txt" >&2
        status=1
    fi
    phone shell 'rm -f /sdcard/turn_*.mp4' || true
    if ! remove; then
        echo "the test app is still on the phone: adb uninstall $app" >&2
        status=1
    fi
    rotated=0
    put user_rotation "$turn" || rotated=1
    put accelerometer_rotation "$auto" || rotated=1
    if [ $rotated = 1 ]; then
        echo "the rotation is not back: user_rotation $turn," \
            "accelerometer_rotation $auto" >&2
        status=1
    fi
    icon=
    if [ -n "$front" ] && [ "$front" != "${home%/*}" ] && [ "$front" != "$app" ]; then
        icon=$(launcher LAUNCHER "$front") || true
    fi
    if [[ $icon == */* ]]; then
        # The flags of a touch on its icon: its task comes back as it was.
        phone shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER \
            -f 0x10200000 -n "'$icon'" >/dev/null 2>&1 || status=1
    else
        phone shell input keyevent KEYCODE_HOME || status=1
    fi
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

phone logcat -c
# Read while it goes: the buffer of the phone holds less than a minute or two.
timeout $((limit + 500)) "$adb" logcat </dev/null >"$out/log.txt" 9>&- &
reader=$!
put accelerometer_rotation 0
put user_rotation 0
# A hard kill of a turn before this one may have left it, with its store.
remove
phone install --no-incremental -r "$try"
phone shell am start -S -n "$activity" >/dev/null
sleep 2.5
timeout -k 5 "$limit" bash -euo pipefail -c "$play" 9>&- &
runner=$!
code=0
wait "$runner" || code=$?
runner=
case $code in
    0) ;;
    124 | 137) echo "the steps took more than $limit s" >&2 ;;
    *) echo "a step failed, with $code" >&2 ;;
esac
exit "$code"
