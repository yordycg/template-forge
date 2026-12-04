#!/usr/bin/env bash
# selftest.sh — autotest del tooling de gobernanza.
#
# Crea repositorios temporales y comprueba los gates de gobernanza sin tocar el
# checkout ni la red. Se ejecuta desde `just selftest` y desde `self-gate`.
set -euo pipefail

# Un hook pre-commit exporta GIT_DIR/GIT_INDEX_FILE. Sin aislarlos, los repos
# temporales commitearían en el repo real. Cada repo temp usa sus propias hooks.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_COMMON_DIR
unset GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES

BIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

passed=0
failed=0

ok() {
    echo "✓ [selftest] $*"
    passed=$((passed + 1))
}

ko() {
    echo "✗ [selftest] $*" >&2
    failed=$((failed + 1))
}

# expect <name> <expected-rc> <needle|-> <command...>
expect() {
    local name="$1" want="$2" needle="$3" out rc
    shift 3
    if out="$("$@" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "$rc" -ne "$want" ]; then
        ko "$name (exit $rc, esperado $want)"
        printf '%s\n' "$out" | sed 's/^/    /' >&2
        return
    fi
    if [ "$needle" != "-" ] && ! printf '%s' "$out" | grep -Fq -- "$needle"; then
        ko "$name (salida sin '$needle')"
        printf '%s\n' "$out" | sed 's/^/    /' >&2
        return
    fi
    ok "$name"
}

run_in() {
    local dir="$1"
    shift
    (cd "$dir" && "$@")
}

new_repo() {
    local dir="$1"
    mkdir -p "$dir"
    git -C "$dir" init -q
    git -C "$dir" config core.hooksPath "$dir/.git/hooks"
    git -C "$dir" config user.email selftest@example.invalid
    git -C "$dir" config user.name selftest
    git -C "$dir" config commit.gpgsign false
}

baseline() {
    local dir="$1"
    git -C "$dir" add .
    git -C "$dir" commit -qm "chore: baseline"
}

# --- red-gate.sh ---

red_ok="$TMP/red-accept"
new_repo "$red_ok"
printf 'test:\n\tbash tests/fail.sh\n' > "$red_ok/Justfile"
baseline "$red_ok"
mkdir -p "$red_ok/tests"
printf '#!/usr/bin/env bash\nset -euo pipefail\necho "red: expected failure" >&2\nexit 1\n' > "$red_ok/tests/fail.sh"
git -C "$red_ok" add tests/fail.sh
expect "red-gate acepta un test que falla" 0 "red: expected failure" \
    run_in "$red_ok" env RED=1 bash "$BIN/red-gate.sh"

red_src="$TMP/red-src"
new_repo "$red_src"
printf 'test:\n\ttrue\n' > "$red_src/Justfile"
baseline "$red_src"
mkdir -p "$red_src/tests" "$red_src/src"
printf '#!/usr/bin/env bash\nexit 1\n' > "$red_src/tests/fail.sh"
printf 'production\n' > "$red_src/src/app.sh"
git -C "$red_src" add tests/fail.sh src/app.sh
expect "red-gate rechaza src/ con RED=1" 1 "src/" \
    run_in "$red_src" env RED=1 bash "$BIN/red-gate.sh"

red_green="$TMP/red-green"
new_repo "$red_green"
printf 'test:\n\tbash tests/pass.sh\n' > "$red_green/Justfile"
baseline "$red_green"
mkdir -p "$red_green/tests"
printf '#!/usr/bin/env bash\nexit 0\n' > "$red_green/tests/pass.sh"
git -C "$red_green" add tests/pass.sh
expect "red-gate rechaza una suite que pasa" 1 "La suite pasó" \
    run_in "$red_green" env RED=1 bash "$BIN/red-gate.sh"

if [ "$failed" -eq 0 ]; then
    echo "✓ [selftest] ${passed} checks OK"
    exit 0
fi

echo "✗ [selftest] ${failed} fallo(s), ${passed} OK" >&2
exit 1
