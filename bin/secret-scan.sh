#!/usr/bin/env bash
# secret-scan.sh — elige el modo de gitleaks según el entorno.
#
# En CI no hay staging y `protect --staged` pasaría sin escanear nada: se usa
# `detect --source .` sobre el checkout y su histórico. En local se mantiene
# `protect --staged` para el hook pre-commit.
set -euo pipefail

if ! command -v gitleaks >/dev/null 2>&1; then
    echo "✗ gitleaks no está instalado (mise install gitleaks)" >&2
    exit 1
fi

if [ "${CI:-}" = "true" ] || [ "${GITHUB_ACTIONS:-}" = "true" ]; then
    # `detect` cubre el histórico; `dir` cubre el árbol de trabajo, incluidos
    # archivos sin commitear. Juntos escanean todo el checkout de CI.
    gitleaks detect --source . --redact "$@"
    gitleaks dir . --redact "$@"
    exit 0
fi

exec gitleaks protect --staged --redact "$@"
