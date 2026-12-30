#!/usr/bin/env bash
# Runs CMD with an emulator in the place of the phone, and stops it at the end.
#   emulator.sh CMD...
# Nothing is kept in the image. AVD names it, and SIZE is the screen upright.
# LOG gets what the emulator prints. The APK must be for x86_64. A second run waits
# for the first, up to 9 minutes.
set -euo pipefail
# An adb server that starts here would keep it.
unset MICRO_APP_KEY_PASS
[ $# -gt 0 ] || { sed -n '2,6p' "$0" >&2; exit 2; }
sdk=${ANDROID_HOME:-$HOME/android/sdk}
adb=$sdk/platform-tools/adb

log=${LOG:-/tmp/game-kit-emulator.log}
"$adb" start-server
# Not PHONE_LOCK, which phone_turn.sh takes.
exec 8>>/tmp/game-kit-emulator-run.lock
flock -w 540 8 || { echo "the emulator is busy" >&2; exit 1; }
SECONDS=0
free=$(awk '/MemAvailable/ { print int($2 / 1024) }' /proc/meminfo)
[ "$free" -gt 3000 ] || { echo "only $free MB of memory: it needs 3000" >&2; exit 1; }

export ANDROID_SERIAL=emulator-5580 PHONE_LOCK=/tmp/game-kit-emulator.lock
# adb lists an emulator for some seconds after its end.
while "$adb" devices 8>&- | grep "^$ANDROID_SERIAL" >/dev/null; do
    [ "$SECONDS" -gt 20 ] || { sleep 1; continue; }
    echo "$ANDROID_SERIAL is left from before: $adb -s $ANDROID_SERIAL emu kill" >&2
    exit 1
done
"$sdk/emulator/emulator" -avd "${AVD:-agentica35}" -port 5580 -no-window -no-audio \
    -no-boot-anim -no-snapshot-save -read-only -memory 2048 \
    -gpu swiftshader_indirect >"$log" 2>&1 8>&- &
emulator=$!
cmd=
# CMD first: its own cleanup still needs the device.
stop() {
    trap '' INT TERM HUP
    if [ -n "$cmd" ]; then
        kill "$cmd" 2>/dev/null || true
        wait "$cmd" 2>/dev/null || true
    fi
    kill "$emulator" 2>/dev/null || true
    for _ in {1..75}; do
        kill -0 "$emulator" 2>/dev/null || return 0
        sleep 0.2
    done
    kill -9 "$emulator" 2>/dev/null || true
}
trap stop EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

shell() { timeout 20 "$adb" shell "$@" </dev/null 2>/dev/null 8>&- | tr -d '\r'; }
ready() {
    [ "$(shell getprop sys.boot_completed)" = 1 ] || return 1
    shell input keyevent KEYCODE_WAKEUP
    shell wm dismiss-keyguard
    shell dumpsys window | grep 'isKeyguardShowing=false' >/dev/null
}
until ready; do
    kill -0 "$emulator" 2>/dev/null || { echo "the emulator stopped: see $log" >&2; exit 1; }
    [ "$SECONDS" -lt 180 ] || { echo "the emulator does not start: see $log" >&2; exit 1; }
    sleep 2
done
shell wm size "${SIZE:-1080x2160}"
# In the background, so that a signal is taken at once and not when CMD ends.
"$@" 8>&- &
cmd=$!
code=0
wait "$cmd" || code=$?
cmd=
exit "$code"
