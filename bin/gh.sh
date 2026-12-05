#!/usr/bin/env bash
# gh.sh — gh con el repositorio fijado desde `origin`.
#
# Uso:
#   bash bin/gh.sh <args de gh>
#
# Reglas (fallan cerrado):
#   - rechaza `--repo`, `--repo=...` y `-R`: el destino se deriva del checkout;
#   - rechaza `gh pr merge`: el merge va por `CONFIRM=merge just merge`;
#   - sin `origin` o con un origin que no es GitHub, no ejecuta nada.
#
# El repo se pasa por `GH_REPO`, que gh respeta sin tocar argv. Un `--repo`
# colado en cualquier posición es el incidente P0.7 que esto cierra.
set -euo pipefail

usage() {
    echo "Uso: bash bin/gh.sh <args de gh>" >&2
}

die() {
    echo "gh.sh: $*" >&2
    exit 2
}

[ "$#" -gt 0 ] || {
    usage
    exit 2
}

for arg in "$@"; do
    case "$arg" in
        --repo | --repo=* | -R)
            die "--repo está prohibido; el repo se fija desde origin"
            ;;
    esac
done

if [ "${1:-}" = "pr" ] && [ "${2:-}" = "merge" ]; then
    die "gh pr merge está prohibido; usa CONFIRM=merge just merge"
fi

origin="$(git remote get-url origin 2> /dev/null)" ||
    die "no encuentro el remoto origin en este checkout"

case "$origin" in
    git@github.com:*)
        slug="${origin#git@github.com:}"
        ;;
    ssh://git@github.com/*)
        slug="${origin#ssh://git@github.com/}"
        ;;
    https://github.com/*)
        slug="${origin#https://github.com/}"
        ;;
    http://github.com/*)
        slug="${origin#http://github.com/}"
        ;;
    *)
        die "origin no es un remoto de GitHub: $origin"
        ;;
esac

slug="${slug%.git}"
case "$slug" in
    */*) ;;
    *)
        die "no pude derivar owner/repo de origin: $origin"
        ;;
esac

GH_REPO="$slug" exec gh "$@"
