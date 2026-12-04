#!/usr/bin/env bash
# red-gate.sh — excepción estrecha para el commit RED de TDD.
#
# Un commit RED solo puede tocar tests (o RED_PATHS), nunca src/, y la suite
# debe fallar. Si la suite pasa, el commit no es RED: es GREEN disfrazado.
# Lo invoca bin/pre-commit cuando RED=1; nunca reemplaza al gate normal.
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

paths_raw="${RED_PATHS:-tests}"
read -r -a paths <<< "$paths_raw"
if [ "${#paths[@]}" -eq 0 ]; then
    echo "✗ [red-gate] RED_PATHS está vacío." >&2
    exit 1
fi

staged="$(git diff --cached --name-only)"
if [ -z "$staged" ]; then
    echo "✗ [red-gate] No hay cambios preparados; usa git add antes del commit." >&2
    exit 1
fi

rc=0
while IFS= read -r file; do
    [ -n "$file" ] || continue
    case "$file" in
        src | src/*)
            echo "✗ [red-gate] RED no permite src/: $file" >&2
            rc=1
            continue
            ;;
    esac

    allowed=0
    for path in "${paths[@]}"; do
        path="${path%/}"
        case "$file" in
            "$path" | "$path"/*)
                allowed=1
                break
                ;;
        esac
    done
    if [ "$allowed" -ne 1 ]; then
        echo "✗ [red-gate] Fuera de RED_PATHS (${paths_raw}): $file" >&2
        rc=1
    fi
done <<< "$staged"

if [ "$rc" -ne 0 ]; then
    echo "  RED solo commitea tests; el código de producción va en el GREEN." >&2
    exit 1
fi

echo "→ [red-gate] Secretos en lo staged..."
if command -v gitleaks > /dev/null 2>&1; then
    if ! gitleaks protect --staged --redact > /dev/null 2>&1; then
        echo "✗ [red-gate] gitleaks detectó un secreto en el commit RED." >&2
        exit 1
    fi
    echo "✓ [red-gate] sin secretos."
else
    echo "! [red-gate] gitleaks no está instalado; no se escanean secretos." >&2
fi

echo "→ [red-gate] Suite de tests (debe fallar)..."
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

set +e
just test > "$log" 2>&1
test_rc=$?
set -e

if [ "$test_rc" -eq 0 ]; then
    echo "✗ [red-gate] La suite pasó; RED exige un test que falle." >&2
    if [ "${GATE_VERBOSE:-0}" = "1" ]; then
        cat "$log" >&2
    else
        tail -n "${GATE_MAX_LINES:-30}" "$log" >&2
    fi
    exit 1
fi

echo "✓ [red-gate] Suite roja como exige RED (exit $test_rc)."
tail -n "${RED_MAX_LINES:-5}" "$log" | sed 's/^/  /' >&2
echo "✓ [red-gate] Commit RED permitido: solo tests y la suite falla."
