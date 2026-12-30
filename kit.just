# The recipes of every game. They run in the root of the project, the folder of
# the justfile that imports this one, and read there its games and `agentica.toml`.
# That justfile sets `kit`, the folder of game-kit from the root: `.` in game-kit.
# A game imports it by a link in its root: just 1.21 runs a recipe in the folder
# of the file that has it.
agentica := justfile_directory() + "/" + kit + "/tools/agentica"
# What only game-kit checks: a game that has it as a submodule leaves it out.
tools := if kit == "." { "tools" } else { "" }
model := if kit == "." { "tools/model/model.agc" } else { "" }
packages := if kit == "." { "packages/*/" } else { "" }
package_root := if kit == "." { "packages" } else { "" }
install_command := quote(agentica) + " install"
# A checkout of agentica-micro, which builds the Android app.
micro := env_var_or_default("MICRO_DIR", justfile_directory() + "/../agentica-micro")

# "$@" holds the words of a recipe as they were given.
set positional-arguments

# A project with `main.agc` in its root is one game, and that is its folder: its
# recipes take no GAME, and what they build is called `game`. The games of any
# other project are `games/GAME`, and GAME is the first word of a recipe.
one := if path_exists("main.agc") == "false" { "false" } else if `ls games/*/main.agc 2>/dev/null || true` == "" { "true" } else { error("there is a main.agc here and in games/: keep the game in the root, or all of them in games/NAME") }
game := if one == "true" { "game" } else { "" }
# The folder of the game, in a recipe that has GAME as its first word, its $1.
place := if one == "true" { "" } else { "games/$1/" }
# Where the code is. In the root, each folder with an .agc file that git does not
# ignore, but for those that are a project of their own: `just imports` refuses the
# ones that are of no part of a game.
folders := if one == "true" { ```
    files=$(git ls-files -co --exclude-standard '*/*.agc') || exit 1
    printf '%s\n' "$files" | cut -d/ -f1 | sort -u | while read -r folder; do
        [ ! -d "$folder" ] || [ -f "$folder/agentica.toml" ] || printf '%s ' "$folder"
    done
``` } else { "games" }
code := if one == "true" { "*.agc " + folders } else { folders }
# The folder of each game, as a glob.
homes := if one == "true" { "" } else { "games/*/" }
self := quote(just_executable()) + " -f " + quote(justfile()) + " agentica=" + quote(agentica)

# Every check, at the same time: `install` runs once, before them.
verify: _version install
    printf '%s\0' fmt-check check test size imports | xargs -0 -P 5 -I{} \
        {{self}} install_command=true {}

# No file holds more than one subject: tools/check_file_size.agc has the limit.
size:
    "{{agentica}}" {{kit}}/tools/check_file_size.agc {{code}} {{package_root}}

# Who may import whom: tools/check_imports.agc has the table.
imports:
    "{{agentica}}" {{kit}}/tools/check_imports.agc {{code}} {{package_root}}

_version:
    @read -r version _ <{{kit}}/AGENTICA_VERSION; \
        test "$("{{agentica}}" --version)" = "$version" || { echo "needs Agentica $version" >&2; exit 1; }

install:
    {{install_command}}
    for p in {{packages}}; do [ ! -f "$p/agentica.lock" ] || (cd "$p" && {{install_command}}) || exit 1; done

fmt:
    "{{agentica}}" fmt {{code}} {{tools}}
    for p in {{packages}}; do (cd "$p" && "{{agentica}}" fmt) || exit 1; done

fmt-check:
    "{{agentica}}" fmt --check {{code}} {{tools}}
    echo {{packages}} | xargs -r -n 1 -P 4 sh -c 'cd "$2" && "$1" fmt --check' _ "{{agentica}}"

check: install
    ls {{model}} {{homes}}main.agc {{homes}}smoke.agc {{homes}}search.agc {{homes}}simulate.agc {{homes}}stress.agc 2>/dev/null | xargs -r -n 1 -P 4 "{{agentica}}" check
    echo {{packages}} | xargs -r -n 1 -P 4 sh -c 'cd "$2" && "$1" check' _ "{{agentica}}"

test: install
    echo {{folders}} {{tools}} | \
        xargs -r "{{agentica}}" test --max-steps 400000000 --test-timeout-ms 60000
    echo {{packages}} | xargs -r -n 1 -P 4 sh -c 'cd "$2" && "$1" test' _ "{{agentica}}"

# In a project of one game, GAME is left out of all that follows. Each recipe gives
# its words to the private one of its name, which says what they are.

# Plays many matches with no screen, and prints a table: [GAME] [SEEDS] [FIRST] [MODE].
[no-exit-message]
simulate *WORDS: install
    @{{self}} _simulate {{game}} "$@"

# SEEDS matches of each plan, from the seed FIRST. MODE is one of the game, if it has them.
_simulate GAME SEEDS="3" FIRST="1" MODE="":
    "{{agentica}}" "{{place}}simulate.agc" {{SEEDS}} {{FIRST}} {{MODE}}

strudel := kit + "/.agents/skills/game-prototype/scripts"

# Renders art/sound/*.strudel of the game to its assets: [GAME].
[no-exit-message]
sounds *WORDS:
    @{{self}} _sounds {{game}} "$@"

# A file that is music has its length in its first line, `// music CYCLES`, and is an
# OGG that loops.
_sounds GAME:
    #!/usr/bin/env bash
    set -euo pipefail
    [ -d {{strudel}}/node_modules ] || npm ci --prefix {{strudel}} --ignore-scripts --no-audit --no-fund
    for file in "{{place}}"art/sound/*.strudel; do
        read -r _ kind cycles < "$file"
        out="{{place}}assets/$(basename "$file" .strudel)"
        args="$out.wav"
        if [ "$kind" = music ]; then args="$out.ogg --cycles $cycles --loop"; fi
        printf '%s\0' "$file $args"
    done | xargs -0 -P 4 -I{} sh -c 'node {{strudel}}/strudel.mjs {}'

# Blender for the models of a game: `just model help` has its verbs.
[no-exit-message]
model *ARGS:
    @one_game={{one}} "{{agentica}}" {{kit}}/tools/model/model.agc "$@"

# Compiles the game to build/GAME/main.agcb, beside its assets: [GAME].
[no-exit-message]
build *WORDS:
    @{{self}} _build {{game}} "$@"

_build GAME: _version install
    rm -rf "build/{{GAME}}"
    mkdir -p "build/{{GAME}}"
    "{{agentica}}" compile "{{place}}main.agc" -o "build/{{GAME}}/main.agcb"
    if [ -d "{{place}}assets" ]; then cp -R "{{place}}assets" "build/{{GAME}}/"; fi

# ARCH: aarch64 (a phone), x86_64 (an emulator). KIND test builds
# build/GAME-test.apk, the app of a test turn, with its own id and store.
# Builds build/GAME.apk with agentica-micro: [GAME] [ARCH] [KIND].
[no-exit-message]
apk *WORDS:
    @{{self}} micro="{{micro}}" _apk {{game}} "$@"

_apk GAME ARCH="aarch64" KIND="": (_build GAME)
    {{self}} micro="{{micro}}" _pack \
        "{{GAME}}" "build/{{GAME}}/main.agcb" "{{KIND}}" "{{ARCH}}" \
        "build/{{GAME}}{{ if KIND == "" { "" } else { "-" + KIND } }}.apk"

# The key is the one of MICRO_APP_KEY, MICRO_APP_KEY_ALIAS and MICRO_APP_KEY_PASS.
# Builds build/GAME.aab, what Google Play takes, signed with your key: [GAME].
[no-exit-message]
bundle *WORDS: _key
    @MICRO_APP_KEY=$(cd {{quote(invocation_directory())}} && realpath -m -- "$MICRO_APP_KEY") \
        {{self}} micro="{{micro}}" _bundle {{game}} "$@"

_bundle GAME: (_build GAME)
    {{self}} micro="{{micro}}" _pack \
        "{{GAME}}" "build/{{GAME}}/main.agcb" "" aarch64 "build/{{GAME}}.aab"

# Without it agentica-micro signs with the debug key, which a store refuses.
_key:
    @[ -n "${MICRO_APP_KEY:-}" ] && [ -n "${MICRO_APP_KEY_ALIAS:-}" ] && [ -n "${MICRO_APP_KEY_PASS:-}" ] || \
        { echo "a bundle needs a key: set MICRO_APP_KEY, MICRO_APP_KEY_ALIAS and MICRO_APP_KEY_PASS" >&2; exit 2; }

# The app of GAME, or its test app, as the variables of agentica-micro: what the
# lines KEY=value of its file `app` say, and the rest as here.
_app GAME KIND="":
    #!/usr/bin/env bash
    set -euo pipefail
    game="{{GAME}}"
    id={{ if one == "true" { "" } else { "com.agenticalang.games.$game" } }}
    name=${game^} orientation=any version= code=1 internet=yes
    file={{place}}app
    refuse() { echo "$1" >&2; exit 2; }
    [ ! -e "{{place}}name" ] || refuse "{{place}}name is not read: put its line in $file, as name=..."
    if [ -f "$file" ]; then
        seen=" "
        while IFS= read -r line || [ -n "$line" ]; do
            line=${line%$'\r'}
            key=${line%%=*}
            [[ $seen != *" $key "* ]] || refuse "$file has $key twice"
            case $line in
                "") ;;
                id=?* | name=?* | orientation=?* | version=?* | code=?* | internet=?*) declare "$line"; seen+="$key " ;;
                *) refuse "$file takes id, name, orientation, version, code and internet, as KEY=value: $line" ;;
            esac
        done <"$file"
    fi
    [ -n "$id" ] || refuse "$file needs the id of the game, as id=com.example.game"
    # A turn on the phone removes the app that ends so, with its store.
    [[ $id != *.test ]] || refuse "$id is the id of a test app: the one of a game cannot end in .test"
    case "{{KIND}}" in
        "") ;;
        test) id=$id.test name="$name test" ;;
        *) refuse "KIND is test or nothing, not {{KIND}}" ;;
    esac
    printf 'MICRO_APP_%s\n' "ID=$id" "LABEL=$name" "ORIENTATION=$orientation" \
        "VERSION=$version" "VERSION_CODE=$code" "INTERNET=$internet" CATEGORY=game

# The APK of the compiled PROGRAM, as the app of GAME or as its test app, or its
# bundle when OUT is an .aab. FEATURES are those of the Android adapter, such as profile.
_pack GAME PROGRAM KIND ARCH OUT FEATURES="":
    #!/usr/bin/env bash
    set -euo pipefail
    game="{{GAME}}"
    app=$({{self}} _app "$game" "{{KIND}}")
    while IFS= read -r line; do export "$line"; done <<<"$app"
    # The app is built from the checkout: it is the version of the `micro` tag, or
    # newer, and at least the one that knows every setting of _app.
    needs=$(sed -n 's/^micro = .* tag = "\(.*\)".*/\1/p' agentica.toml)
    has=$(sed -n 's/^version = "\(.*\)"/\1/p' "{{micro}}/Cargo.toml" 2>/dev/null | head -n 1 || true)
    least=$(printf '%s\n' "$needs" 0.8.0 | sort -V | tail -n 1)
    [ -n "$needs" ] && [ "$(printf '%s\n' "$least" "$has" | sort -V | head -n 1)" = "$least" ] ||
        { echo "{{micro}} is agentica-micro ${has:-of no version}: it takes $least or newer" >&2; exit 1; }
    # Its recipes run Agentica: the one of the kit, and not that of the PATH or of the user.
    # They put it in a shell command as it is, so a folder with a space needs its quotes.
    export AGENTICA=$(printf %q "{{agentica}}")
    export MICRO_APP_RES=
    if [ -d "{{place}}icon" ]; then MICRO_APP_RES=$(realpath -- "{{place}}icon"); fi
    program=$(realpath -- "{{PROGRAM}}")
    out=$(realpath -m -- "{{OUT}}")
    cd "{{micro}}"
    if [[ $out == *.aab ]]; then
        just android-bundle "$program"
        cp target/android/agentica-micro.aab "$out"
    else
        # Only a bundle has the key of the store.
        unset MICRO_APP_KEY MICRO_APP_KEY_ALIAS MICRO_APP_KEY_PASS
        just android "$program" "{{ARCH}}" "{{FEATURES}}"
        cp target/android/agentica-micro.apk "$out"
    fi

# Builds the game and opens it on the connected device: [GAME] [ARCH].
[no-exit-message]
run *WORDS:
    @{{self}} micro="{{micro}}" _run {{game}} "$@"

_run GAME ARCH="aarch64": (_apk GAME ARCH)
    #!/usr/bin/env bash
    set -euo pipefail
    # An adb server that starts here would keep it.
    unset MICRO_APP_KEY_PASS
    adb=${ANDROID_HOME:-$HOME/android/sdk}/platform-tools/adb
    device=()
    if [ -z "${ANDROID_SERIAL:-}" ]; then
        device=(-d)
        if [ "{{ARCH}}" = x86_64 ]; then device=(-e); fi
    fi
    app=$({{self}} _app "{{GAME}}")
    id=$(sed -n 's/^MICRO_APP_ID=//p' <<<"$app")
    "$adb" "${device[@]}" install --no-incremental -r "build/{{GAME}}.apk"
    "$adb" "${device[@]}" shell am start -S -n "$id/com.agenticalang.micro.MainActivity"

# The game plays alone on the connected phone, as its test app: [GAME].
[no-exit-message]
smoke *WORDS: _version install
    @{{self}} micro="{{micro}}" _smoke {{game}} "$@"

_smoke GAME:
    agentica="{{agentica}}" micro_dir="{{micro}}" place="{{place}}" {{kit}}/.agents/skills/game-phone/scripts/smoke.sh "$@"

# With crowds of a fixed size, as its test app. A STAGE is normal, crowd, or
# "COUNT COUNT SECONDS", of two kinds of thing; with none, the first two. JAVA=1 draws with the painter of Android.
# PROFILE=1 says where the VMs spend it, in the middle of each stage.
# The time of each part of the game on the connected phone: [GAME] [STAGE...].
[no-exit-message]
stress *WORDS: _version install
    @{{self}} micro="{{micro}}" _stress {{game}} "$@"

_stress GAME *STAGES:
    agentica="{{agentica}}" micro_dir="{{micro}}" place="{{place}}" {{kit}}/.agents/skills/game-phone/scripts/stress.sh "$@"
