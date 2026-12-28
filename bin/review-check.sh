#!/usr/bin/env bash
# review-check.sh — valida el reporte de review de una tarea.
#
# Uso:
#   bash bin/review-check.sh <ID>
#   bash bin/review-check.sh --range origin/main...HEAD
#
# En lanes lite/full el reporte es obligatorio; en base no. El rango se usa en
# merge_checks para comprobar los reportes que entran en el PR.
#
# No basta con que el archivo exista: el frontmatter debe probar la procedencia
# (reviewed_sha == head revisable, reviewer_model != writer_model y
# reviewer_task ausente de los trailers Agent-Task). Un fix de código posterior
# al review mueve el head y exige re-review.
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

usage() {
    echo "Uso: bash bin/review-check.sh <ID>" >&2
    echo "     bash bin/review-check.sh --range <base>...<head>" >&2
}

# Lee una clave del frontmatter YAML (--- ... ---). Sin parser externo: el
# contrato es una clave por línea y el valor hasta el final de la línea.
frontmatter() {
    local key="$1" file="$2"
    awk -v key="$key" '
        NR == 1 && $0 == "---" { in_fm = 1; next }
        in_fm && $0 == "---" { exit }
        in_fm && index($0, key ":") == 1 {
            value = substr($0, length(key) + 2)
            sub(/^[ \t]+/, "", value)
            sub(/[ \t]+$/, "", value)
            print value
            exit
        }
    ' "$file"
}

# Enrutado por clase (P1.0): docs/estado no paga LLM. La fuente es
# `change-class --json`, que deriva la ruta de review desde el diff y `.agents/policy.yml`. Sin
# `change-class` se falla cerrado: el review sigue siendo obligatorio.
review_optional() {
    local tool="${CHANGE_CLASS:-change-class}"
    command -v "$tool" > /dev/null 2>&1 || return 1
    local -a args=(--repo "$ROOT" --json)
    if [ -n "${range:-}" ]; then
        args+=(--range "$range")
    fi
    local json
    json="$("$tool" "${args[@]}" 2> /dev/null)" || return 1
    printf '%s' "$json" | grep -Eq '"requires_llm":[[:space:]]*false'
}

# Base para buscar trailers: el rango explícito o la rama principal local.
review_base() {
    local base
    if [ -n "${range:-}" ]; then
        base="${range%%...*}"
        [ "$base" = "$range" ] && base="${range%%..*}"
        printf '%s\n' "$base"
        return 0
    fi
    for base in origin/main main master; do
        if git rev-parse --verify --quiet "$base^{commit}" > /dev/null; then
            printf '%s\n' "$base"
            return 0
        fi
    done
    git rev-list --max-parents=0 HEAD | tail -n 1
}

# Head revisable: el estado de código de HEAD. Un review sigue vigente si desde
# `reviewed_sha` solo cambiaron reportes de review; un fix de código cambia ese
# diff y exige re-review.
validate_provenance() {
    local file="$1"
    local sha reviewer writer task verdict blocking head changed base trailers

    sha="$(frontmatter reviewed_sha "$file")"
    reviewer="$(frontmatter reviewer_model "$file")"
    writer="$(frontmatter writer_model "$file")"
    task="$(frontmatter reviewer_task "$file")"
    verdict="$(frontmatter verdict "$file")"
    blocking="$(frontmatter blocking "$file")"

    if [ -z "$sha" ]; then
        echo "✗ [review-check] $file: falta 'reviewed_sha' en el frontmatter." >&2
        return 1
    fi
    if ! printf '%s\n' "$sha" | grep -Eq '^[0-9a-f]{40}$'; then
        echo "✗ [review-check] $file: 'reviewed_sha' inválido: '$sha' (SHA completo de 40 hex)." >&2
        return 1
    fi
    if ! git cat-file -e "${sha}^{commit}" 2> /dev/null; then
        echo "✗ [review-check] $file: 'reviewed_sha' no existe en el repo: $sha." >&2
        return 1
    fi
    if ! git merge-base --is-ancestor "$sha" HEAD 2> /dev/null; then
        echo "✗ [review-check] $file: 'reviewed_sha' no es ancestro de HEAD: $sha." >&2
        return 1
    fi
    head="$(git rev-parse HEAD)"
    changed="$(git diff --name-only "$sha" "$head")" || {
        echo "✗ [review-check] $file: no pude comparar reviewed_sha $sha con HEAD." >&2
        return 1
    }
    if [ -n "$changed" ] && printf '%s\n' "$changed" | grep -qvE '^docs/reviews/'; then
        echo "✗ [review-check] $file: reviewed_sha $sha no cubre el head $head; hay cambios de código sin re-review." >&2
        return 1
    fi

    if [ -z "$reviewer" ] || [ -z "$writer" ]; then
        echo "✗ [review-check] $file: faltan 'reviewer_model' o 'writer_model'." >&2
        return 1
    fi
    if [ "$reviewer" = "$writer" ]; then
        echo "✗ [review-check] $file: reviewer_model == writer_model ($reviewer): mismo modelo; builder ≠ reviewer." >&2
        return 1
    fi

    if [ -z "$task" ]; then
        echo "✗ [review-check] $file: falta 'reviewer_task'." >&2
        return 1
    fi
    base="$(review_base)"
    trailers="$(git log --format='%(trailers:key=Agent-Task,valueonly)' "$base..HEAD" 2> /dev/null || true)"
    if printf '%s\n' "$trailers" | grep -Fxq -- "$task"; then
        echo "✗ [review-check] $file: reviewer_task '$task' aparece en un trailer Agent-Task de $base..HEAD; el reviewer no puede ser autor de commits." >&2
        return 1
    fi

    case "$verdict" in
        "approve" | "approve with nits" | "request changes") ;;
        *)
            echo "✗ [review-check] $file: 'verdict' inválido: '${verdict:-<vacío>}'." >&2
            return 1
            ;;
    esac
    if [ -z "$blocking" ]; then
        echo "✗ [review-check] $file: falta 'blocking'." >&2
        return 1
    fi
    case "$verdict" in
        "approve" | "approve with nits")
            case "$blocking" in
                none | "[]" | 0) ;;
                *)
                    echo "✗ [review-check] $file: 'blocking' debe ser 'none' con verdict '$verdict'." >&2
                    return 1
                    ;;
            esac
            ;;
        "request changes")
            case "$blocking" in
                "" | none | "[]" | 0)
                    echo "✗ [review-check] $file: 'request changes' exige 'blocking' no vacío." >&2
                    return 1
                    ;;
            esac
            ;;
    esac

    return 0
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
    validate_provenance "$file" || rc=1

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
    base) required=0 ;;
    *)
        echo "✗ [review-check] no se pudo leer 'lane:' de docs/lane.md; el review no se puede validar." >&2
        exit 1
        ;;
esac

if [ "$required" -eq 0 ]; then
    echo "✓ [review-check] lane ${lane:-desconocido}; review no obligatorio."
    exit 0
fi

# Docs/estado: gate determinista, sin reviewer LLM. El código y las protegidas
# siguen el camino normal.
if review_optional; then
    echo "✓ [review-check] clase docs/estado; sin review LLM."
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
rest=""
case "$branch" in
    feat/*) rest="${branch#feat/}" ;;
    fix/*) rest="${branch#fix/}" ;;
esac
if [[ "$rest" =~ ^([a-z0-9]+)-([a-z0-9]{4})(-|$) ]]; then
    prefix="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:lower:]' '[:upper:]')"
    add_id "${prefix}-${BASH_REMATCH[2]}"
fi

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
