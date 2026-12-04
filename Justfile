# Forge project — task runner
# El estado vive en kanvas.json. El agente usa `kanvas`; el humano aprueba,
# revisa y marca done en el board (`just board`).

default:
    @just --list

# --- Kanvas (estado) ---

# Comprueba el tablero, instala Kanvas si falta y prepara el entorno.
setup:
    #!/usr/bin/env bash
    set -euo pipefail
    test -x bin/kanvas || { echo "Falta bin/kanvas"; exit 1; }
    if [ ! -f .agents/skills/kanvas/kanvas.py ]; then
        uvx kanvas-board init
    fi
    bash bin/setup
    if command -v opencode &>/dev/null; then
        mkdir -p .opencode
        ln -sfn ../.agents/agents .opencode/agent
    fi
    test -f .pi/settings.json || echo "⚠ Falta .pi/settings.json para aislamiento de skills."
    bin/kanvas status
    echo "✓ Tablero Kanvas y entorno de agentes OK."

status:
    bin/kanvas status

ready:
    bin/kanvas ready

start ID:
    bin/kanvas start {{ID}}

# `just finish <ID> "<summary>"`: mueve la tarea a review. El reporte se
# escribe después; `just review <ID>` lo valida.
finish ID MSG:
    #!/usr/bin/env bash
    set -euo pipefail
    bin/kanvas finish "{{ID}}" -m "{{MSG}}"
    if grep -qE '^lane: (lite|full)' docs/lane.md 2>/dev/null; then
        echo "Siguiente: un revisor con contexto limpio escribe docs/reviews/{{ID}}.md."
        echo "Commitea el reporte literal y valida con: just review {{ID}}"
    fi

note ID MSG:
    bin/kanvas note "{{ID}}" "{{MSG}}"

propose GROUP TITLE MSG:
    bin/kanvas propose "{{GROUP}}" "{{TITLE}}" "{{MSG}}"

group NAME:
    bin/kanvas add-group "{{NAME}}"

# Passthrough para el resto de comandos de Kanvas.
task *ARGS:
    bin/kanvas {{ARGS}}

board:
    bin/kanvas serve

# Verifica el reporte de review (lite/full; en tiny no es obligatorio).
review ID:
    bash bin/review-check.sh "{{ID}}"

commit MSG:
    git add -A
    git commit -m "{{MSG}}"

# Commitea el RED de TDD: solo tests (o RED_PATHS) y la suite debe fallar.
red MSG:
    #!/usr/bin/env bash
    set -euo pipefail
    paths="${RED_PATHS:-tests}"
    [ -n "$paths" ] || { echo "RED_PATHS está vacío" >&2; exit 1; }
    # RED_PATHS acepta varios paths separados por espacios.
    git add -- $paths
    RED=1 git commit -m "test: {{MSG}}"

# Publica la rama actual: commit, push y PR. No mergea.
# Deriva Task: de task/<ID> (o `--task <ID>`) y Lane: de docs/lane.md; si el
# body no trae esas líneas, las añade al principio sin tocar el resto.
ship MSG *BODY:
    #!/usr/bin/env bash
    set -euo pipefail
    branch="$(git branch --show-current)"
    if [ -z "$branch" ] || [ "$branch" = "main" ]; then
        echo "Crea una rama task/<ID> primero." >&2
        exit 1
    fi
    git add -A
    if git diff --cached --quiet; then
        echo "Sin cambios nuevos; publico el HEAD actual."
    else
        git commit -m "{{MSG}}"
    fi
    git push -u origin "$branch"
    if gh pr view "$branch" --json number >/dev/null 2>&1; then
        echo "PR existente: $(gh pr view "$branch" --json url --jq .url)"
        exit 0
    fi
    raw_body="{{BODY}}"
    task="${TASK:-}"
    if [ -z "$task" ] && [[ "$raw_body" =~ (^|[[:space:]])--task(=|[[:space:]]+)([A-Za-z0-9._-]+) ]]; then
        task="${BASH_REMATCH[3]}"
        raw_body="$(printf '%s\n' "$raw_body" | sed -E 's/(^|[[:space:]])--task(=|[[:space:]]+)[A-Za-z0-9._-]+/\1/g' | sed -E '1s/^[[:space:]]+//')"
    fi
    case "$branch" in
        task/*) [ -n "$task" ] || task="${branch#task/}" ;;
    esac
    if [ -z "$task" ]; then
        task="$(printf '%s\n' "$raw_body" | sed -n 's/^Task:[[:space:]]*//p' | head -n 1)"
    fi
    if [ -z "$task" ]; then
        echo "✗ No pude derivar Task: usa la rama task/<ID> o --task <ID>." >&2
        exit 1
    fi
    lane="${LANE:-}"
    if [ -z "$lane" ] && [ -f docs/lane.md ]; then
        lane="$(sed -n 's/^lane:[[:space:]]*\([^[:space:]#]*\).*/\1/p' docs/lane.md | head -n 1)"
    fi
    if [ -z "$lane" ]; then
        lane="$(printf '%s\n' "$raw_body" | sed -n 's/^Lane:[[:space:]]*//p' | head -n 1)"
    fi
    case "$lane" in
        tiny | lite | full) ;;
        *)
            echo "✗ No pude derivar Lane: revisa docs/lane.md o pasa Lane: en el body." >&2
            exit 1
            ;;
    esac
    class="T2"
    if command -v change-class >/dev/null 2>&1; then
        derived="$(change-class --json 2>/dev/null | sed -n 's/.*"class":[[:space:]]*"\(T[12]\)".*/\1/p' | head -n 1)"
        if [ -n "$derived" ]; then
            class="$derived"
        fi
    fi
    body_file="$(mktemp)"
    pr_body="$(mktemp)"
    trap 'rm -f "$body_file" "$pr_body"' EXIT
    if [ -n "${raw_body//[[:space:]]/}" ]; then
        printf '%s\n' "$raw_body" > "$body_file"
        bash bin/pr-body.sh --task "$task" --lane "$lane" --class "$class" --body "$body_file" > "$pr_body"
    else
        bash bin/pr-body.sh --task "$task" --lane "$lane" --class "$class" > "$pr_body"
    fi
    gh pr create --base main --head "$branch" --title "$(git log -1 --pretty=%s)" --body-file "$pr_body"

# Requiere autorización humana: CONFIRM=merge just merge. Corre el gate y mergea
# con merge-pr; no hay fallback a `gh`. Rutas protegidas por la política:
# CONFIRM_PROTECTED=1 CONFIRM=merge just merge.
merge:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "${CONFIRM:-}" != "merge" ]; then
        echo "Revisa el PR y ejecuta: CONFIRM=merge just merge" >&2
        exit 1
    fi
    branch="$(git branch --show-current)"
    if [ -z "$branch" ] || [ "$branch" = "main" ]; then
        echo "Estás en main; no hay PR que mergear." >&2
        exit 1
    fi
    merge_pr="${MERGE_PR:-$(command -v merge-pr || true)}"
    if [ -z "$merge_pr" ]; then
        echo "✗ Falta merge-pr; no hay fallback a \`gh\`." >&2
        echo "  Instala merge-pr y ejecuta a mano:" >&2
        echo "    merge-pr --branch '$branch' --authorized-by \"\${AUTHORIZED_BY:-\$USER}\"" >&2
        exit 1
    fi
    just gate
    args=(--branch "$branch" --authorized-by "${AUTHORIZED_BY:-${USER:-human}}")
    if [ "${CONFIRM_PROTECTED:-0}" = "1" ]; then
        args+=(--confirm-protected)
    fi
    "$merge_pr" "${args[@]}"

# Tras el merge: vuelve a main, actualiza y borra la rama local.
done:
    #!/usr/bin/env bash
    set -euo pipefail
    branch="$(git branch --show-current)"
    if [ -n "$branch" ] && [ "$branch" != "main" ]; then
        git switch main
        git pull --ff-only
        git branch -d "$branch"
    else
        git switch main
        git pull --ff-only
    fi
    git fetch --prune

# Instalar los hooks de git: gate pre-commit, bootstrap y limpieza de worktrees
install-hooks:
    #!/usr/bin/env bash
    set -euo pipefail
    # Hooks locales del repo, no el core.hooksPath global: en un nodo con
    # dotfiles, el dispatcher global ejecuta el pre-commit local; sin él, el
    # hook local funciona igual.
    common="$(git rev-parse --path-format=absolute --git-common-dir)"
    hooks_dir="$common/hooks"
    mkdir -p "$hooks_dir"
    cp bin/pre-commit "$hooks_dir/pre-commit"
    cp bin/post-checkout "$hooks_dir/post-checkout"
    cp bin/post-merge "$hooks_dir/post-merge"
    chmod +x "$hooks_dir/pre-commit" "$hooks_dir/post-checkout" "$hooks_dir/post-merge"
    echo "✓ Hooks pre-commit, post-checkout y post-merge instalados en ${hooks_dir}."

# Compara la gobernanza del proyecto con el template base (no aplica cambios).
governance-diff:
    bash bin/governance-diff

# Valida frontmatter, scope y referencias de las skills.
skills-lint:
    bash bin/skills-lint

# --- Calidad (gates) ---
# FASE 0: el design reviewer sustituye los targets lint/test/dev por los reales del
# stack. Mientras sigan siendo stubs FALLAN: un gate que sale con 0 sin haber
# ejecutado nada es peor que ninguno (ver bin/check-stubs.sh).

lint:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "✗ FASE 0: define 'lint' en el Justfile (ruff, eslint, prettier --check...)." >&2
    exit 1

test:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "✗ FASE 0: define 'test' en el Justfile (pytest, vitest, go test...)." >&2
    exit 1

# Gate completo pre-commit: lint + test + Kanvas
# En el repo plantilla, bin/gate.sh detecta el remoto y usa bin/self-gate.sh.
gate:
    #!/usr/bin/env bash
    set -euo pipefail
    bash bin/gate.sh

# Gate del repo plantilla: bash + Python + Kanvas.
# Los proyectos no lo usan; su gate es `gate`.
self-gate:
    bash bin/self-gate.sh

# Autotest del tooling de gobernanza (red-gate, review-check).
selftest:
    bash bin/selftest.sh

dev:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "✗ FASE 0: define 'dev' en el Justfile (uvicorn, vite, cargo run...)." >&2
    exit 1
