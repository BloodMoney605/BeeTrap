# BeeTrap

Evil twin proxy para auditoria de seguridad inalambrica.
Crea un punto de acceso falso, resuelve todo el DNS hacia el equipo que lo
ejecuta y muestra una pagina de inicio de sesion de un servicio conocido para
registrar las credenciales introducidas **en un entorno de prueba propio**.

**Plataforma: solo Linux.** BeeTrap no funciona en Windows ni en macOS; ver
[Requisitos](#requisitos).

> **Aviso legal**
>
> BeeTrap fue creada exclusivamente con fines educativos y de auditoria de
> seguridad autorizada. Permite comprender como funcionan los ataques de tipo
> evil twin para poder defenderse de ellos.
>
> El uso no autorizado contra redes de terceros es ilegal y eticamente
> reprobable. Cada usuario es responsable del uso que le de a esta herramienta.
> Si no estas realizando una auditoria con permiso explicito por escrito, no
> uses esto.
>
> No uses BeeTrap para capturar credenciales de personas que no hayan dado su
> consentimiento informado.

## Como funciona

1. `hostapd` levanta un punto de acceso WiFi con el nombre que elijas.
2. `dnsmasq` entrega DHCP y responde todas las consultas DNS con la IP del AP
   (captive portal).
3. Un proxy HTTP responde las verificaciones de conectividad de los
   dispositivos cliente (Android, iOS, Windows, Firefox y Debian) y sirve la
   pagina de login elegida.
4. Las credenciales enviadas se muestran en consola y se guardan en
   `captures/credentials/`.

## Requisitos

- **Linux** con systemd o equivalente (no funciona en Windows ni macOS: necesita
  hostapd, iw, iptables y dnsmasq).
- Una interfaz WiFi que soporte **modo AP**.
- Python 3.9 o superior.
- Permisos de root.

Distribuciones probadas: Debian/Ubuntu, Fedora, Arch Linux, openSUSE y Alpine.
En Fedora el paquete de iptables es `iptables-nft`.

## Instalacion

```bash
git clone https://github.com/<usuario>/BeeTrap.git
cd BeeTrap
sudo bash install.sh
```

El instalador detecta `apt`, `dnf`, `pacman`, `zypper` o `apk`, instala las
dependencias del sistema, crea un entorno virtual en `.venv`, genera el
certificado HTTPS y deja el comando global `beetrap`.

### Ejecucion local (sin instalar el comando global)

```bash
sudo ./run.sh
```

### Verificar el entorno

```bash
./run.sh --check
```

Comprueba plataforma, dependencias, certificado y soporte de modo AP sin
necesitar root.

## Uso

```bash
sudo beetrap
```

1. Elegir la pagina a suplantar (Facebook, Instagram, Google, X, LinkedIn,
   GitHub o TikTok).
2. Configurar SSID, interfaz WiFi y puerto del proxy (80 por defecto).
3. Elegir medidas de seguridad (opcional).
4. Conectar el dispositivo de prueba a la red WiFi creada.
5. Las credenciales aparecen en consola y se guardan en
   `captures/credentials/`.

`Ctrl+C` detiene el AP, el proxy y restaura los cambios del sistema.

### Estructura de una captura

Formato: `{target}_{email}_{timestamp}.txt`

```
Tiempo: 20260601_152706_123456
Target: accounts.google.com
IP: 10.77.195.234
Email: prueba@ejemplo.com
Password: supersecreto123
```

`captures/` y `credentials/*.pem` estan en `.gitignore`: nunca se suben al
repositorio.

## Estructura del proyecto

```
BeeTrap/
├── beetrap.py              # Entry point y --check
├── run.sh                  # Lanzador portable (usa .venv si existe)
├── install.sh              # Instalador multi-distro
├── requirements.txt
├── README.md
├── LICENSE
├── .gitignore
├── scripts/
│   └── diagnostico.sh      # Diagnostico del sistema
└── beetrap/
    ├── __init__.py
    ├── main.py             # Menu y orquestacion
    ├── access_point.py     # hostapd + dnsmasq
    ├── firewall.py         # iptables
    ├── proxy.py            # Proxy + captive portal
    ├── templates.py        # Paginas de login HTML
    ├── config.py           # Configuracion y PRESETS
    ├── capture.py          # Registro de capturas
    ├── rewrite.py          # Reescritura de URLs
    └── stealth.py          # Medidas de seguridad opcionales
```

`credentials/` y `captures/` se crean al ejecutar el instalador o la
herramienta; no forman parte del repositorio.

## Medidas de seguridad (opcionales)

### 1. Basicas

- Cambia la MAC de la interfaz WiFi.
- Bloquea el trafico entre clientes.
- Aisla la interfaz del equipo que ejecuta BeeTrap.
- Deshabilita logs del sistema.
- Namespace de red aislado.

### 2. Identidad y ubicacion

- Subred IP aleatoria en cada ejecucion.
- Zona horaria falsa (pais aleatorio).
- Hostname del sistema cambiado.
- Salida por Tor si `tor` esta instalado y corriendo.

### 3. Huella digital de red

- TTL spoofing.
- TCP timestamps desactivados (se restauran al salir).
- IPv6 desactivado (se restaura al salir).
- Vendor class DHCP aleatorio.
- Tiempo de concesion DHCP variable.

### 4. Contra-analisis forense

- Core dumps desactivados (se restaura `kernel.core_pattern` al salir).
- `/etc/machine-id` aleatorio (se restaura al salir).
- `/tmp` y `/var/log` montados en tmpfs (se desmontan al salir; si ya eran
  tmpfs no se tocan).
- Limpieza de historial de shell, journalctl y dmesg al salir.

## Captive portal

El proxy responde automaticamente a las verificaciones de conectividad de los
**dispositivos que se conectan al AP**. Esta tabla no son plataformas donde
corre BeeTrap: BeeTrap siempre corre en Linux.

| OS del cliente | Endpoint | Respuesta |
|---|---|---|
| Android | connectivitycheck.gstatic.com/generate_204 | 302 a /login |
| iOS | captive.apple.com/hotspot-detect.html | HTML con meta refresh |
| Windows | msftconnecttest.com/connecttest.txt | 302 a /login |
| Firefox | detectportal.firefox.com | 302 a /login |
| Debian | network-test.debian.org | 302 a /login |

## Solucion de problemas

**El AP no aparece**

Verificar que la interfaz soporte modo AP:

```bash
iw list | grep "AP"
```

Si `hostapd` falla por dominio regulatorio, configurar el pais:

```bash
sudo iw reg set AR   # reemplazar por tu codigo de pais
```

**El dispositivo no se conecta**

Detener procesos conflictivos:

```bash
sudo systemctl stop NetworkManager
sudo pkill -x wpa_supplicant
sudo pkill -x dnsmasq
```

**El captive portal no se abre**

Verificar las reglas de iptables:

```bash
sudo iptables -t nat -L PREROUTING -n
```

**El proxy no responde**

Verificar que el puerto este libre:

```bash
ss -tulnp | grep -E ':80|:443'
```

Si usas otro puerto, BeeTrap agrega una regla REDIRECT; si usas el puerto 80
el proxy escucha directo.

**Faltan dependencias**

```bash
sudo bash install.sh
./run.sh --check
```

## Licencia

MIT. Ver [LICENSE](LICENSE).

Este proyecto se distribuye con fines educativos y de auditoria de seguridad
autorizada. Los autores no se hacen responsables del mal uso.
