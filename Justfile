# Videcoding project — task runner
# El estado vive en kanvas.json. El agente usa `kanvas`; el humano aprueba,
# revisa y marca done en el board (`just board`).

default:
    @just --list

# --- Kanvas (estado) ---

# Comprueba el tablero y el entorno de agentes.
setup:
    #!/usr/bin/env bash
    set -euo pipefail
    test -f .agents/skills/kanvas/kanvas.py || { echo "Falta .agents/skills/kanvas/"; exit 1; }
    test -f kanvas.json || python3 .agents/skills/kanvas/kanvas.py init
    if command -v opencode &>/dev/null; then
        mkdir -p .opencode
        ln -sfn ../.agents/agents .opencode/agent
    fi
    test -f .pi/settings.json || echo "⚠ Falta .pi/settings.json para aislamiento de skills."
    python3 .agents/skills/kanvas/kanvas.py status
    echo "✓ Tablero Kanvas y entorno de agentes OK."

status:
    python3 .agents/skills/kanvas/kanvas.py status

ready:
    python3 .agents/skills/kanvas/kanvas.py ready

start ID:
    python3 .agents/skills/kanvas/kanvas.py start {{ID}}

# `just finish <ID> "<summary>"`. En lite/full exige el review.
finish ID MSG:
    #!/usr/bin/env bash
    set -euo pipefail
    if grep -qE '^lane: (lite|full)' docs/lane.md 2>/dev/null; then
        test -s "docs/reviews/{{ID}}.md" || { echo "Falta docs/reviews/{{ID}}.md"; exit 1; }
    fi
    python3 .agents/skills/kanvas/kanvas.py finish "{{ID}}" -m "{{MSG}}"

note ID MSG:
    python3 .agents/skills/kanvas/kanvas.py note "{{ID}}" "{{MSG}}"

propose GROUP TITLE MSG:
    python3 .agents/skills/kanvas/kanvas.py propose "{{GROUP}}" "{{TITLE}}" "{{MSG}}"

group NAME:
    python3 .agents/skills/kanvas/kanvas.py add-group "{{NAME}}"

# Passthrough para el resto de comandos de Kanvas.
task *ARGS:
    python3 .agents/skills/kanvas/kanvas.py {{ARGS}}

board:
    python3 .agents/skills/kanvas/kanvas.py serve

# Verifica que exista el reporte de review.
review ID:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p docs/reviews
    echo "Ejecuta /review para {{ID}} y guarda el reporte en docs/reviews/{{ID}}.md"
    test -s "docs/reviews/{{ID}}.md"

commit MSG:
    git add -A
    git commit -m "{{MSG}}"

# Instalar los hooks de git: gate pre-commit y bootstrap de worktrees
install-hooks:
    #!/usr/bin/env bash
    set -euo pipefail
    hooks_dir="$(git rev-parse --git-path hooks)"
    mkdir -p "$hooks_dir"
    cp bin/pre-commit "$hooks_dir/pre-commit"
    cp bin/post-checkout "$hooks_dir/post-checkout"
    chmod +x "$hooks_dir/pre-commit" "$hooks_dir/post-checkout"
    echo "✓ Hooks pre-commit y post-checkout instalados en ${hooks_dir}."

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

dev:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "✗ FASE 0: define 'dev' en el Justfile (uvicorn, vite, cargo run...)." >&2
    exit 1
