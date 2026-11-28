#!/usr/bin/env bash
#
# Instalador de BeeTrap para distribuciones Linux.
# Detecta el gestor de paquetes, instala dependencias, crea el entorno
# Python y deja el comando global "beetrap" apuntando a esta carpeta.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ "$(id -u)" -ne 0 ]; then
    echo "Ejecutar con sudo: sudo bash install.sh"
    exit 1
fi

if [ ! -f "$SCRIPT_DIR/beetrap.py" ]; then
    echo "Error: no se encuentra beetrap.py en $SCRIPT_DIR"
    exit 1
fi

echo "BeeTrap - instalacion"
echo

echo "[1/4] Instalando dependencias del sistema..."
if command -v apt-get >/dev/null 2>&1; then
    apt-get update
    apt-get install -y hostapd dnsmasq iw iptables python3 python3-pip python3-venv openssl
elif command -v dnf >/dev/null 2>&1; then
    dnf install -y hostapd dnsmasq iw iptables-nft python3 python3-pip openssl \
        || dnf install -y hostapd dnsmasq iw iptables python3 python3-pip openssl
elif command -v pacman >/dev/null 2>&1; then
    pacman -Sy --needed --noconfirm hostapd dnsmasq iw iptables python python-pip openssl
elif command -v zypper >/dev/null 2>&1; then
    zypper --non-interactive install hostapd dnsmasq iw iptables python3 python3-pip openssl
elif command -v apk >/dev/null 2>&1; then
    apk add hostapd dnsmasq iw iptables python3 py3-pip openssl
else
    echo "  [!] gestor de paquetes no reconocido."
    echo "      Instala manualmente: hostapd dnsmasq iw iptables python3 openssl"
fi
echo "  OK"
echo

echo "[2/4] Preparando entorno Python..."
PY_BIN=""
if python3 -m venv "$SCRIPT_DIR/.venv" 2>/dev/null; then
    PY_BIN="$SCRIPT_DIR/.venv/bin/python"
    "$PY_BIN" -m pip install --upgrade pip >/dev/null 2>&1 || true
    "$PY_BIN" -m pip install -r "$SCRIPT_DIR/requirements.txt"
else
    echo "  [!] no se pudo crear el venv; usando el Python del sistema"
    PY_BIN="$(command -v python3)"
    "$PY_BIN" -m pip install -r "$SCRIPT_DIR/requirements.txt" \
        || "$PY_BIN" -m pip install --break-system-packages -r "$SCRIPT_DIR/requirements.txt"
fi
echo "  OK"
echo

echo "[3/4] Generando certificado HTTPS..."
mkdir -p "$SCRIPT_DIR/credentials"
if [ ! -f "$SCRIPT_DIR/credentials/cert.pem" ] || [ ! -f "$SCRIPT_DIR/credentials/key.pem" ]; then
    openssl req -x509 -newkey rsa:2048 \
        -keyout "$SCRIPT_DIR/credentials/key.pem" \
        -out "$SCRIPT_DIR/credentials/cert.pem" \
        -days 365 -nodes -subj "/CN=beetrap" \
        -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" 2>/dev/null \
    || openssl req -x509 -newkey rsa:2048 \
        -keyout "$SCRIPT_DIR/credentials/key.pem" \
        -out "$SCRIPT_DIR/credentials/cert.pem" \
        -days 365 -nodes -subj "/CN=beetrap"
fi
chmod 600 "$SCRIPT_DIR/credentials/key.pem"
chmod 644 "$SCRIPT_DIR/credentials/cert.pem"
echo "  OK"
echo

echo "[4/4] Instalando comando global..."
if [ -f /usr/local/bin/beetrap ] && ! grep -q "beetrap.py" /usr/local/bin/beetrap 2>/dev/null; then
    cp /usr/local/bin/beetrap /usr/local/bin/beetrap.bak
    echo "  [!] comando previo respaldado en /usr/local/bin/beetrap.bak"
fi
cat > /usr/local/bin/beetrap <<EOF
#!/usr/bin/env bash
exec "$PY_BIN" "$SCRIPT_DIR/beetrap.py" "\$@"
EOF
chmod 755 /usr/local/bin/beetrap
echo "  OK"
echo

echo "Verificando instalacion..."
"$PY_BIN" "$SCRIPT_DIR/beetrap.py" --check || true
echo
echo "BeeTrap instalado."
echo "  Ejecutar: sudo beetrap"
echo "  Desde la carpeta: sudo ./run.sh"
echo
