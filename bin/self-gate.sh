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

echo "→ [self-gate] Kanvas (estado y dependencias)..."
if [ "${GATE_SKIP_KANVAS:-0}" = "1" ]; then
    echo "· [self-gate] Kanvas omitido (gate-box offline)"
else
    bin/kanvas check || rc=1
fi

echo "→ [self-gate] Autotest del tooling (gates, review, lane, PR)..."
bash bin/selftest.sh || rc=1

if [ "$rc" -eq 0 ]; then
    echo "✓ [self-gate] OK"
fi

exit "$rc"
