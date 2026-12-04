#!/usr/bin/env bash
# lane.sh — copia los docs que falten para un lane y, al promover, imprime el
# checklist. Nunca borra documentos ni baja de lane sin --force humano.
#
# Uso:
#   bash bin/lane.sh lane <tiny|lite|full> [--force]
#   bash bin/lane.sh promote <tiny|lite|full> [--force]
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

usage() {
    echo "Uso: bash bin/lane.sh lane <tiny|lite|full> [--force]" >&2
    echo "     bash bin/lane.sh promote <tiny|lite|full> [--force]" >&2
}

cmd="${1:-}"
shift || true
case "$cmd" in
    lane | promote) ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        echo "✗ [lane] Comando inválido: '${cmd:-}' (usa lane o promote)." >&2
        usage
        exit 2
        ;;
esac

target="${1:-}"
shift || true
case "$target" in
    tiny | lite | full) ;;
    *)
        echo "✗ [lane] Lane inválido: '${target:-}' (usa tiny, lite o full)." >&2
        usage
        exit 2
        ;;
esac

force="${FORCE:-0}"
for arg in "$@"; do
    case "$arg" in
        --force) force=1 ;;
        *)
            echo "✗ [lane] Opción desconocida: $arg" >&2
            usage
            exit 2
            ;;
    esac
done

current="tiny"
if [ -f docs/lane.md ]; then
    current="$(sed -n 's/^lane:[[:space:]]*\([^[:space:]#]*\).*/\1/p' docs/lane.md | head -n 1)"
    [ -n "$current" ] || current="tiny"
fi
case "$current" in
    tiny | lite | full) ;;
    *)
        echo "✗ [lane] docs/lane.md declara un lane inválido: '$current'." >&2
        exit 1
        ;;
esac

rank() {
    case "$1" in
        tiny) echo 0 ;;
        lite) echo 1 ;;
        full) echo 2 ;;
    esac
}

if [ "$(rank "$target")" -lt "$(rank "$current")" ] && [ "$force" != "1" ]; then
    echo "✗ [lane] No bajo de $current a $target sin autorización humana." >&2
    echo "  Usa --force (o FORCE=1) solo si el humano lo aprueba; no se borra ningún doc." >&2
    exit 1
fi

copy_missing() {
    local src="$1" dest="$2"

    if [ -e "$dest" ]; then
        echo "= $dest (ya existe)"
        return 0
    fi
    if [ ! -f "$src" ]; then
        echo "✗ [lane] Falta la plantilla $src; no puedo crear $dest." >&2
        return 1
    fi
    mkdir -p "$(dirname "$dest")"
    cp "$src" "$dest"
    echo "+ $dest"
}

copy_lite() {
    copy_missing docs/_templates/05-decisions.md docs/05-decisions.md
}

copy_full() {
    copy_lite
    for file in \
        01-discovery.md \
        02-requirements.md \
        03-architecture.md \
        04-pseudocode.md \
        06-testing.md \
        meta/00-proposal-scope.md \
        meta/07-delivery-handover.md; do
        copy_missing "docs/_templates/$file" "docs/$file"
    done
}

rc=0
case "$target" in
    tiny) ;;
    lite) copy_lite || rc=1 ;;
    full) copy_full || rc=1 ;;
esac

update_lane() {
    local tmp

    if [ ! -f docs/lane.md ]; then
        cat > docs/lane.md <<EOF
# Lane

lane: $target

> Docs, promoción y reglas de YOLO en docs/lane.md del template.
EOF
        echo "+ docs/lane.md (creado con lane: $target)"
        return
    fi

    tmp="$(mktemp)"
    awk -v lane="$target" '
        BEGIN { done = 0 }
        /^lane:[[:space:]]*/ && !done {
            print "lane: " lane
            done = 1
            next
        }
        { print }
        END { if (!done) print "lane: " lane }
    ' docs/lane.md > "$tmp"

    if cmp -s "$tmp" docs/lane.md; then
        rm -f "$tmp"
        echo "= docs/lane.md (lane: $target)"
    else
        mv "$tmp" docs/lane.md
        echo "~ docs/lane.md (lane: $target)"
    fi
}

update_lane

case "$target" in
    lite) required="docs/specs.md docs/non-negotiables.md docs/layout.md docs/glossary.md docs/05-decisions.md" ;;
    full) required="docs/specs.md docs/non-negotiables.md docs/layout.md docs/glossary.md docs/05-decisions.md docs/01-discovery.md docs/02-requirements.md docs/03-architecture.md docs/04-pseudocode.md docs/06-testing.md docs/meta/00-proposal-scope.md docs/meta/07-delivery-handover.md" ;;
    tiny) required="" ;;
esac
for file in $required; do
    if [ ! -s "$file" ]; then
        echo "⚠ [lane] Falta $file; créalo antes de 'bash bin/lane-check.sh --lane $target'." >&2
    fi
done

print_checklist() {
    echo
    echo "Checklist de promoción a $target:"
    case "$target" in
        lite)
            cat <<'EOF'
- [ ] specs, non-negotiables, layout, glossary y 05-decisions tienen contenido real (sin placeholders).
- [ ] Cada non-negotiable tiene un test que falla si se rompe y su Estado ya no dice pending.
- [ ] Se cumple al menos un disparador: usuario externo, auth/pagos/datos sensibles, producción, segundo contribuidor, >5 slices o >1 mes.
- [ ] Ejecuta `bash bin/lane-check.sh --lane lite` en verde antes de `just ship`.
EOF
            ;;
        full)
            cat <<'EOF'
- [ ] Todo lo de lite está completo y sin placeholders.
- [ ] 01-discovery, 02-requirements, 03-architecture, 04-pseudocode, 06-testing y meta/00, meta/07 tienen contenido real.
- [ ] El layout cita fuentes oficiales y los ADRs registran las alternativas descartadas.
- [ ] Ejecuta `bash bin/lane-check.sh --lane full` en verde antes de `just ship`.
EOF
            ;;
        tiny)
            cat <<'EOF'
- [ ] specs, non-negotiables y README describen el alcance real.
- [ ] No hay YOLO en lite/full: si el proyecto crece, promociona antes de usar el board como done.
EOF
            ;;
    esac
    echo
    echo "La promoción no borra docs; retira a mano solo lo que no aplique."
}

if [ "$cmd" = "promote" ]; then
    print_checklist
fi

exit "$rc"
