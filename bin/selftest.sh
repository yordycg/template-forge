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

# --- review-check.sh ---

review_missing="$TMP/review-missing"
new_repo "$review_missing"
mkdir -p "$review_missing/docs"
printf 'lane: lite\n' > "$review_missing/docs/lane.md"
baseline "$review_missing"
expect "review-check falla sin reporte en lite" 1 "Falta docs/reviews/T1.md" \
    run_in "$review_missing" bash "$BIN/review-check.sh" T1

review_ok="$TMP/review-ok"
new_repo "$review_ok"
mkdir -p "$review_ok/docs/reviews"
printf 'lane: lite\n' > "$review_ok/docs/lane.md"
printf '## Spec\n- cumple.\n\n## Estándares\n- cumple.\n\nReviewed by selftest, 1 round, approve\n' \
    > "$review_ok/docs/reviews/T1.md"
baseline "$review_ok"
expect "review-check acepta un reporte válido" 0 "docs/reviews/T1.md" \
    run_in "$review_ok" bash "$BIN/review-check.sh" T1

review_bad="$TMP/review-bad"
new_repo "$review_bad"
mkdir -p "$review_bad/docs/reviews"
printf 'lane: lite\n' > "$review_bad/docs/lane.md"
printf '## Spec\n- cumple.\n\n## Estándares\n- cumple.\n' \
    > "$review_bad/docs/reviews/T1.md"
baseline "$review_bad"
expect "review-check exige la línea de disclosure" 1 "Reviewed by" \
    run_in "$review_bad" bash "$BIN/review-check.sh" T1

review_tiny="$TMP/review-tiny"
new_repo "$review_tiny"
mkdir -p "$review_tiny/docs"
printf 'lane: tiny\n' > "$review_tiny/docs/lane.md"
baseline "$review_tiny"
expect "review-check no exige reporte en tiny" 0 "tiny" \
    run_in "$review_tiny" bash "$BIN/review-check.sh" T1

review_range="$TMP/review-range"
new_repo "$review_range"
mkdir -p "$review_range/docs/reviews"
printf 'lane: lite\n' > "$review_range/docs/lane.md"
baseline "$review_range"
git -C "$review_range" switch -q -c task/T1
printf '## Spec\n- cumple.\n\n## Estándares\n- cumple.\n\nReviewed by selftest, 1 round, approve\n' \
    > "$review_range/docs/reviews/T1.md"
git -C "$review_range" add docs/reviews/T1.md
git -C "$review_range" commit -qm "docs(review): add T1 report"
expect "review-check valida el rango con reporte" 0 "docs/reviews/T1.md" \
    run_in "$review_range" bash "$BIN/review-check.sh" --range HEAD~1...HEAD

git -C "$review_range" switch -q -c task/T2 HEAD~1
printf 'nota\n' > "$review_range/docs/notes.md"
git -C "$review_range" add docs/notes.md
git -C "$review_range" commit -qm "docs: add note"
expect "review-check falla en rango sin reporte" 1 "Falta docs/reviews/T2.md" \
    run_in "$review_range" bash "$BIN/review-check.sh" --range HEAD~1...HEAD

git -C "$review_range" switch -q -c feature/no-review HEAD~1
printf 'otra nota\n' > "$review_range/docs/notes-2.md"
git -C "$review_range" add docs/notes-2.md
git -C "$review_range" commit -qm "docs: add another note"
expect "review-check falla en rango sin task ni reporte" 1 "No encuentro" \
    run_in "$review_range" bash "$BIN/review-check.sh" --range HEAD~1...HEAD

expect "review-check falla con rango inválido" 1 "Rango inválido" \
    run_in "$review_range" bash "$BIN/review-check.sh" --range does-not-exist...HEAD

review_nolane="$TMP/review-nolane"
new_repo "$review_nolane"
printf 'seed\n' > "$review_nolane/seed.txt"
baseline "$review_nolane"
git -C "$review_nolane" switch -q -c task/T9
printf 'nota\n' > "$review_nolane/note.txt"
git -C "$review_nolane" add note.txt
git -C "$review_nolane" commit -qm "docs: note"
expect "review-check falla sin lane (fail-closed)" 1 "no se pudo leer 'lane:'" \
    run_in "$review_nolane" bash "$BIN/review-check.sh" --range HEAD~1...HEAD

# --- pr-body.sh ---

body_tpl="$TMP/pr-body-template"
mkdir -p "$body_tpl/.github"
printf 'Task: <ID>\nLane: <tiny|lite|full>\n\n## What\n\ncambio\n\nClass: T2\n' \
    > "$body_tpl/.github/pull_request_template.md"
body_out="$(run_in "$body_tpl" bash "$BIN/pr-body.sh" --task T1 --lane lite 2>&1)" || true
if [ "$(printf '%s\n' "$body_out" | grep -c '^Task: T1$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$body_out" | grep -c '^Lane: lite$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$body_out" | grep -c '^Class: T2$')" -eq 1 ] &&
    printf '%s\n' "$body_out" | grep -q '^## What$'; then
    ok "pr-body rellena la plantilla sin duplicar Task/Lane/Class"
else
    ko "pr-body rellena la plantilla sin duplicar Task/Lane/Class"
    printf '%s\n' "$body_out" | sed 's/^/    /' >&2
fi

body_manual="$TMP/pr-body-manual"
mkdir -p "$body_manual"
printf 'Task: OLD\nLane: full\n\n## What\n\nmanual\n\nClass: T1\n' > "$body_manual/body.md"
body_out="$(run_in "$body_manual" bash "$BIN/pr-body.sh" --task T2 --lane tiny --class T2 --body "$body_manual/body.md" 2>&1)" || true
if [ "$(printf '%s\n' "$body_out" | grep -c '^Task: T2$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$body_out" | grep -c '^Lane: tiny$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$body_out" | grep -c '^Class: T2$')" -eq 1 ] &&
    printf '%s\n' "$body_out" | grep -q '^manual$' &&
    ! printf '%s\n' "$body_out" | grep -qE '^(Task: OLD|Lane: full|Class: T1)$'; then
    ok "pr-body repone Task/Lane/Class sin romper el body manual"
else
    ko "pr-body repone Task/Lane/Class sin romper el body manual"
    printf '%s\n' "$body_out" | sed 's/^/    /' >&2
fi

expect "pr-body rechaza una lane inválida" 1 "Lane inválida" \
    run_in "$body_tpl" bash "$BIN/pr-body.sh" --task T1 --lane huge

if [ "$failed" -eq 0 ]; then
    echo "✓ [selftest] ${passed} checks OK"
    exit 0
fi

echo "✗ [selftest] ${failed} fallo(s), ${passed} OK" >&2
exit 1
