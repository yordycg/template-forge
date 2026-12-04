#!/usr/bin/env bash
# review-check.sh — valida el reporte de review de una tarea.
#
# Uso:
#   bash bin/review-check.sh <ID>
#   bash bin/review-check.sh --range origin/main...HEAD
#
# En lanes lite/full el reporte es obligatorio; en tiny no. El rango se usa en
# merge_checks para comprobar los reportes que entran en el PR.
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

usage() {
    echo "Uso: bash bin/review-check.sh <ID>" >&2
    echo "     bash bin/review-check.sh --range <base>...<head>" >&2
}

validate_file() {
    local file="$1"
    local rc=0

    if [ ! -s "$file" ]; then
        echo "✗ [review-check] Falta $file o está vacío." >&2
        return 1
    fi
    grep -Eq '^## Spec[[:space:]]*$' "$file" || {
        echo "✗ [review-check] $file: falta '## Spec'." >&2
        rc=1
    }
    grep -Eq '^## Estándares[[:space:]]*$' "$file" || {
        echo "✗ [review-check] $file: falta '## Estándares'." >&2
        rc=1
    }
    grep -Eq '^[[:space:]]*Reviewed by .+, [0-9]+ rounds?' "$file" || {
        echo "✗ [review-check] $file: falta 'Reviewed by <modelo>, N rounds, <verdict>'." >&2
        rc=1
    }

    if [ "$rc" -eq 0 ]; then
        echo "✓ [review-check] $file"
    fi
    return "$rc"
}

check_id() {
    local id="$1"

    case "$id" in
        '' | *[!A-Za-z0-9._-]*)
            echo "✗ [review-check] ID inválido: '$id'." >&2
            return 1
            ;;
    esac
    validate_file "docs/reviews/$id.md"
}

id=""
range=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --range)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            range="$2"
            shift 2
            ;;
        --range=*)
            range="${1#*=}"
            shift
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        -*)
            echo "✗ [review-check] Opción desconocida: $1" >&2
            usage
            exit 2
            ;;
        *)
            id="$1"
            shift
            ;;
    esac
done

if [ -n "$id" ] && [ -n "$range" ]; then
    echo "✗ [review-check] Usa <ID> o --range, no ambos." >&2
    exit 2
fi
if [ -z "$id" ] && [ -z "$range" ]; then
    usage
    exit 2
fi

lane=""
if [ -f docs/lane.md ]; then
    lane="$(sed -n 's/^lane:[[:space:]]*\([^[:space:]#]*\).*/\1/p' docs/lane.md | head -n 1)"
fi

case "$lane" in
    lite | full) required=1 ;;
    tiny) required=0 ;;
    *)
        echo "✗ [review-check] no se pudo leer 'lane:' de docs/lane.md; el review no se puede validar." >&2
        exit 1
        ;;
esac

if [ "$required" -eq 0 ]; then
    echo "✓ [review-check] lane ${lane:-desconocido}; review no obligatorio."
    exit 0
fi

if [ -n "$id" ]; then
    check_id "$id"
    exit 0
fi

ids=""
add_id() {
    case " $ids " in
        *" $1 "*) ;;
        *) ids="${ids:+$ids }$1" ;;
    esac
}

branch="$(git symbolic-ref --quiet --short HEAD || true)"
case "$branch" in
    task/*) add_id "${branch#task/}" ;;
esac

if ! changed="$(git diff --name-only "$range" -- docs/reviews)"; then
    echo "✗ [review-check] Rango inválido: $range." >&2
    exit 1
fi

while IFS= read -r file; do
    [ -n "$file" ] || continue
    base="${file#docs/reviews/}"
    base="${base%.md}"
    [ "$base" = "README" ] && continue
    add_id "$base"
done <<< "$changed"

if [ -z "$ids" ]; then
    echo "✗ [review-check] No encuentro reporte de review en $range; añade docs/reviews/<ID>.md." >&2
    exit 1
fi

read -r -a id_list <<< "$ids"
rc=0
for id in "${id_list[@]}"; do
    check_id "$id" || rc=1
done
exit "$rc"
