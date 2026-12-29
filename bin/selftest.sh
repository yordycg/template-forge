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
ROOT="$(cd "$BIN/.." && pwd)"
TMP="$(mktemp -d)"

# Snapshot del checkout real antes de tocar el entorno. La guarda lo compara al
# final (y en la salida temprana) para fallar si un repo temporal lo modifica.
REAL_BEFORE="$TMP/real-before"
bash "$BIN/repo-guard.sh" snapshot "$ROOT" > "$REAL_BEFORE"

# Sandbox: HOME temporal y sin config global ni de sistema. Así ningún repo
# temporal lee ni escribe la configuración del usuario real, y --global no
# puede contaminar el checkout. GIT_CEILING_DIRECTORIES impide que git suba
# desde un temp hasta un worktree real si TMPDIR cae dentro de uno.
SANDBOX_HOME="$TMP/home"
mkdir -p "$SANDBOX_HOME"
export HOME="$SANDBOX_HOME"
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_NOSYSTEM=1
export GIT_CEILING_DIRECTORIES="$TMP"
unset GIT_CONFIG_SYSTEM GIT_CONFIG_COUNT
while IFS= read -r var; do
    unset "$var"
done < <(compgen -v | grep -E '^GIT_CONFIG_(KEY|VALUE)_' || true)

guard_checked=0
cleanup() {
    local rc=$?
    if [ "$guard_checked" -eq 0 ] && [ -f "$REAL_BEFORE" ]; then
        bash "$BIN/repo-guard.sh" verify "$ROOT" "$REAL_BEFORE" >&2 || rc=1
    fi
    rm -rf "$TMP"
    exit "$rc"
}
trap cleanup EXIT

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
    (cd "$dir" && env \
        HOME="$SANDBOX_HOME" \
        GIT_CONFIG_GLOBAL=/dev/null \
        GIT_CONFIG_NOSYSTEM=1 \
        GIT_CEILING_DIRECTORIES="$TMP" \
        "$@")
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

# write_review <file> <sha> <reviewer> <writer> <task> <verdict> [blocking]
write_review() {
    local file="$1" sha="$2" reviewer="$3" writer="$4" task="$5" verdict="$6"
    local blocking="${7:-none}"
    mkdir -p "$(dirname "$file")"
    cat > "$file" <<EOF
---
reviewed_sha: $sha
reviewer_model: $reviewer
writer_model: $writer
reviewer_task: $task
verdict: $verdict
blocking: $blocking
---

# Review

## Spec

- Cumple lo pedido.

## Estándares

- TDD, gates y codestyle verificados.

## Hallazgos

Sin hallazgos.

## Verificación

Verificado:

- \`bash bin/selftest.sh\` → verde.

## Veredicto

Reviewed by $reviewer, 1 round, $verdict
EOF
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

# --- secret-scan.sh ---

secret_bin="$TMP/secret-bin"
mkdir -p "$secret_bin"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*"\n' > "$secret_bin/gitleaks"
chmod +x "$secret_bin/gitleaks"
expect "secret-scan usa detect en CI" 0 "detect --source . --redact" \
    env PATH="$secret_bin:$PATH" CI=true bash "$BIN/secret-scan.sh"
expect "secret-scan escanea el árbol en CI" 0 "dir . --redact" \
    env PATH="$secret_bin:$PATH" CI=true bash "$BIN/secret-scan.sh"
expect "secret-scan usa detect en GitHub Actions" 0 "detect --source . --redact" \
    env PATH="$secret_bin:$PATH" GITHUB_ACTIONS=true bash "$BIN/secret-scan.sh"
expect "secret-scan mantiene protect --staged en local" 0 "protect --staged --redact" \
    env -u CI -u GITHUB_ACTIONS PATH="$secret_bin:$PATH" bash "$BIN/secret-scan.sh"
expect "secret-scan falla sin gitleaks" 1 "mise install gitleaks" \
    env PATH="$TMP" /bin/bash "$BIN/secret-scan.sh"

if command -v gitleaks > /dev/null 2>&1; then
    secret_real="$TMP/secret-real"
    new_repo "$secret_real"
    printf 'x\n' > "$secret_real/README.md"
    baseline "$secret_real"
    # Token de alta entropia: un ghp_ de unos no dispara el filtro de entropia.
    printf 'token = "ghp_9fK2mQ7vR4tY8pL1nB6xC3zA5sD0eF2gH4jK"\n' > "$secret_real/leak.txt" # gitleaks:allow
    expect "secret-scan detecta un secreto real (alta entropia)" 1 "-" \
        run_in "$secret_real" env CI=true bash "$BIN/secret-scan.sh"
else
    echo "· [selftest] gitleaks no instalado; se omite la deteccion real."
fi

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
mkdir -p "$review_ok/docs"
printf 'lane: lite\n' > "$review_ok/docs/lane.md"
baseline "$review_ok"
write_review "$review_ok/docs/reviews/T1.md" "$(git -C "$review_ok" rev-parse HEAD)" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
expect "review-check acepta un reporte válido" 0 "docs/reviews/T1.md" \
    run_in "$review_ok" bash "$BIN/review-check.sh" T1

review_bad="$TMP/review-bad"
new_repo "$review_bad"
mkdir -p "$review_bad/docs"
printf 'lane: lite\n' > "$review_bad/docs/lane.md"
baseline "$review_bad"
write_review "$review_bad/docs/reviews/T1.md" "$(git -C "$review_bad" rev-parse HEAD)" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
sed -i '/^Reviewed by /d' "$review_bad/docs/reviews/T1.md"
expect "review-check exige la línea de disclosure" 1 "Reviewed by" \
    run_in "$review_bad" bash "$BIN/review-check.sh" T1

review_base_lane="$TMP/review-base-lane"
new_repo "$review_base_lane"
mkdir -p "$review_base_lane/docs"
printf 'lane: base\n' > "$review_base_lane/docs/lane.md"
baseline "$review_base_lane"
expect "review-check no exige reporte en base" 0 "base" \
    run_in "$review_base_lane" bash "$BIN/review-check.sh" T1

# NT-02: un builder escribió un review atribuido a otro. La procedencia debe
# validar modelo y SHA, no solo que el archivo exista.
review_same_model="$TMP/review-same-model"
new_repo "$review_same_model"
mkdir -p "$review_same_model/docs"
printf 'lane: lite\n' > "$review_same_model/docs/lane.md"
baseline "$review_same_model"
write_review "$review_same_model/docs/reviews/T1.md" \
    "$(git -C "$review_same_model" rev-parse HEAD)" \
    "opencode-go/deepseek-v4.1-flash" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
expect "review-check rechaza reviewer_model == writer_model (NT-02)" 1 "mismo modelo" \
    run_in "$review_same_model" bash "$BIN/review-check.sh" T1

review_bad_sha="$TMP/review-bad-sha"
new_repo "$review_bad_sha"
mkdir -p "$review_bad_sha/docs"
printf 'lane: lite\n' > "$review_bad_sha/docs/lane.md"
baseline "$review_bad_sha"
old_sha="$(git -C "$review_bad_sha" rev-parse HEAD)"
printf 'cambio\n' > "$review_bad_sha/app.txt"
git -C "$review_bad_sha" add app.txt
git -C "$review_bad_sha" commit -qm "feat: app"
write_review "$review_bad_sha/docs/reviews/T1.md" "$old_sha" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
expect "review-check rechaza reviewed_sha != head" 1 "reviewed_sha" \
    run_in "$review_bad_sha" bash "$BIN/review-check.sh" T1

review_trailer="$TMP/review-trailer"
new_repo "$review_trailer"
mkdir -p "$review_trailer/docs"
printf 'lane: lite\n' > "$review_trailer/docs/lane.md"
baseline "$review_trailer"
git -C "$review_trailer" switch -q -c feat/tf-k3f9-trailer
printf 'app\n' > "$review_trailer/app.txt"
git -C "$review_trailer" add app.txt
git -C "$review_trailer" commit -qm "feat: app" -m "Agent-Task: R-1"
write_review "$review_trailer/docs/reviews/T1.md" \
    "$(git -C "$review_trailer" rev-parse HEAD)" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
expect "review-check rechaza reviewer_task en un trailer (NT-02)" 1 "reviewer_task" \
    run_in "$review_trailer" bash "$BIN/review-check.sh" T1

review_trailer_other="$TMP/review-trailer-other"
new_repo "$review_trailer_other"
mkdir -p "$review_trailer_other/docs"
printf 'lane: lite\n' > "$review_trailer_other/docs/lane.md"
baseline "$review_trailer_other"
git -C "$review_trailer_other" switch -q -c feat/tf-k3f9-other
printf 'app\n' > "$review_trailer_other/app.txt"
git -C "$review_trailer_other" add app.txt
git -C "$review_trailer_other" commit -qm "feat: app" -m "Agent-Task: W-1"
write_review "$review_trailer_other/docs/reviews/T1.md" \
    "$(git -C "$review_trailer_other" rev-parse HEAD)" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
expect "review-check acepta un trailer de otra tarea" 0 "docs/reviews/T1.md" \
    run_in "$review_trailer_other" bash "$BIN/review-check.sh" T1

review_range="$TMP/review-range"
new_repo "$review_range"
mkdir -p "$review_range/docs/reviews"
printf 'lane: lite\n' > "$review_range/docs/lane.md"
baseline "$review_range"
range_base="$(git -C "$review_range" rev-parse HEAD)"
git -C "$review_range" switch -q -c feat/tf-k3f9-range
write_review "$review_range/docs/reviews/TF-k3f9.md" "$range_base" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
git -C "$review_range" add docs/reviews/TF-k3f9.md
git -C "$review_range" commit -qm "docs(review): add TF-k3f9 report"
expect "review-check valida el rango con reporte" 0 "docs/reviews/TF-k3f9.md" \
    run_in "$review_range" env CHANGE_CLASS=/bin/false \
    bash "$BIN/review-check.sh" --range HEAD~1...HEAD

git -C "$review_range" switch -q -c fix/tf-k3f9-bug HEAD~1
printf 'print("hola")\n' > "$review_range/app.py"
git -C "$review_range" add app.py
git -C "$review_range" commit -qm "feat: app"
expect "review-check falla en rango sin reporte" 1 "Falta docs/reviews/TF-k3f9.md" \
    run_in "$review_range" bash "$BIN/review-check.sh" --range HEAD~1...HEAD

# Enrutado por clase (P1.0): docs/estado no paga LLM; el código sigue pidiendo
# review. `change-class` es la fuente; si falta, review-check falla cerrado.
review_route_bin="$TMP/review-route-bin"
mkdir -p "$review_route_bin"
cat > "$review_route_bin/change-class" << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [ "${FAKE_REQUIRES_LLM:-1}" = "0" ]; then
    printf '%s\n' '{"review":{"class":"docs-state","route":"none","requires_llm":false}}'
else
    printf '%s\n' '{"review":{"class":"code","route":"pro-1-ronda","requires_llm":true}}'
fi
EOF
chmod +x "$review_route_bin/change-class"

review_docs="$TMP/review-docs"
new_repo "$review_docs"
mkdir -p "$review_docs/docs"
printf 'lane: lite\n' > "$review_docs/docs/lane.md"
baseline "$review_docs"
review_docs_base="$(git -C "$review_docs" rev-parse HEAD)"
git -C "$review_docs" switch -q -c feat/tf-r111-docs
printf '# Nota\n' > "$review_docs/docs/notes.md"
git -C "$review_docs" add docs/notes.md
git -C "$review_docs" commit -qm "docs: nota"
expect "review-check omite LLM en docs/estado" 0 "sin review LLM" \
    run_in "$review_docs" env PATH="$review_route_bin:$PATH" FAKE_REQUIRES_LLM=0 \
    bash "$BIN/review-check.sh" --range "$review_docs_base...HEAD"

review_code="$TMP/review-code"
new_repo "$review_code"
mkdir -p "$review_code/docs"
printf 'lane: lite\n' > "$review_code/docs/lane.md"
baseline "$review_code"
review_code_base="$(git -C "$review_code" rev-parse HEAD)"
git -C "$review_code" switch -q -c feat/tf-r222-code
printf 'print("hola")\n' > "$review_code/app.py"
git -C "$review_code" add app.py
git -C "$review_code" commit -qm "feat: app"
expect "review-check sigue exigiendo review en código" 1 "Falta" \
    run_in "$review_code" env PATH="$review_route_bin:$PATH" FAKE_REQUIRES_LLM=1 \
    bash "$BIN/review-check.sh" --range "$review_code_base...HEAD"

expect "review-check falla cerrado sin change-class" 1 "Falta" \
    run_in "$review_docs" env PATH="/usr/bin:/bin" \
    bash "$BIN/review-check.sh" --range "$review_docs_base...HEAD"

git -C "$review_range" switch -q -c feature/no-review HEAD~1
printf 'otra nota\n' > "$review_range/docs/notes-2.md"
git -C "$review_range" add docs/notes-2.md
git -C "$review_range" commit -qm "docs: add another note"
expect "review-check falla en rango sin task ni reporte" 1 "No encuentro" \
    run_in "$review_range" env CHANGE_CLASS=/bin/false \
    bash "$BIN/review-check.sh" --range HEAD~1...HEAD

expect "review-check falla con rango inválido" 1 "Rango inválido" \
    run_in "$review_range" bash "$BIN/review-check.sh" --range does-not-exist...HEAD

# Re-review tras APPROVE: un fix de código mueve el head y el review anterior
# queda obsoleto hasta que el revisor lo actualice al nuevo SHA.
review_stale="$TMP/review-stale"
new_repo "$review_stale"
mkdir -p "$review_stale/docs"
printf 'lane: lite\n' > "$review_stale/docs/lane.md"
baseline "$review_stale"
stale_base="$(git -C "$review_stale" rev-parse HEAD)"
git -C "$review_stale" switch -q -c feat/tf-k3f9-stale
printf 'app\n' > "$review_stale/app.txt"
git -C "$review_stale" add app.txt
git -C "$review_stale" commit -qm "feat: app"
code_sha="$(git -C "$review_stale" rev-parse HEAD)"
write_review "$review_stale/docs/reviews/TF-k3f9.md" "$code_sha" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-1" "approve"
git -C "$review_stale" add docs/reviews/TF-k3f9.md
git -C "$review_stale" commit -qm "docs(review): add TF-k3f9 report"
printf 'fix\n' >> "$review_stale/app.txt"
git -C "$review_stale" add app.txt
git -C "$review_stale" commit -qm "fix: app"
expect "review-check exige re-review tras un fix de código" 1 "reviewed_sha" \
    run_in "$review_stale" bash "$BIN/review-check.sh" --range "$stale_base...HEAD"

fixed_sha="$(git -C "$review_stale" rev-parse HEAD)"
write_review "$review_stale/docs/reviews/TF-k3f9.md" "$fixed_sha" \
    "opencode-go/deepseek-v4-pro" "opencode-go/deepseek-v4.1-flash" "R-2" "approve"
git -C "$review_stale" add docs/reviews/TF-k3f9.md
git -C "$review_stale" commit -qm "docs(review): re-review after fix"
expect "review-check acepta la re-review con reviewed_sha al head" 0 "docs/reviews/TF-k3f9.md" \
    run_in "$review_stale" bash "$BIN/review-check.sh" --range "$stale_base...HEAD"

review_nolane="$TMP/review-nolane"
new_repo "$review_nolane"
printf 'seed\n' > "$review_nolane/seed.txt"
baseline "$review_nolane"
git -C "$review_nolane" switch -q -c feat/tf-t999-nolane
printf 'nota\n' > "$review_nolane/note.txt"
git -C "$review_nolane" add note.txt
git -C "$review_nolane" commit -qm "docs: note"
expect "review-check falla sin lane (fail-closed)" 1 "no se pudo leer 'lane:'" \
    run_in "$review_nolane" bash "$BIN/review-check.sh" --range HEAD~1...HEAD

# --- pr-body.sh ---

body_tpl="$TMP/pr-body-template"
mkdir -p "$body_tpl/.github"
printf 'Task: <ID>\nLane: <base|lite|full>\n\n## What\n\ncambio\n\nClass: T2\n' \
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
body_out="$(run_in "$body_manual" bash "$BIN/pr-body.sh" --task T2 --lane base --class T2 --body "$body_manual/body.md" 2>&1)" || true
if [ "$(printf '%s\n' "$body_out" | grep -c '^Task: T2$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$body_out" | grep -c '^Lane: base$')" -eq 1 ] &&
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

# --- pr-meta.sh (derivación de Task/Lane/Class de ship) ---

meta_repo="$TMP/pr-meta"
new_repo "$meta_repo"
mkdir -p "$meta_repo/docs"
printf 'lane: lite\n' > "$meta_repo/docs/lane.md"
printf 'seed\n' > "$meta_repo/seed.txt"
baseline "$meta_repo"
git -C "$meta_repo" switch -q -c feat/ws-a5pb-login

meta_out="$(run_in "$meta_repo" bash "$BIN/pr-meta.sh" --class T2 2>&1)" || true
if [ "$(printf '%s\n' "$meta_out" | grep -c '^Task: WS-a5pb$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$meta_out" | grep -c '^Lane: lite$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$meta_out" | grep -c '^Class: T2$')" -eq 1 ]; then
    ok "pr-meta deriva Task de la rama feat/<id-lower>-<slug>"
else
    ko "pr-meta deriva Task de la rama feat/<id-lower>-<slug>"
    printf '%s\n' "$meta_out" | sed 's/^/    /' >&2
fi

git -C "$meta_repo" switch -q -c fix/cc-9t5k-crash
meta_out="$(run_in "$meta_repo" bash "$BIN/pr-meta.sh" --class T2 2>&1)" || true
if [ "$(printf '%s\n' "$meta_out" | grep -c '^Task: CC-9t5k$')" -eq 1 ]; then
    ok "pr-meta deriva Task de la rama fix/<id-lower>-<slug>"
else
    ko "pr-meta deriva Task de la rama fix/<id-lower>-<slug>"
    printf '%s\n' "$meta_out" | sed 's/^/    /' >&2
fi

git -C "$meta_repo" switch -q -c feature/explicit
meta_out="$(run_in "$meta_repo" bash "$BIN/pr-meta.sh" --task B2 --lane full --class T1 2>&1)" || true
if [ "$(printf '%s\n' "$meta_out" | grep -c '^Task: B2$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$meta_out" | grep -c '^Lane: full$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$meta_out" | grep -c '^Class: T1$')" -eq 1 ]; then
    ok "pr-meta acepta --task, --lane y --class explícitos"
else
    ko "pr-meta acepta --task, --lane y --class explícitos"
    printf '%s\n' "$meta_out" | sed 's/^/    /' >&2
fi

meta_body="$TMP/pr-meta-body"
new_repo "$meta_body"
printf 'Task: B9\nLane: full\n\n## What\n\nmanual\n\nClass: T1\n' > "$meta_body/body.md"
meta_out="$(run_in "$meta_body" bash "$BIN/pr-meta.sh" --body-file "$meta_body/body.md" --body-out "$meta_body/clean.md" --class T2 2>&1)" || true
if [ "$(printf '%s\n' "$meta_out" | grep -c '^Task: B9$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$meta_out" | grep -c '^Lane: full$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$meta_out" | grep -c '^Class: T2$')" -eq 1 ] &&
    grep -q '^## What$' "$meta_body/clean.md" &&
    ! grep -qE '^(Task|Lane|Class):' "$meta_body/clean.md"; then
    ok "pr-meta deriva Task/Lane del body y lo limpia"
else
    ko "pr-meta deriva Task/Lane del body y lo limpia"
    printf '%s\n' "$meta_out" | sed 's/^/    /' >&2
fi

meta_flag="$TMP/pr-meta-flag"
new_repo "$meta_flag"
printf 'Task: viejo\nLane: base\n\n--task Z7\n\n## What\n\nflag\n' > "$meta_flag/body.md"
meta_out="$(run_in "$meta_flag" bash "$BIN/pr-meta.sh" --body-file "$meta_flag/body.md" --body-out "$meta_flag/clean.md" --class T2 2>&1)" || true
if [ "$(printf '%s\n' "$meta_out" | grep -c '^Task: Z7$')" -eq 1 ] &&
    [ "$(printf '%s\n' "$meta_out" | grep -c '^Lane: base$')" -eq 1 ] &&
    ! grep -q -- '--task' "$meta_flag/clean.md"; then
    ok "pr-meta acepta --task dentro del body y lo elimina"
else
    ko "pr-meta acepta --task dentro del body y lo elimina"
    printf '%s\n' "$meta_out" | sed 's/^/    /' >&2
fi

meta_stub="$TMP/pr-meta-bin"
mkdir -p "$meta_stub"
printf '#!/usr/bin/env bash\nprintf %%s "{\\"class\\":\\"T1\\"}"\n' > "$meta_stub/change-class"
chmod +x "$meta_stub/change-class"
meta_out="$(run_in "$meta_repo" env PATH="$meta_stub:$PATH" bash "$BIN/pr-meta.sh" --task T3 --lane lite 2>&1)" || true
if [ "$(printf '%s\n' "$meta_out" | grep -c '^Class: T1$')" -eq 1 ]; then
    ok "pr-meta deriva Class de change-class"
else
    ko "pr-meta deriva Class de change-class"
    printf '%s\n' "$meta_out" | sed 's/^/    /' >&2
fi

expect "pr-meta rechaza una lane inválida" 1 "Lane inválida" \
    run_in "$meta_repo" bash "$BIN/pr-meta.sh" --task T1 --lane huge

git -C "$meta_repo" switch -q -c feature/no-task
expect "pr-meta exige Task en una rama no-task" 1 "No pude derivar Task" \
    run_in "$meta_repo" bash "$BIN/pr-meta.sh" --lane lite

# --- lane-check.sh ---

lane_lite="$TMP/lane-lite"
new_repo "$lane_lite"
mkdir -p "$lane_lite/docs/decisions"
printf 'lane: lite\n' > "$lane_lite/docs/lane.md"
for doc in specs non-negotiables layout glossary; do
    printf 'Contenido real de %s.\n' "$doc" > "$lane_lite/docs/$doc.md"
done
printf 'Decisiones del proyecto.\n' > "$lane_lite/docs/decisions/README.md"
printf '# Living Task Queue\n\n- [ ] [TF-a1b2] #P2 Sample task\n' > "$lane_lite/docs/tasks.md"
baseline "$lane_lite"
expect "lane-check acepta un lite completo" 0 "lane lite" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"

printf '<!-- ¿Qué problema resuelve? -->\n' >> "$lane_lite/docs/layout.md"
expect "lane-check falla con comentario de plantilla" 1 "comentario de plantilla" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
expect "lane-check --warn no bloquea placeholders" 0 "comentario de plantilla" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh" --warn
printf 'Contenido real de layout.\n' > "$lane_lite/docs/layout.md"
printf '<!-- nota interna sin patron de plantilla -->\n' >> "$lane_lite/docs/layout.md"
expect "lane-check ignora un comentario HTML normal" 0 "lane lite" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
printf 'Contenido real de layout.\n' > "$lane_lite/docs/layout.md"

printf '| 1 | Regla | `tests/<archivo>` | pending |\n' >> "$lane_lite/docs/non-negotiables.md"
expect "lane-check detecta tests/<archivo>" 1 "placeholder 'tests/<archivo>'" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
printf 'Contenido real de non-negotiables.\n' > "$lane_lite/docs/non-negotiables.md"

printf '## <Término>\n' >> "$lane_lite/docs/glossary.md"
expect "lane-check detecta <Término>" 1 "placeholder '<Término>'" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
printf 'Contenido real de glossary.\n' > "$lane_lite/docs/glossary.md"

printf '## ADR-001: [Título corto de la decisión]\n' >> "$lane_lite/docs/decisions/README.md"
expect "lane-check detecta [Título corto" 1 "placeholder '[Título corto'" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
printf 'Decisiones del proyecto.\n' > "$lane_lite/docs/decisions/README.md"

printf -- '- [x] [TF-a1b2] Done task\n' >> "$lane_lite/docs/tasks.md"
expect "lane-check falla con [x] en docs/tasks.md" 1 "items [x]" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
printf '# Living Task Queue\n\n- [ ] [TF-a1b2] #P2 Sample task\n' > "$lane_lite/docs/tasks.md"

printf 'lane: base\n' > "$lane_lite/docs/lane.md"
printf 'README.\n' > "$lane_lite/README.md"
expect "lane-check acepta base con docs/tasks.md y README" 0 "lane base" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh" --lane base

printf '## <nombre de la feature>\n' >> "$lane_lite/README.md"
expect "lane-check falla con placeholder en base" 1 "placeholder '<nombre de la feature>'" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
: > "$lane_lite/.template"
expect "lane-check omite el repo plantilla" 0 "lane base" \
    run_in "$lane_lite" bash "$BIN/lane-check.sh"
rm -f "$lane_lite/.template"

lane_full="$TMP/lane-full"
new_repo "$lane_full"
mkdir -p "$lane_full/docs/meta" "$lane_full/docs/decisions"
printf 'lane: full\n' > "$lane_full/docs/lane.md"
for doc in specs non-negotiables layout glossary 01-discovery 02-requirements 03-architecture 04-pseudocode 06-testing; do
    printf 'Contenido real de %s.\n' "$doc" > "$lane_full/docs/$doc.md"
done
printf 'Decisiones del proyecto.\n' > "$lane_full/docs/decisions/README.md"
printf 'Propuesta real.\n' > "$lane_full/docs/meta/00-proposal-scope.md"
printf 'Entrega real.\n' > "$lane_full/docs/meta/07-delivery-handover.md"
printf '# Living Task Queue\n' > "$lane_full/docs/tasks.md"
baseline "$lane_full"
expect "lane-check acepta un full completo" 0 "lane full" \
    run_in "$lane_full" bash "$BIN/lane-check.sh"
rm "$lane_full/docs/06-testing.md"
expect "lane-check falla si falta un doc de full" 1 "docs/06-testing.md" \
    run_in "$lane_full" bash "$BIN/lane-check.sh"
printf 'Contenido real de 06-testing.\n' > "$lane_full/docs/06-testing.md"
: > "$lane_full/docs/decisions/README.md"
expect "lane-check falla con un doc vacío" 1 "está vacío" \
    run_in "$lane_full" bash "$BIN/lane-check.sh"

# --- lane.sh (lane y promote) ---

lane_cmd="$TMP/lane-cmd"
new_repo "$lane_cmd"
mkdir -p "$lane_cmd/docs"
printf 'lane: base\n' > "$lane_cmd/docs/lane.md"
for doc in specs non-negotiables layout glossary; do
    printf 'Contenido real de %s.\n' "$doc" > "$lane_cmd/docs/$doc.md"
done
cp -R "$BIN/../docs/_templates" "$lane_cmd/docs/"
printf 'keep\n' > "$lane_cmd/docs/keep.md"
baseline "$lane_cmd"

expect "lane lite crea docs/decisions/README.md" 0 "docs/decisions/README.md" \
    run_in "$lane_cmd" bash "$BIN/lane.sh" lane lite
if grep -qx 'lane: lite' "$lane_cmd/docs/lane.md" &&
    [ -f "$lane_cmd/docs/decisions/README.md" ] &&
    [ -f "$lane_cmd/docs/keep.md" ] &&
    [ ! -e "$lane_cmd/docs/01-discovery.md" ]; then
    ok "lane lite actualiza el lane y no borra docs"
else
    ko "lane lite actualiza el lane y no borra docs"
fi

lane_before="$(cd "$lane_cmd" && find docs -type f -print0 | sort -z | xargs -0 sha256sum)"
lane_out="$(run_in "$lane_cmd" bash "$BIN/lane.sh" lane lite 2>&1)" || true
lane_after="$(cd "$lane_cmd" && find docs -type f -print0 | sort -z | xargs -0 sha256sum)"
if [ "$lane_before" = "$lane_after" ] &&
    printf '%s\n' "$lane_out" | grep -q 'ya existe'; then
    ok "lane lite es idempotente"
else
    ko "lane lite es idempotente"
    printf '%s\n' "$lane_out" | sed 's/^/    /' >&2
fi

expect "promote full copia los docs de full" 0 "docs/01-discovery.md" \
    run_in "$lane_cmd" bash "$BIN/lane.sh" promote full
expect "promote full imprime el checklist" 0 "Checklist de promoción a full" \
    run_in "$lane_cmd" bash "$BIN/lane.sh" promote full
if grep -qx 'lane: full' "$lane_cmd/docs/lane.md" &&
    [ -f "$lane_cmd/docs/06-testing.md" ] &&
    [ -f "$lane_cmd/docs/meta/00-proposal-scope.md" ] &&
    [ -f "$lane_cmd/docs/meta/07-delivery-handover.md" ]; then
    ok "promote full deja el lane y los docs completos"
else
    ko "promote full deja el lane y los docs completos"
fi

full_before="$(cd "$lane_cmd" && find docs -type f -print0 | sort -z | xargs -0 sha256sum)"
full_out="$(run_in "$lane_cmd" bash "$BIN/lane.sh" promote full 2>&1)" || true
full_after="$(cd "$lane_cmd" && find docs -type f -print0 | sort -z | xargs -0 sha256sum)"
if [ "$full_before" = "$full_after" ] &&
    printf '%s\n' "$full_out" | grep -q 'ya existe'; then
    ok "promote full es idempotente"
else
    ko "promote full es idempotente"
    printf '%s\n' "$full_out" | sed 's/^/    /' >&2
fi

expect "lane rechaza bajar sin --force" 1 "--force" \
    run_in "$lane_cmd" bash "$BIN/lane.sh" lane lite
expect "lane permite bajar con --force" 0 "lane: lite" \
    run_in "$lane_cmd" bash "$BIN/lane.sh" lane lite --force
if [ -f "$lane_cmd/docs/01-discovery.md" ]; then
    ok "lane no borra docs al bajar"
else
    ko "lane no borra docs al bajar"
fi

# --- Justfile: checks planning/v1 ---

tasks_just="$TMP/tasks-just"
new_repo "$tasks_just"
mkdir -p "$tasks_just/docs"
printf '# Living Task Queue\n\n- [ ] [TF-a1b2] #P2 Open task\n' > "$tasks_just/docs/tasks.md"
baseline "$tasks_just"

just_tasks() {
    run_in "$tasks_just" just --justfile "$ROOT/Justfile" --working-directory "$tasks_just" "$@"
}

expect "just status muestra docs/tasks.md" 0 "TF-a1b2" \
    just_tasks status
expect "just check-tasks acepta docs/tasks.md sin [x]" 0 "OK" \
    just_tasks check-tasks
printf -- '- [x] [TF-c3d4] Done task\n' >> "$tasks_just/docs/tasks.md"
expect "just check-tasks rechaza [x] en docs/tasks.md" 1 "items [x]" \
    just_tasks check-tasks

# --- Justfile: ship pasa el body literal, sin interpolar ---
#
# Regresión del incidente P0.7: `printf '%s\n' "{{BODY}}"` ejecutaba los
# backticks y el `$()` del cuerpo del PR. El test usa un body que crea dos
# marcadores si se evalúa y comprueba que el PR recibe el texto intacto.

ship="$TMP/ship"
ship_origin="$TMP/ship-origin.git"
ship_bin="$TMP/ship-bin"
git init --bare -q "$ship_origin"
new_repo "$ship"
git -C "$ship" remote add origin "$ship_origin"
mkdir -p "$ship/bin" "$ship/docs" "$ship/.github"
cp "$BIN/pr-meta.sh" "$BIN/pr-body.sh" "$ship/bin/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$ship/bin/lane-check.sh"
chmod +x "$ship/bin/lane-check.sh"
printf 'lane: lite\n' > "$ship/docs/lane.md"
printf '# Pull request\n\nDescribe el cambio.\n' > "$ship/.github/pull_request_template.md"
printf 'base\n' > "$ship/file.txt"
git -C "$ship" add .
git -C "$ship" commit -qm "chore: base"
git -C "$ship" switch -qc feat/tf-k3f9-ship

mkdir -p "$ship_bin"
cat > "$ship_bin/gh" << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [ "${1:-} ${2:-}" = "pr view" ]; then
    exit 1
fi
if [ "${1:-} ${2:-}" = "pr create" ]; then
    shift 2
    while [ "$#" -gt 0 ]; do
        if [ "$1" = "--body-file" ] && [ "$#" -ge 2 ]; then
            cp "$2" "$GH_BODY_OUT"
        fi
        if [ "$1" = "--title" ] && [ "$#" -ge 2 ]; then
            printf '%s' "$2" > "$GH_TITLE_OUT"
        fi
        shift
    done
    exit 0
fi
exit 0
EOF
chmod +x "$ship_bin/gh"

marker="$TMP/ship-injected"
marker2="$TMP/ship-injected-subshell"
body='Body literal con `touch __M1__` y $(touch __M2__).'
body="${body//__M1__/$marker}"
body="${body//__M2__/$marker2}"
ship_body="$TMP/ship-body"
ship_title="$TMP/ship-title"
ship_out="$(run_in "$ship" env PATH="$ship_bin:$PATH" GH_BODY_OUT="$ship_body" \
    GH_TITLE_OUT="$ship_title" TITLE="test: título desde TITLE" \
    just --justfile "$ROOT/Justfile" --working-directory "$ship" \
    ship "test: ship literal" "$body" 2>&1)" || true
if [ -e "$marker" ] || [ -e "$marker2" ]; then
    ko "ship no ejecuta backticks ni \$() del body"
    printf '%s\n' "$ship_out" | sed 's/^/    /' >&2
elif [ -f "$ship_body" ] &&
    grep -Fq '`touch' "$ship_body" &&
    grep -Fq '$(touch' "$ship_body"; then
    ok "ship pasa el body literal (backticks y \$() intactos)"
else
    ko "ship no entregó el body literal al PR"
    printf '%s\n' "$ship_out" | sed 's/^/    /' >&2
fi

if [ "$(cat "$ship_title" 2> /dev/null || true)" = "test: título desde TITLE" ]; then
    ok "ship usa TITLE= para el título del PR"
else
    ko "ship no usó TITLE= para el título del PR"
    printf '%s\n' "$ship_out" | sed 's/^/    /' >&2
fi

# --- Justfile: gh con el repo fijado y --repo rechazado ---

gh_repo="$TMP/gh-repo"
new_repo "$gh_repo"
git -C "$gh_repo" remote add origin "git@github.com:acme/demo.git"
mkdir -p "$gh_repo/bin"
cp "$BIN/gh.sh" "$gh_repo/bin/gh.sh" 2> /dev/null || true

gh_bin="$TMP/gh-bin"
mkdir -p "$gh_bin"
printf '#!/usr/bin/env bash\nprintf "GH_REPO=%%s args=%%s\\n" "${GH_REPO:-}" "$*"\n' > "$gh_bin/gh"
chmod +x "$gh_bin/gh"

just_gh() {
    run_in "$gh_repo" env PATH="$gh_bin:$PATH" \
        just --justfile "$ROOT/Justfile" --working-directory "$gh_repo" "$@"
}

expect "just gh fija el repo del origin" 0 "GH_REPO=acme/demo args=pr view 3" \
    just_gh gh pr view 3
expect "just gh rechaza --repo" 2 "--repo" \
    just_gh gh --repo other/repo pr view 3
expect "just gh rechaza --repo=..." 2 "--repo" \
    just_gh gh pr view 3 --repo=other/repo
expect "just gh manda el merge a just merge" 2 "CONFIRM=merge just merge" \
    just_gh gh pr merge 3

gh_no_origin="$TMP/gh-no-origin"
mkdir -p "$gh_no_origin/bin"
cp "$BIN/gh.sh" "$gh_no_origin/bin/gh.sh"
expect "just gh falla sin origin" 2 "origin" \
    run_in "$gh_no_origin" env PATH="$gh_bin:$PATH" \
    just --justfile "$ROOT/Justfile" --working-directory "$gh_no_origin" gh pr view 3

# --- Justfile: worktree-remove usa el wrapper, no git directo ---

wt_repo="$TMP/wt-repo"
new_repo "$wt_repo"
wt_bin="$TMP/wt-bin"
mkdir -p "$wt_bin"
printf '#!/usr/bin/env bash\nprintf "worktree-remove %%s\\n" "$*"\n' > "$wt_bin/worktree-remove"
chmod +x "$wt_bin/worktree-remove"
expect "just worktree-remove delega en el wrapper" 0 "worktree-remove demo" \
    run_in "$wt_repo" env PATH="$wt_bin:$PATH" \
    just --justfile "$ROOT/Justfile" --working-directory "$wt_repo" worktree-remove demo

# --- Sandbox del selftest y guarda del repo real (P0.8) ---
#
# El incidente del 2026-12-04: un hook exportó GIT_DIR/GIT_INDEX_FILE, los
# repos temporales commitearon en el checkout real y quedaron core.bare=true y
# user.email=selftest. Unset aísla esas variables; el sandbox añade HOME
# temporal y GIT_CONFIG_GLOBAL=/dev/null, y la guarda mide el repo real antes y
# después para fallar si algo lo toca.

if [ -n "${SANDBOX_HOME:-}" ] && [ "${HOME:-}" = "$SANDBOX_HOME" ] &&
    [ "${GIT_CONFIG_GLOBAL:-}" = /dev/null ]; then
    ok "selftest usa HOME temporal y GIT_CONFIG_GLOBAL=/dev/null"
else
    ko "selftest usa HOME temporal y GIT_CONFIG_GLOBAL=/dev/null (HOME=${HOME:-})"
fi

guard_repo="$TMP/guard-real"
new_repo "$guard_repo"
git -C "$guard_repo" config user.email dev@example.com
git -C "$guard_repo" config user.name dev
printf 'seed\n' > "$guard_repo/seed.txt"
baseline "$guard_repo"

guard_before="$TMP/guard-before"
if bash "$BIN/repo-guard.sh" snapshot "$guard_repo" > "$guard_before"; then
    ok "repo-guard toma un snapshot del repo real"
    expect "repo-guard acepta un repo intacto" 0 "intacto" \
        bash "$BIN/repo-guard.sh" verify "$guard_repo" "$guard_before"

    # Reproducción del incidente: GIT_DIR apunta al repo real y un repo temp
    # escribe su configuración. La guarda debe detectarlo.
    guard_other="$TMP/guard-other"
    new_repo "$guard_other"
    env GIT_DIR="$guard_repo/.git" GIT_INDEX_FILE="$guard_repo/.git/index" \
        git -C "$guard_other" config core.bare true
    env GIT_DIR="$guard_repo/.git" GIT_INDEX_FILE="$guard_repo/.git/index" \
        git -C "$guard_other" config user.email selftest@example.invalid
    expect "repo-guard detecta core.bare y user.email cambiados" 1 "core.bare" \
        bash "$BIN/repo-guard.sh" verify "$guard_repo" "$guard_before"
    expect "repo-guard nombra el autor contaminado" 1 "selftest@example.invalid" \
        bash "$BIN/repo-guard.sh" verify "$guard_repo" "$guard_before"
else
    ko "repo-guard toma un snapshot del repo real"
fi

# --- lane-check rechaza autores de sandbox (@*.invalid) ---

lane_authors="$TMP/lane-authors"
new_repo "$lane_authors"
mkdir -p "$lane_authors/docs"
printf 'lane: base\n' > "$lane_authors/docs/lane.md"
: > "$lane_authors/.template"
git -C "$lane_authors" config user.email dev@example.com
git -C "$lane_authors" config user.name dev
baseline "$lane_authors"
authors_base="$(git -C "$lane_authors" rev-parse HEAD)"

printf 'valid\n' > "$lane_authors/valid.txt"
git -C "$lane_authors" add valid.txt
git -C "$lane_authors" commit -qm "docs: valid author"
expect "lane-check acepta autores con email válido" 0 "lane base" \
    run_in "$lane_authors" bash "$BIN/lane-check.sh" --range "$authors_base...HEAD"

authors_before_author="$(git -C "$lane_authors" rev-parse HEAD)"
printf 'invalid author\n' > "$lane_authors/invalid-author.txt"
git -C "$lane_authors" add invalid-author.txt
git -C "$lane_authors" commit -qm "docs: invalid author" \
    --author='selftest <selftest@example.invalid>'
expect "lane-check rechaza un autor @*.invalid" 1 "autor @*.invalid" \
    run_in "$lane_authors" bash "$BIN/lane-check.sh" --range "$authors_before_author...HEAD"

authors_before_committer="$(git -C "$lane_authors" rev-parse HEAD)"
printf 'invalid committer\n' > "$lane_authors/invalid-committer.txt"
git -C "$lane_authors" add invalid-committer.txt
GIT_COMMITTER_EMAIL=selftest@example.invalid \
    git -C "$lane_authors" commit -qm "docs: invalid committer"
expect "lane-check rechaza un committer @*.invalid" 1 "committer @*.invalid" \
    run_in "$lane_authors" bash "$BIN/lane-check.sh" --range "$authors_before_committer...HEAD"

expect "lane-check falla con un rango inválido" 1 "Rango inválido" \
    run_in "$lane_authors" bash "$BIN/lane-check.sh" --range does-not-exist...HEAD

# --- gate mínimo Fase 0 (sin código fuente vs con código fuente) ---

phase0_repo="$TMP/phase0-gate"
new_repo "$phase0_repo"
mkdir -p "$phase0_repo/bin" "$phase0_repo/docs" "$phase0_repo/.agents/skills/demo"
cp "$BIN/gate.sh" "$BIN/check-stubs.sh" "$BIN/check-todos.sh" "$BIN/secret-scan.sh" "$BIN/skills-lint" "$phase0_repo/bin/"
cat > "$phase0_repo/.agents/skills/demo/SKILL.md" << 'EOF'
---
name: demo
description: Demo skill for Phase 0 gate test.
scope: base
---

# Demo
EOF
cat > "$phase0_repo/Justfile" << 'EOF'
lint:
    echo "✗ FASE 0: define 'lint'" >&2
    exit 1
test:
    echo "✗ FASE 0: define 'test'" >&2
    exit 1
EOF
cat > "$phase0_repo/docs/tasks.md" << 'EOF'
# Living Task Queue
- [ ] [TF-a1b2] #P1 Init repo
EOF
printf 'base\n' > "$phase0_repo/README.md"
git -C "$phase0_repo" add .
expect "gate permite Fase 0 sin código fuente (gitleaks + skills + tasks)" 0 "omit" \
    run_in "$phase0_repo" env GATE_SKIP_GOV=1 bash bin/gate.sh

mkdir -p "$phase0_repo/src"
printf 'print("hi")\n' > "$phase0_repo/src/main.py"
expect "gate bloquea stubs cuando ya existe código fuente" 1 "el stack no está definido" \
    run_in "$phase0_repo" env GATE_SKIP_GOV=1 bash bin/gate.sh

# --- check-todos.sh (solo líneas añadidas en staging) ---

todos_repo="$TMP/todos-check"
new_repo "$todos_repo"
mkdir -p "$todos_repo/src" "$todos_repo/docs" "$todos_repo/bin"
printf 'print("legacy TODO: ya commiteado")\n' > "$todos_repo/src/legacy.py"
baseline "$todos_repo"

printf 'print("ok")\n' > "$todos_repo/src/app.py"
git -C "$todos_repo" add src/app.py
expect "check-todos pasa sin marcadores nuevos (aunque haya TODO previo)" 0 "Sin marcadores" \
    run_in "$todos_repo" bash "$BIN/check-todos.sh"

printf '# TODO: resolver\n' >> "$todos_repo/src/app.py"
git -C "$todos_repo" add src/app.py
expect "check-todos falla con TODO añadido en código staged" 1 "src/app.py" \
    run_in "$todos_repo" bash "$BIN/check-todos.sh"

printf 'x = 1 # FIXME: arreglar\n' > "$todos_repo/src/app.py"
git -C "$todos_repo" add src/app.py
expect "check-todos falla con FIXME añadido en código staged" 1 "src/app.py" \
    run_in "$todos_repo" bash "$BIN/check-todos.sh"

git -C "$todos_repo" reset -q HEAD src/app.py
rm -f "$todos_repo/src/app.py"
printf '# Notas\n\n- TODO: pendiente en doc\n' > "$todos_repo/README.md"
printf '# Spec\n\n- FIXME: pendiente en docs\n' > "$todos_repo/docs/notes.md"
mkdir -p "$todos_repo/sub"
printf '# Sub\n\n- TODO: en subcarpeta\n' > "$todos_repo/sub/guide.md"
git -C "$todos_repo" add README.md docs/notes.md sub/guide.md
expect "check-todos ignora *.md y docs/**" 0 "-" \
    run_in "$todos_repo" bash "$BIN/check-todos.sh"

guard_checked=1
if [ -n "${REAL_BEFORE:-}" ] &&
    bash "$BIN/repo-guard.sh" verify "$ROOT" "$REAL_BEFORE" > "$TMP/real-after.log" 2>&1; then
    ok "el selftest no cambió core.bare, user.email ni HEAD del repo real"
else
    ko "el selftest no cambió core.bare, user.email ni HEAD del repo real"
    [ -f "$TMP/real-after.log" ] && sed 's/^/    /' "$TMP/real-after.log" >&2
fi

if [ "$failed" -eq 0 ]; then
    echo "✓ [selftest] ${passed} checks OK"
    exit 0
fi

echo "✗ [selftest] ${failed} fallo(s), ${passed} OK" >&2
exit 1
