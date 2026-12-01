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

echo "→ [self-gate] Sintaxis de Python..."
python3 -m py_compile .agents/skills/kanvas/kanvas.py || rc=1

echo "→ [self-gate] Kanvas (estado y dependencias)..."
python3 .agents/skills/kanvas/kanvas.py check || rc=1

if [ "$rc" -eq 0 ]; then
    echo "✓ [self-gate] OK"
fi

exit "$rc"
