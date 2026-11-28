#!/bin/bash
set -uo pipefail

RUTA="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "BeeTrap - Diagnostico"
echo

echo "sistema:"
. /etc/os-release 2>/dev/null && echo "  ${PRETTY_NAME:-desconocido}" || echo "  desconocido"
echo "  kernel: $(uname -r)"
echo "  python: $(python3 --version 2>/dev/null || echo 'no encontrado')"
echo

echo "herramientas:"
for cmd in hostapd dnsmasq iw iptables openssl; do
    command -v "$cmd" >/dev/null 2>&1 \
        && echo "  [OK] $cmd" \
        || echo "  [FAIL] $cmd"
done
echo

echo "dependencias python:"
python3 -c "import requests" 2>/dev/null \
    && echo "  [OK] requests" \
    || echo "  [FAIL] requests"
echo

IFACE=$(iw dev 2>/dev/null | grep Interface | awk '{print $2}' | head -1)
echo "interfaz WiFi detectada: ${IFACE:-ninguna}"
echo

if [ -n "$IFACE" ]; then
    if iw list 2>/dev/null | grep -q "AP"; then
        echo "  [OK] modo AP soportado"
    else
        echo "  [FAIL] modo AP no soportado"
    fi
    echo "  canal: $(iw dev "$IFACE" info 2>/dev/null | grep channel | awk '{print $2}')"
fi
echo

echo "procesos actuales:"
for proc in hostapd dnsmasq; do
    pgrep -x "$proc" >/dev/null 2>&1 \
        && echo "  $proc: activo" \
        || echo "  $proc: detenido"
done
echo

echo "reglas iptables activas:"
iptables -t nat -L PREROUTING -n 2>/dev/null | grep REDIRECT | head -3 || echo "  ninguna"
echo

echo "certificados:"
ls -l "$RUTA/credentials/" 2>/dev/null || echo "  no encontrados"
echo

echo "entorno virtual:"
[ -x "$RUTA/.venv/bin/python" ] \
    && echo "  [OK] $RUTA/.venv" \
    || echo "  [!] no hay venv (se usara el python del sistema)"
