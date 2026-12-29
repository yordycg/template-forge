#!/usr/bin/env bash
# self-gate.sh — gate del repo plantilla, no de los proyectos.
#
# El template no tiene stack propio: sus `lint`/`test` son stubs de Fase 0 a
# propósito. Este gate comprueba lo que sí puede comprobarse aquí: sintaxis de
# los scripts, sintaxis de Python e integridad del grafo de tareas.
#
# Los proyectos usan `bin/gate.sh` (lint + test + tasks check).
set -euo pipefail

rc=0

echo "→ [self-gate] Sintaxis de scripts bash..."
while IFS= read -r file; do
    bash -n "$file" || rc=1
done < <(grep -rl '^#!/usr/bin/env bash' bin/ 2>/dev/null || true)

echo "→ [self-gate] Skills (frontmatter, scope y referencias)..."
bash bin/skills-lint || rc=1

echo "→ [self-gate] Marcadores pendientes..."
bash bin/check-todos.sh || rc=1

echo "→ [self-gate] Secretos..."
if command -v gitleaks >/dev/null 2>&1; then
    log="$(mktemp)"
    if ! bash bin/secret-scan.sh >"$log" 2>&1; then
        cat "$log" >&2
        rc=1
    fi
    rm -f "$log"
else
    echo "✗ gitleaks no está instalado (mise install gitleaks)" >&2
    rc=1
fi

echo "→ [self-gate] Tareas (planning/v1)..."
if [ -e kanvas.json ] || [ -e bin/kanvas ] || [ -e docs/_templates/05-decisions.md ]; then
    echo "✗ [self-gate] Artefactos legacy presentes (kanvas.json / bin/kanvas / 05-decisions.md)" >&2
    rc=1
elif [ ! -f docs/tasks.md ]; then
    echo "✗ [self-gate] Falta docs/tasks.md (planning/v1)" >&2
    rc=1
elif grep -Eq '^[[:space:]]*[-*][[:space:]]+\[[xX]\]' docs/tasks.md; then
    echo "✗ [self-gate] docs/tasks.md contiene items [x] prohibidos por planning/v1" >&2
    rc=1
elif command -v gov >/dev/null 2>&1 && [ "${GATE_SKIP_GOV:-0}" != "1" ]; then
    gov check || rc=1
else
    echo "✓ docs/tasks.md OK"
fi

echo "→ [self-gate] Autotest del tooling (gates, review, lane, PR)..."
bash bin/selftest.sh || rc=1

if [ "$rc" -eq 0 ]; then
    echo "✓ [self-gate] OK"
fi

exit "$rc"
