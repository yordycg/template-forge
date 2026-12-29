#!/usr/bin/env bash
# gate.sh — Gate pre-commit del flujo forge.
# Verifica: stack definido + secretos + skills + lint + tests + planning/v1.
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

phase0_only=0
echo "→ [gate] Stack definido (sin stubs de Fase 0)..."
set +e
bash bin/check-stubs.sh --allow-phase0
stubs_rc=$?
set -e
if [ "$stubs_rc" -eq 2 ]; then
    phase0_only=1
elif [ "$stubs_rc" -ne 0 ]; then
    exit "$stubs_rc"
fi

echo "→ [gate] Secretos..."
if command -v gitleaks >/dev/null 2>&1; then
    run_step "gitleaks" bash bin/secret-scan.sh
else
    echo "✗ [gate] gitleaks no está instalado (mise install gitleaks)" >&2
    exit 1
fi

echo "→ [gate] Skills..."
run_step "skills" bash bin/skills-lint

echo "→ [gate] Marcadores pendientes..."
run_step "todos" bash bin/check-todos.sh

if [ "$phase0_only" -eq 0 ]; then
    echo "→ [gate] Lint..."
    run_step "lint" just lint

    echo "→ [gate] Tests..."
    run_step "test" just test
else
    echo "· [gate] Fase 0: omitiendo lint/test hasta definir el stack."
fi

echo "→ [gate] Tareas (planning/v1)..."
if [ "${GATE_SKIP_GOV:-0}" = "1" ]; then
    echo "· [gate] gov omitido (gate-box offline)"
elif command -v gov >/dev/null 2>&1; then
    run_step "gov" gov check
elif [ -f docs/tasks.md ]; then
    run_step "tasks-md" bash -c '! grep -Eq "^[[:space:]]*[-*][[:space:]]+\[[xX]\]" docs/tasks.md'
fi

echo "✓ [gate] OK: listo para commit."
