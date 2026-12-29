# Forge project — task runner
# El estado de tareas vive en docs/tasks.md (planning/v1).

# Los argumentos llegan al script como $1, $2… sin interpolarse en la receta.
# `just ship` lo necesita: el body de un PR es texto libre y un backtick o un
# `$()` interpolado se ejecutaría (incidente P0.7).
set positional-arguments

default:
    @just --list

# --- planning/v1 (estado) ---

# Comprueba la cola planning/v1 y prepara el entorno del repo.
setup:
    #!/usr/bin/env bash
    set -euo pipefail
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
    just status
    echo "✓ Cola planning/v1 y entorno de agentes OK."

# Muestra la cola viva de tareas abiertas (docs/tasks.md).
status:
    @cat docs/tasks.md

# Valida docs/tasks.md bajo planning/v1 (usa gov si está disponible).
check-tasks:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -f docs/tasks.md ] && grep -Eq '^[[:space:]]*[-*][[:space:]]+\[[xX]\]' docs/tasks.md; then
        echo "✗ docs/tasks.md contiene items [x] prohibidos por planning/v1" >&2
        exit 1
    fi
    if command -v gov >/dev/null 2>&1; then
        gov check
    else
        echo "✓ docs/tasks.md OK"
    fi

# Prepara la tarea para review e imprime los pasos de cierre (planning/v1).
finish ID MSG="":
    #!/usr/bin/env bash
    set -euo pipefail
    if grep -qE '^lane: (lite|full)' docs/lane.md 2>/dev/null; then
        echo "Siguiente (lane lite/full): un revisor con contexto limpio escribe docs/reviews/{{ID}}.md."
        echo "Commitea el reporte literal y valida con: just review {{ID}}"
    fi
    echo "Para cerrar {{ID}} bajo planning/v1: closeout --finish --task {{ID}} (añade 'Closes: {{ID}}' al commit)."
    if [ -n "{{MSG}}" ]; then
        echo "Resumen: {{MSG}}"
    fi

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

# Commitea solo los cambios ya preparados (git add).
commit MSG:
    #!/usr/bin/env bash
    set -euo pipefail
    if git diff --cached --quiet; then
        echo "✗ No hay cambios en staging. Ejecuta 'git add <archivos>' primero." >&2
        exit 1
    fi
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
# Deriva Task: de feat/<id-lower>-<slug> / fix/<id-lower>-<slug> (o `--task <ID>`)
# y Lane: de docs/lane.md; si el body no trae esas líneas, las añade al principio
# sin tocar el resto.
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
        echo "Crea una rama feat/<id-lower>-<slug> o fix/<id-lower>-<slug> primero." >&2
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

# Merge explícito con autorización humana (Yellow-UI/sin tests y Red):
# CONFIRM=merge just merge (añadir CONFIRM_PROTECTED=1 en rutas protegidas).
# Para Green y Yellow-backend con tests, usa `merge-pr --wait` directamente.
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

# Ejecuta fitness functions de arquitectura del proyecto si existen.
check-arch:
    #!/usr/bin/env bash
    set -euo pipefail
    shopt -s nullglob
    found=0
    for candidate in bin/check-arch scripts/check-arch.*; do
        if [ -f "$candidate" ] && [ -x "$candidate" ]; then
            echo "→ [check-arch] Ejecutando ${candidate}..."
            "./$candidate"
            found=1
        fi
    done
    if [ "$found" -eq 0 ]; then
        echo "· [check-arch] Sin fitness function ejecutable (bin/check-arch o scripts/check-arch.*); no-op."
    fi

# Gate completo pre-commit: lane (aviso) + check-arch + lint + test + planning/v1.
# En el repo plantilla, bin/gate.sh detecta el remoto y usa bin/self-gate.sh.
# lane-check --warn no bloquea la Fase 0; ship y merge usan el modo estricto.
gate:
    #!/usr/bin/env bash
    set -euo pipefail
    bash bin/lane-check.sh --warn || true
    just check-arch
    bash bin/gate.sh

# Gate offline para la caja paude: mismo gate sin gov y sin red.
gate-box:
    #!/usr/bin/env bash
    set -euo pipefail
    GATE_SKIP_GOV=1 bash bin/gate.sh

# Gate del repo plantilla: bash + skills + secretos + planning/v1 + selftest.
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
