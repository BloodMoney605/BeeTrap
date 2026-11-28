#!/usr/bin/env python3
"""Punto de entrada de BeeTrap."""
import os
import shutil
import sys

VERSION = "1.1.0"
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, BASE_DIR)

DEPENDENCIAS = ["hostapd", "dnsmasq", "iw", "iptables"]


def _check():
    """Diagnostico rapido sin permisos de root."""
    print(f"BeeTrap {VERSION} - diagnostico")
    print()
    ok = True

    if sys.platform.startswith("linux"):
        print(f"  [OK] sistema: Linux ({sys.platform})")
    else:
        print(f"  [FAIL] sistema: {sys.platform} (BeeTrap solo funciona en Linux)")
        ok = False

    print(f"  [OK] python: {sys.version.split()[0]}")

    for cmd in DEPENDENCIAS:
        if shutil.which(cmd):
            print(f"  [OK] {cmd}")
        else:
            print(f"  [FAIL] {cmd} (instalar con: sudo bash install.sh)")
            ok = False

    try:
        import requests  # noqa: F401
        print("  [OK] modulo python: requests")
    except ImportError:
        print("  [FAIL] modulo python: requests (pip install -r requirements.txt)")
        ok = False

    cert = os.path.join(BASE_DIR, "credentials", "cert.pem")
    key = os.path.join(BASE_DIR, "credentials", "key.pem")
    if os.path.exists(cert) and os.path.exists(key):
        print("  [OK] certificado HTTPS")
    else:
        print("  [!] certificado HTTPS ausente (se genera con install.sh)")

    if sys.platform.startswith("linux") and shutil.which("iw"):
        import subprocess
        r = subprocess.run("iw list", shell=True, capture_output=True, text=True)
        if "AP" in r.stdout:
            print("  [OK] la interfaz soporta modo AP")
        else:
            print("  [FAIL] la interfaz no reporta soporte de modo AP")
            ok = False

    print()
    print("  resultado: " + ("listo para usar" if ok else "faltan requisitos"))
    return 0 if ok else 1


def main():
    if not sys.platform.startswith("linux"):
        print()
        print("BeeTrap solo funciona en Linux.")
        print("Necesita hostapd, iw, dnsmasq e iptables, que no existen en")
        print("Windows ni macOS. Usa una PC Linux con WiFi que soporte modo AP.")
        print()
        return 1
    from beetrap.main import main as ejecutar
    ejecutar()
    return 0


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] in ("--check", "--diagnostico", "-c"):
        sys.exit(_check())
    if len(sys.argv) > 1 and sys.argv[1] in ("--version", "-v"):
        print(f"BeeTrap {VERSION}")
        sys.exit(0)
    if len(sys.argv) > 1 and sys.argv[1] in ("--help", "-h"):
        print("Uso: sudo ./run.sh [--check | --version | --help]")
        sys.exit(0)
    sys.exit(main())
