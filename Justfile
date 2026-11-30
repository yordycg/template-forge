# Videcoding project — task runner
# Los workers corren `just lint` y `just test` ANTES de cada commit (gate).
# El repo plantilla usa `just self-gate`; los proyectos usan `just gate`.

default:
    @just --list

# --- Tracking (SSOT tasks.yaml) ---

# Comprueba que el tablero está listo y muestra el estado
setup:
    #!/usr/bin/env bash
    set -euo pipefail
    test -f bin/task.py || { echo "Falta bin/task.py"; exit 1; }
    test -f tasks.yaml || { echo "Falta tasks.yaml"; exit 1; }
    if command -v opencode &>/dev/null; then
        mkdir -p .opencode
        ln -sfn ../.agents/agents .opencode/agent
    fi
    test -f .pi/settings.json || echo "⚠ Falta .pi/settings.json para aislamiento de skills."
    python3 bin/task.py status
    echo "✓ Tablero y entorno de agentes OK (OpenCode + Pi + Antigravity)."

status:
    python3 bin/task.py status

# Falla si el proyecto sigue sin stack: evita un gate "verde" con lint/test stub.
ready:
    #!/usr/bin/env bash
    set -euo pipefail
    bash bin/check-stubs.sh
    python3 bin/task.py ready

# Wrapper directo para comandos de bin/task.py
task *ARGS:
    python3 bin/task.py {{ARGS}}

# Atajos para el ciclo de vida
start ID:
    python3 bin/task.py start {{ID}}

finish ID:
    python3 bin/task.py finish {{ID}}

approve +IDS:
    python3 bin/task.py approve {{IDS}}

verify ID:
    python3 bin/task.py verify {{ID}}

render:
    python3 bin/task.py render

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

# Gate completo pre-commit: lint + test + integridad del grafo
# En el repo plantilla, bin/gate.sh detecta el remoto y usa bin/self-gate.sh.
gate:
    #!/usr/bin/env bash
    set -euo pipefail
    bash bin/gate.sh

# Gate del repo plantilla: bash + Python + integridad de tasks.yaml.
# Los proyectos no lo usan; su gate es `gate`.
self-gate:
    bash bin/self-gate.sh

dev:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "✗ FASE 0: define 'dev' en el Justfile (uvicorn, vite, cargo run...)." >&2
    exit 1
