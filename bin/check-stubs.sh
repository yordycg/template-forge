#!/usr/bin/env bash
# check-stubs.sh — Bloquea el flujo si lint/test siguen siendo los stubs de la Fase 0.
#
# El template nace con `lint`, `test` y `dev` como placeholders que imprimen un
# aviso y salen con 0. Eso produce un gate "verde" sin haber ejecutado nada.
# Este chequeo detecta el marcador de la Fase 0 en el Justfile y sale con 1.
#
# Uso: bash bin/check-stubs.sh [--allow-phase0] [ruta-al-Justfile]
#   --allow-phase0: si lint/test siguen siendo stubs y no hay código fuente
#                   todavía, sale con código 2 para permitir el gate mínimo de
#                   Fase 0 (gitleaks + skills + check-tasks).
set -euo pipefail

allow_phase0=0
if [ "${1:-}" = "--allow-phase0" ]; then
    allow_phase0=1
    shift
fi

JUSTFILE="${1:-Justfile}"

if [ ! -f "$JUSTFILE" ]; then
    echo "✗ No se encontró $JUSTFILE (ejecuta desde la raíz del proyecto)." >&2
    exit 1
fi

# Imprime el cuerpo (líneas indentadas) de una receta del Justfile.
recipe_body() {
    awk -v target="$1" '
        $0 ~ "^" target ":[[:space:]]*$" { inside = 1; next }
        inside && /^[A-Za-z0-9_.-]+:/ { exit }
        inside { print }
    ' "$JUSTFILE"
}

missing=()
for target in lint test; do
    if ! grep -qE "^${target}:" "$JUSTFILE"; then
        missing+=("${target}: no existe en el Justfile")
        continue
    fi
    if recipe_body "$target" | grep -q "FASE 0: define"; then
        missing+=("${target}: sigue siendo el stub de la Fase 0")
    fi
done

has_source_code() {
    local dir
    for dir in src app lib pkg cmd internal; do
        if [ -d "$dir" ] && find "$dir" -type f -not -name '.gitkeep' | grep -q .; then
            return 0
        fi
    done
    find . -maxdepth 4 \
        -not -path './.git/*' \
        -not -path './.agents/*' \
        -not -path './.github/*' \
        -not -path './bin/*' \
        -not -path './docs/*' \
        -type f \( \
            -name '*.py' -o -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' \
            -o -name '*.go' -o -name '*.rs' -o -name '*.java' -o -name '*.kt' \
            -o -name '*.rb' -o -name '*.c' -o -name '*.cpp' -o -name '*.cs' \
            -o -name '*.svelte' -o -name '*.vue' \
        \) | grep -q .
}

if [ ${#missing[@]} -gt 0 ]; then
    if [ "$allow_phase0" -eq 1 ] && ! has_source_code; then
        echo "· [check-stubs] Fase 0 sin código fuente: se permite gate mínimo (gitleaks + skills + tasks)." >&2
        exit 2
    fi
    echo "✗ Gate bloqueado: el stack no está definido todavía." >&2
    printf '  - %s\n' "${missing[@]}" >&2
    echo "  Define las recetas reales (ruff/eslint/pytest/vitest/…) y borra el aviso de Fase 0." >&2
    echo "  Ver AGENTS.md §4 (Gates) y §8 (sesión)." >&2
    echo "  Si estás en el repo plantilla, corre 'just self-gate'." >&2
    exit 1
fi

echo "✓ lint/test tienen implementación real."
