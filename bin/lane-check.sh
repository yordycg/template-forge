#!/usr/bin/env bash
# lane-check.sh — verifica que los docs del lane existen, tienen contenido real
# y que lite/full no usan YOLO.
#
# Uso:
#   bash bin/lane-check.sh [--warn|--strict] [--lane tiny|lite|full] [--range <base>...<head>]
#
# --warn nunca bloquea (se usa en `just gate` durante la Fase 0); --strict es el
# modo por defecto y devuelve 1 ante cualquier hallazgo (`just ship`, `just merge`
# y merge_checks). Tiny no exige docs ni prohíbe YOLO.
#
# --range valida los autores y committers de los commits nuevos. Sin --range se
# usa origin/main (o main/master) contra HEAD; si la rama está en la base, se
# omite. Un email @*.invalid es una identidad de sandbox y nunca debe entrar en
# el historial del proyecto.
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

mode="strict"
lane=""
range=""
range_base=""
range_head=""

usage() {
    echo "Uso: bash bin/lane-check.sh [--warn|--strict] [--lane tiny|lite|full] [--range <base>...<head>]" >&2
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --warn)
            mode="warn"
            shift
            ;;
        --strict)
            mode="strict"
            shift
            ;;
        --lane)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            lane="$2"
            shift 2
            ;;
        --lane=*)
            lane="${1#*=}"
            shift
            ;;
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
        *)
            echo "✗ [lane-check] Opción desconocida: $1" >&2
            usage
            exit 2
            ;;
    esac
done

problems=()

add_problem() {
    problems+=("$1")
}

parse_range() {
    local raw="$1"
    case "$raw" in
        *...*)
            range_base="${raw%%...*}"
            range_head="${raw#*...}"
            ;;
        *..*)
            range_base="${raw%%..*}"
            range_head="${raw#*..}"
            ;;
        *)
            add_problem "Rango inválido: '$raw'; usa <base>...<head>."
            return 1
            ;;
    esac
    if ! git rev-parse --verify --quiet "${range_base}^{commit}" > /dev/null; then
        add_problem "Rango inválido: la base '$range_base' no existe."
        return 1
    fi
    if ! git rev-parse --verify --quiet "${range_head}^{commit}" > /dev/null; then
        add_problem "Rango inválido: el head '$range_head' no existe."
        return 1
    fi
}

default_range() {
    local base
    for base in origin/main origin/master main master; do
        git rev-parse --verify --quiet "$base^{commit}" > /dev/null || continue
        if [ "$(git rev-parse "$base")" != "$(git rev-parse HEAD)" ]; then
            printf '%s...HEAD\n' "$base"
        fi
        return 0
    done
}

check_authors() {
    local sha email kind label
    while IFS=$'\t' read -r sha email kind; do
        [ -n "$sha" ] || continue
        if printf '%s\n' "$email" | grep -Eiq '@[^@[:space:]]+\.invalid$'; then
            case "$kind" in
                committer) label="committer" ;;
                *) label="autor" ;;
            esac
            add_problem "commit ${sha:0:12} ($label) usa $email: $label @*.invalid de sandbox; reescribe el commit con una identidad real."
        fi
    done < <(git log --format='%H%x09%ae%x09author%n%H%x09%ce%x09committer' "$range_base..$range_head")
}

check_doc() {
    local file="$1" marker line

    if [ ! -f "$file" ]; then
        add_problem "Falta $file; créalo con 'just lane $lane' o desde docs/_templates/."
        return
    fi
    if ! grep -q '[^[:space:]]' "$file"; then
        add_problem "$file está vacío; escribe el contenido real de tu lane."
        return
    fi
    for marker in \
        '<Término>' \
        '[Título corto' \
        '<nombre de la feature>' \
        'tests/<archivo>' \
        'ADR-XXX' \
        '[Alternativa' \
        '| pending |'; do
        if line="$(grep -nF -m1 -- "$marker" "$file" | cut -d: -f1)"; then
            add_problem "$file: placeholder '$marker' en la línea $line; sustitúyelo por contenido real."
        fi
    done
    # Un comentario HTML normal no es placeholder; los de las plantillas sí
    # llevan una pregunta, puntos suspensivos, un ejemplo o un TODO.
    if line="$(grep -nE '<!--.*(¿|\.\.\.|<|ej\.|TODO)' "$file" | cut -d: -f1 | head -n 1)" && [ -n "$line" ]; then
        add_problem "$file: comentario de plantilla en la línea $line; sustitúyelo por contenido real."
    fi
}

if [ -z "$lane" ] && [ -f docs/lane.md ]; then
    lane="$(sed -n 's/^lane:[[:space:]]*\([^[:space:]#]*\).*/\1/p' docs/lane.md | head -n 1)"
fi

case "$lane" in
    tiny | lite | full) ;;
    '')
        add_problem "No pude leer 'lane:' de docs/lane.md ni recibí --lane; define el lane antes de cerrar el diseño."
        ;;
    *)
        add_problem "Lane inválida: '$lane' (usa tiny, lite o full)."
        ;;
esac

if [ -z "$range" ]; then
    range="$(default_range)"
fi
if [ -n "$range" ] && parse_range "$range"; then
    check_authors
fi

if [ "$lane" = "tiny" ] && [ ! -f .template ]; then
    for file in docs/specs.md docs/non-negotiables.md README.md; do
        check_doc "$file"
    done
fi

if [ "$lane" = "lite" ] || [ "$lane" = "full" ]; then
    for file in docs/specs.md docs/non-negotiables.md docs/layout.md docs/glossary.md docs/05-decisions.md; do
        check_doc "$file"
    done
fi

if [ "$lane" = "full" ]; then
    for file in \
        docs/01-discovery.md \
        docs/02-requirements.md \
        docs/03-architecture.md \
        docs/04-pseudocode.md \
        docs/06-testing.md \
        docs/meta/00-proposal-scope.md \
        docs/meta/07-delivery-handover.md; do
        check_doc "$file"
    done
fi

if [ "$lane" = "lite" ] || [ "$lane" = "full" ]; then
    if [ -f kanvas.json ] && grep -Eq '"yolo"[[:space:]]*:[[:space:]]*true' kanvas.json; then
        add_problem "kanvas.json: \"yolo\": true no está permitido en lane $lane; usa tiny o elimina el flag."
    fi
fi

if [ "${#problems[@]}" -eq 0 ]; then
    echo "✓ [lane-check] lane $lane: docs y kanvas OK."
    exit 0
fi

if [ "$mode" = "warn" ]; then
    for problem in "${problems[@]}"; do
        echo "⚠ [lane-check] $problem" >&2
    done
    echo "⚠ [lane-check] ${#problems[@]} aviso(s); --warn no bloquea." >&2
    exit 0
fi

for problem in "${problems[@]}"; do
    echo "✗ [lane-check] $problem" >&2
done
echo "✗ [lane-check] lane ${lane:-desconocido} incompleto; corrige los avisos o promociona con 'just lane <lane>'." >&2
exit 1
