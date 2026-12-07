#!/usr/bin/env bash
# repo-guard.sh — mide y verifica la identidad y el estado de un repo real.
#
# Uso:
#   bash bin/repo-guard.sh snapshot <repo>
#   bash bin/repo-guard.sh verify <repo> <snapshot-file>
#
# El selftest crea repos temporales. Si un GIT_DIR/GIT_INDEX_FILE heredado o
# una configuración global los desvía, el checkout real puede recibir commits,
# `core.bare=true` o un `user.email` de sandbox. La guarda toma un snapshot
# antes y lo compara después; cualquier cambio falla cerrado.
set -euo pipefail

usage() {
    echo "Uso: bash bin/repo-guard.sh snapshot <repo>" >&2
    echo "     bash bin/repo-guard.sh verify <repo> <snapshot-file>" >&2
}

value_of() {
    local repo="$1" key="$2"
    case "$key" in
        core.bare)
            git -C "$repo" config --get core.bare 2> /dev/null || printf 'unset\n'
            ;;
        user.email)
            # Solo config local: la global (paude la fija en la caja) no es
            # estado del repo y el selftest la neutraliza con GIT_CONFIG_GLOBAL.
            git -C "$repo" config --local --get user.email 2> /dev/null || printf 'unset\n'
            ;;
        user.email.local)
            git -C "$repo" config --local --get user.email 2> /dev/null || printf 'unset\n'
            ;;
        user.name.local)
            git -C "$repo" config --local --get user.name 2> /dev/null || printf 'unset\n'
            ;;
        head)
            git -C "$repo" rev-parse HEAD 2> /dev/null || printf 'unborn\n'
            ;;
        *)
            printf 'unknown\n'
            ;;
    esac
}

command="${1:-}"
[ "$#" -ge 2 ] || {
    usage
    exit 2
}
repo="$2"

if ! git -C "$repo" rev-parse --git-dir > /dev/null 2>&1; then
    echo "✗ [repo-guard] No es un repositorio git: $repo" >&2
    exit 2
fi

case "$command" in
    snapshot)
        printf 'core.bare\t%s\n' "$(value_of "$repo" core.bare)"
        printf 'user.email\t%s\n' "$(value_of "$repo" user.email)"
        printf 'user.email.local\t%s\n' "$(value_of "$repo" user.email.local)"
        printf 'user.name.local\t%s\n' "$(value_of "$repo" user.name.local)"
        printf 'head\t%s\n' "$(value_of "$repo" head)"
        ;;
    verify)
        [ "$#" -eq 3 ] || {
            usage
            exit 2
        }
        snapshot="$3"
        [ -f "$snapshot" ] || {
            echo "✗ [repo-guard] Falta el snapshot: $snapshot" >&2
            exit 2
        }
        failures=0
        while IFS=$'\t' read -r key expected; do
            [ -n "$key" ] || continue
            actual="$(value_of "$repo" "$key")"
            if [ "$actual" != "$expected" ]; then
                echo "✗ [repo-guard] $key cambió: '$expected' → '$actual'" >&2
                failures=$((failures + 1))
            fi
        done < "$snapshot"
        if [ "$failures" -ne 0 ]; then
            echo "✗ [repo-guard] $repo cambió durante el proceso; el sandbox no aisló el checkout real." >&2
            exit 1
        fi
        echo "✓ [repo-guard] $repo intacto: core.bare, user.email y HEAD sin cambios."
        ;;
    *)
        usage
        exit 2
        ;;
esac
