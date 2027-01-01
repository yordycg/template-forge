#!/usr/bin/env bash
# check-todos.sh — Bloquea líneas nuevas con marcadores pendientes en staging.
#
# Revisa únicamente líneas `+` añadidas en `git diff --cached -U0` (no toca
# historial previo), excluyendo docs/**, *.md, bin/selftest.sh y este script.
set -euo pipefail

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    exit 0
fi

diff_out="$(git diff --cached -U0 --diff-filter=ACMR -- \
    . ':(exclude)docs/**' ':(exclude)*.md' \
    ':(exclude)bin/selftest.sh' ':(exclude)bin/check-todos.sh' \
    ':(exclude)bin/skills-lint' ':(exclude)bin/lane-check.sh')"

if [ -z "$diff_out" ]; then
    exit 0
fi

hits="$(printf '%s\n' "$diff_out" | awk '
    /^\+\+\+ b\// {
        file = substr($0, 7)
        skip = (file ~ /^docs\// || file ~ /\.md$/ || file == "bin/selftest.sh" || file == "bin/check-todos.sh" || file == "bin/skills-lint" || file == "bin/lane-check.sh")
        next
    }
    /^\+\+\+ \/dev\/null/ {
        skip = 1
        next
    }
    !skip && /^\+/ {
        line = substr($0, 2)
        if (line ~ /(^|[^[:alnum:]_])(TODO|FIXME)([^[:alnum:]_]|$)/) {
            printf "%s: %s\n", file, line
        }
    }
')"

if [ -n "$hits" ]; then
    echo "✗ [check-todos] Marcadores pendientes añadidos en staging:" >&2
    printf '  %s\n' "$hits" >&2
    echo "  Resuélvelos o regístralos en tu tracker externo (Linear) antes de commitear." >&2
    exit 1
fi

echo "✓ [check-todos] Sin marcadores pendientes añadidos en staging."
