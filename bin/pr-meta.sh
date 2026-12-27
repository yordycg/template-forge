#!/usr/bin/env bash
# pr-meta.sh — deriva Task, Lane y Class para `just ship` y limpia el body.
#
# Uso:
#   bash bin/pr-meta.sh [--branch RAMA] [--task ID] [--lane base|lite|full]
#                       [--class T1|T2] [--body-file ARCHIVO] [--body-out ARCHIVO]
#
# Precedencia:
#   Task: --task/TASK, `--task` en el body, rama feat/<id-lower>-<slug> o fix/<id-lower>-<slug>, línea Task: del body.
#   Lane: --lane/LANE, docs/lane.md, línea Lane: del body.
#   Class: --class/CLASS, salida de change-class; por defecto T2.
# Escribe en --body-out el body sin Task:/Lane:/Class: ni el flag --task.
set -euo pipefail

usage() {
    echo "Uso: bash bin/pr-meta.sh [--branch RAMA] [--task ID] [--lane base|lite|full]" >&2
    echo "                            [--class T1|T2] [--body-file ARCHIVO] [--body-out ARCHIVO]" >&2
}

branch="${BRANCH:-$(git symbolic-ref --quiet --short HEAD 2>/dev/null || true)}"
task="${TASK:-}"
lane="${LANE:-}"
class="${CLASS:-}"
body_file=""
body_out=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --branch)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            branch="$2"
            shift 2
            ;;
        --task)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            task="$2"
            shift 2
            ;;
        --lane)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            lane="$2"
            shift 2
            ;;
        --class)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            class="$2"
            shift 2
            ;;
        --body-file)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            body_file="$2"
            shift 2
            ;;
        --body-out)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            body_out="$2"
            shift 2
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            echo "✗ [pr-meta] Opción desconocida: $1" >&2
            usage
            exit 2
            ;;
    esac
done

raw_body=""
if [ -n "$body_file" ]; then
    if [ ! -f "$body_file" ]; then
        echo "✗ [pr-meta] No existe el body: $body_file" >&2
        exit 1
    fi
    raw_body="$(cat "$body_file")"
fi

# El flag --task puede venir en el body; se usa solo si no hay Task explícita.
if [ -z "$task" ] && [[ "$raw_body" =~ (^|[[:space:]])--task(=|[[:space:]]+)([A-Za-z0-9._-]+) ]]; then
    task="${BASH_REMATCH[3]}"
fi

# Quita --task siempre para que no llegue al PR.
clean_body="$(printf '%s\n' "$raw_body" | sed -E 's/(^|[[:space:]])--task(=|[[:space:]]+)[A-Za-z0-9._-]+/\1/g' | sed -E '1s/^[[:space:]]+//')"

if [ -z "$task" ]; then
    rest=""
    case "$branch" in
        feat/*) rest="${branch#feat/}" ;;
        fix/*) rest="${branch#fix/}" ;;
    esac
    if [[ "$rest" =~ ^([a-z0-9]+)-([a-z0-9]{4})(-|$) ]]; then
        prefix="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:lower:]' '[:upper:]')"
        task="${prefix}-${BASH_REMATCH[2]}"
    fi
fi
if [ -z "$task" ]; then
    task="$(printf '%s\n' "$clean_body" | sed -n 's/^Task:[[:space:]]*//p' | head -n 1)"
fi

if [ -z "$lane" ] && [ -f docs/lane.md ]; then
    lane="$(sed -n 's/^lane:[[:space:]]*\([^[:space:]#]*\).*/\1/p' docs/lane.md | head -n 1)"
fi
if [ -z "$lane" ]; then
    lane="$(printf '%s\n' "$clean_body" | sed -n 's/^Lane:[[:space:]]*//p' | head -n 1)"
fi

if [ -z "$class" ]; then
    class="T2"
    if command -v change-class >/dev/null 2>&1; then
        derived="$(change-class --json 2>/dev/null | sed -n 's/.*"class":[[:space:]]*"\(T[12]\)".*/\1/p' | head -n 1 || true)"
        [ -n "$derived" ] && class="$derived"
    fi
fi

case "$task" in
    '')
        echo "✗ [pr-meta] No pude derivar Task: usa la rama feat/<id-lower>-<slug>, fix/<id-lower>-<slug>, --task <ID> o Task: en el body." >&2
        exit 1
        ;;
    *[!A-Za-z0-9._-]*)
        echo "✗ [pr-meta] Task inválida: '$task'." >&2
        exit 1
        ;;
esac
case "$lane" in
    base | lite | full) ;;
    *)
        echo "✗ [pr-meta] Lane inválida: '$lane' (usa base, lite o full)." >&2
        exit 1
        ;;
esac
case "$class" in
    T1 | T2) ;;
    *)
        echo "✗ [pr-meta] Clase inválida: '$class' (usa T1 o T2)." >&2
        exit 1
        ;;
esac

if [ -n "$body_out" ]; then
    mkdir -p "$(dirname "$body_out")"
    printf '%s\n' "$clean_body" | awk '
        /^(Task|Lane|Class):[[:space:]]*/ { next }
        { buf[++n] = $0 }
        END {
            first = 1
            while (first <= n && buf[first] ~ /^[[:space:]]*$/) first++
            last = n
            while (last >= first && buf[last] ~ /^[[:space:]]*$/) last--
            for (i = first; i <= last; i++) print buf[i]
        }
    ' > "$body_out"
fi

printf 'Task: %s\nLane: %s\nClass: %s\n' "$task" "$lane" "$class"
