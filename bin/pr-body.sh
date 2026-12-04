#!/usr/bin/env bash
# pr-body.sh — compone el body del PR con Task, Lane y Class derivados.
#
# Uso:
#   bash bin/pr-body.sh --task T1 --lane lite [--class T2] [--body FILE]
#
# Si --body falta o está vacío, usa .github/pull_request_template.md. Elimina
# las líneas Task:/Lane:/Class: previas y las reescribe una sola vez, sin tocar
# el resto del body manual.
set -euo pipefail

usage() {
    echo "Uso: bash bin/pr-body.sh --task <ID> --lane <tiny|lite|full> [--class T1|T2] [--body FILE] [--template FILE]" >&2
}

task=""
lane=""
class="T2"
body_file=""
template=".github/pull_request_template.md"

while [ "$#" -gt 0 ]; do
    case "$1" in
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
        --body)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            body_file="$2"
            shift 2
            ;;
        --template)
            [ "$#" -ge 2 ] || {
                usage
                exit 2
            }
            template="$2"
            shift 2
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            echo "✗ [pr-body] Opción desconocida: $1" >&2
            usage
            exit 2
            ;;
    esac
done

case "$task" in
    '' | *[!A-Za-z0-9._-]*)
        echo "✗ [pr-body] Task inválida: '$task'." >&2
        exit 1
        ;;
esac
case "$lane" in
    tiny | lite | full) ;;
    *)
        echo "✗ [pr-body] Lane inválida: '$lane' (usa tiny, lite o full)." >&2
        exit 1
        ;;
esac
case "$class" in
    T1 | T2) ;;
    *)
        echo "✗ [pr-body] Clase inválida: '$class' (usa T1 o T2)." >&2
        exit 1
        ;;
esac

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

if [ -n "$body_file" ] && [ -s "$body_file" ] && grep -q '[^[:space:]]' "$body_file"; then
    cp "$body_file" "$tmp/body"
elif [ -f "$template" ]; then
    cp "$template" "$tmp/body"
else
    : > "$tmp/body"
fi

# Quita Task:/Lane:/Class: y recorta líneas en blanco al inicio y al final.
awk '
    /^(Task|Lane|Class):[[:space:]]*/ { next }
    { buf[++n] = $0 }
    END {
        first = 1
        while (first <= n && buf[first] ~ /^[[:space:]]*$/) first++
        last = n
        while (last >= first && buf[last] ~ /^[[:space:]]*$/) last--
        for (i = first; i <= last; i++) print buf[i]
    }
' "$tmp/body" > "$tmp/clean"

printf 'Task: %s\nLane: %s\n\n' "$task" "$lane"
cat "$tmp/clean"
if [ -s "$tmp/clean" ]; then
    printf '\n'
fi
printf 'Class: %s\n' "$class"
