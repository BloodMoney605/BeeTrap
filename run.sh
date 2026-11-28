#!/usr/bin/env bash
# Ejecuta BeeTrap desde cualquier directorio, usando el venv si existe.
set -euo pipefail

ORIGEN="$(readlink -f "${BASH_SOURCE[0]}")"
RUTA="$(cd "$(dirname "$ORIGEN")" && pwd)"

if [ ! -f "$RUTA/beetrap.py" ]; then
    echo "Error: no se encuentra beetrap.py en $RUTA"
    exit 1
fi

cd "$RUTA"

PY="$RUTA/.venv/bin/python"
if [ ! -x "$PY" ]; then
    PY="$(command -v python3 || true)"
fi

if [ -z "$PY" ]; then
    echo "Error: python3 no esta instalado."
    echo "Ejecutar: sudo bash install.sh"
    exit 1
fi

exec "$PY" "$RUTA/beetrap.py" "$@"
