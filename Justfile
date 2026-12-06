# Forge project — task runner
# El estado vive en kanvas.json. El agente usa `kanvas`; el humano aprueba,
# revisa y marca done en el board (`just board`).

# Los argumentos llegan al script como $1, $2… sin interpolarse en la receta.
# `just ship` lo necesita: el body de un PR es texto libre y un backtick o un
# `$()` interpolado se ejecutaría (incidente P0.7).
set positional-arguments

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
    # gitleaks lo instala el toolchain del nodo (mise); el setup solo verifica
    # y deja el pre-commit armado. No es enforcement: el gate del host decide.
    command -v gitleaks >/dev/null 2>&1 ||
        { echo "✗ Falta gitleaks (mise install gitleaks)."; exit 1; }
    just install-hooks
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

# Pregunta al humano: el board muestra la tarea en espera hasta la respuesta.
ask ID MSG:
    bin/kanvas ask "{{ID}}" "{{MSG}}"

# Detalle de una tarea: descripción, dependencias y notas.
show ID:
    bin/kanvas show "{{ID}}"

# Propone grupos y tareas en lote desde un JSON (plan >3 tareas).
batch FILE:
    #!/usr/bin/env bash
    set -euo pipefail
    [ -f "{{FILE}}" ] || { echo "Falta el archivo JSON: {{FILE}}" >&2; exit 1; }
    bin/kanvas batch --file "{{FILE}}"

propose GROUP TITLE MSG:
    bin/kanvas propose "{{GROUP}}" "{{TITLE}}" "{{MSG}}"

group NAME:
    bin/kanvas add-group "{{NAME}}"

# Passthrough para el resto de comandos de Kanvas.
task *ARGS:
    bin/kanvas {{ARGS}}

board:
    bin/kanvas serve

# Verifica el reporte de review: secciones, disclosure y procedencia (lite/full).
review ID:
    bash bin/review-check.sh "{{ID}}"

# Verifica los docs del lane y el flag YOLO. Sin flags usa modo estricto.
lane-check *ARGS:
    bash bin/lane-check.sh {{ARGS}}

# Copia los docs que falten para el lane y actualiza docs/lane.md. No borra.
lane TARGET *ARGS:
    bash bin/lane.sh lane "{{TARGET}}" {{ARGS}}

# Promociona el lane: `lane` + checklist. Bajar de lane exige --force humano.
promote TARGET *ARGS:
    bash bin/lane.sh promote "{{TARGET}}" {{ARGS}}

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

# gh con el repo del origin fijado. Rechaza `--repo` y `gh pr merge`; el merge
# va por `CONFIRM=merge just merge` y el wrapper valida el destino.
gh *ARGS:
    #!/usr/bin/env bash
    set -euo pipefail
    bash bin/gh.sh "$@"

# Quita un worktree con las validaciones de dotfiles: rechaza vacío, `/`, rutas
# fuera de la raíz, ramas protegidas y worktrees sin mergear o sucios.
worktree-remove SLUG:
    #!/usr/bin/env bash
    set -euo pipefail
    command -v worktree-remove > /dev/null 2>&1 ||
        {
            echo "✗ Falta worktree-remove (dotfiles); no uses 'git worktree remove'." >&2
            exit 1
        }
    worktree-remove "$1"

# Publica la rama actual: commit, push y PR. No mergea.
# Deriva Task: de task/<ID> (o `--task <ID>`) y Lane: de docs/lane.md; si el
# body no trae esas líneas, las añade al principio sin tocar el resto.
# El body es literal: llega por argumento y se escribe con printf, sin `eval`
# ni interpolación de la receta (backticks y `$()` no se ejecutan).
ship MSG *BODY:
    #!/usr/bin/env bash
    set -euo pipefail
    msg="$1"
    shift
    body="$*"
    branch="$(git branch --show-current)"
    if [ -z "$branch" ] || [ "$branch" = "main" ]; then
        echo "Crea una rama task/<ID> primero." >&2
        exit 1
    fi
    bash bin/lane-check.sh --strict
    git add -A
    if git diff --cached --quiet; then
        echo "Sin cambios nuevos; publico el HEAD actual."
    else
        git commit -m "$msg"
    fi
    git push -u origin "$branch"
    if gh pr view "$branch" --json number >/dev/null 2>&1; then
        echo "PR existente: $(gh pr view "$branch" --json url --jq .url)"
        exit 0
    fi
    body_file="$(mktemp)"
    clean_body="$(mktemp)"
    meta_file="$(mktemp)"
    pr_body="$(mktemp)"
    trap 'rm -f "$body_file" "$clean_body" "$meta_file" "$pr_body"' EXIT
    printf '%s\n' "$body" > "$body_file"
    bash bin/pr-meta.sh --branch "$branch" --body-file "$body_file" --body-out "$clean_body" > "$meta_file"
    task="$(sed -n 's/^Task:[[:space:]]*//p' "$meta_file" | head -n 1)"
    lane="$(sed -n 's/^Lane:[[:space:]]*//p' "$meta_file" | head -n 1)"
    class="$(sed -n 's/^Class:[[:space:]]*//p' "$meta_file" | head -n 1)"
    if grep -q '[^[:space:]]' "$clean_body"; then
        bash bin/pr-body.sh --task "$task" --lane "$lane" --class "$class" --body "$clean_body" > "$pr_body"
    else
        bash bin/pr-body.sh --task "$task" --lane "$lane" --class "$class" > "$pr_body"
    fi
    # El título explícito gana al asunto del último commit. `TITLE=` evita que
    # un commit de fix o un merge de main defina el título del PR.
    title="${TITLE:-$(git log -1 --pretty=%s)}"
    if [ -z "$title" ]; then
        echo "El título del PR está vacío; pasa TITLE=\"...\"." >&2
        exit 1
    fi
    gh pr create --base main --head "$branch" --title "$title" --body-file "$pr_body"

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
    bash bin/lane-check.sh --strict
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

# Gate completo pre-commit: lane (aviso) + lint + test + Kanvas.
# En el repo plantilla, bin/gate.sh detecta el remoto y usa bin/self-gate.sh.
# lane-check --warn no bloquea la Fase 0; ship y merge usan el modo estricto.
gate:
    #!/usr/bin/env bash
    set -euo pipefail
    bash bin/lane-check.sh --warn || true
    bash bin/gate.sh

# Gate offline para la caja paude: mismo gate menos Kanvas y sin red.
# La caja no alcanza el Kanvas del host; no se arregla abriendo la red.
gate-box:
    #!/usr/bin/env bash
    set -euo pipefail
    GATE_SKIP_KANVAS=1 bash bin/gate.sh

# Gate del repo plantilla: bash + Python + Kanvas.
# Los proyectos no lo usan; su gate es `gate`.
self-gate:
    bash bin/self-gate.sh

# Autotest del tooling de gobernanza (gates, review, lane y PR).
selftest:
    bash bin/selftest.sh

dev:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "✗ FASE 0: define 'dev' en el Justfile (uvicorn, vite, cargo run...)." >&2
    exit 1
