#!/usr/bin/env bash
# gate.sh — Gate pre-commit del flujo forge.
# Verifica: stack definido + secretos + lint + tests + integridad de Kanvas.
#
# Salida acotada a propósito: un agente que lee 3.000 líneas de log quema
# contexto y pierde la línea del error. Se imprime 1 línea por paso en verde y
# las últimas MAX_LINES del log cuando algo falla. GATE_VERBOSE=1 muestra todo.
set -euo pipefail

# El repo plantilla no puede usar el gate de proyecto: sus `lint`/`test` son
# stubs de Fase 0 a propósito. Se detecta por el remoto; un proyecto creado
# desde el template tiene otro `origin` y ejecuta el gate real.
if [ -f .template ]; then
    exec bash bin/self-gate.sh
fi

MAX_LINES="${GATE_MAX_LINES:-30}"

run_step() {
    local name="$1"
    shift
    local log rc=0
    log="$(mktemp)"

    if "$@" > "$log" 2>&1; then
        echo "✓ [gate] $name"
    else
        rc=1
        echo "✗ [gate] $name — últimas ${MAX_LINES} líneas:" >&2
        if [ "${GATE_VERBOSE:-0}" = "1" ]; then
            cat "$log" >&2
        else
            tail -n "$MAX_LINES" "$log" >&2
        fi
        echo "  (log completo: GATE_VERBOSE=1 just gate)" >&2
    fi

    rm -f "$log"
    return "$rc"
}

echo "→ [gate] Stack definido (sin stubs de Fase 0)..."
bash bin/check-stubs.sh

echo "→ [gate] Secretos..."
if command -v gitleaks >/dev/null 2>&1; then
    run_step "gitleaks" bash bin/secret-scan.sh
else
    echo "✗ [gate] gitleaks no está instalado (mise install gitleaks)" >&2
    exit 1
fi

echo "→ [gate] Skills..."
run_step "skills" bash bin/skills-lint

echo "→ [gate] Lint..."
run_step "lint" just lint

echo "→ [gate] Tests..."
run_step "test" just test

echo "→ [gate] Kanvas (estado y dependencias)..."
if [ "${GATE_SKIP_KANVAS:-0}" = "1" ]; then
    echo "· [gate] Kanvas omitido (gate-box offline)"
else
    run_step "kanvas" bin/kanvas check
fi

echo "✓ [gate] OK: listo para commit."
