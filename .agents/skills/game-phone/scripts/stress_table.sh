#!/usr/bin/env bash
# The results of stress.sh as text: stress_table.sh DIR. Times are in ms.
set -euo pipefail
cd "$1"
LC_ALL=C awk '
    / stress: .* rate=/ { split($0, r, "rate="); rate = r[2] }
    / stress: .* median=/ {
        sub(/.* stress: /, "")
        split($3, a, "="); split($4, b, "="); split($5, c, "=")
        if ($1 " " $2 != last) printf "%-9s %-8s %9.1f %9.1f %9.1f %8s\n", $1, $2, a[2] / 1000, b[2] / 1000, c[2] / 1000, rate
        rate = ""
    }
    / stress: .* lost=/ { sub(/.* stress: /, ""); print }
    BEGIN { printf "%-9s %-8s %9s %9s %9s %8s\n", "stage", "part", "median", "p95", "worst", "a second" }
' log.txt
for gfx in *.gfx; do
    name=${gfx%.gfx}
    echo "$name: $(grep -E '^(Total frames|Janky frames|50th percentile|95th percentile|50th gpu percentile|95th gpu percentile)' "$gfx" |
        head -6 | tr -d '\r' | paste -sd ';' | sed 's/ percentile//g; s/;/; /g')"
    # Threads by share of a core. The name is in parentheses, and may have spaces.
    ms=$(cat "$name.ms")
    sed -s 's/^\([0-9]*\) (\(.*\)) /\1|\2|/' "$name.before.threads" "$name.after.threads" |
        LC_ALL=C awk -F'|' -v ms="$ms" '
            { split($3, f, " "); ticks = f[12] + f[13]
              if ($1 in was) { used = (ticks - was[$1]) * 1000 / ms; if (used >= 2) printf "  %5.1f %% of a core  %s\n", used, $2 }
              else was[$1] = ticks }' | sort -rn
done
