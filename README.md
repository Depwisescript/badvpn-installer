# 🎮 BadVPN UDPGW Installer

<p align="center">
  <img src="https://img.shields.io/badge/Version-1.0-blue?style=for-the-badge" alt="Version">
  <img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge" alt="License">
  <img src="https://img.shields.io/badge/OS-Ubuntu%2FDebian-orange?style=for-the-badge" alt="OS">
  <img src="https://img.shields.io/badge/UDP-Games%20%26%20VoIP-red?style=for-the-badge" alt="UDP">
</p>

Instalador automático de **BadVPN UDPGW** para servidores VPS Linux.
Habilita soporte **UDP** para juegos online, llamadas VoIP y streaming a través de túneles SSH.

Se integra con [SSH WebSocket (websock)](https://github.com/Depwisescript/websock) para acceso completo.

---

## ❓ ¿Qué es BadVPN UDPGW?

**BadVPN UDPGW** es un gateway UDP que permite enviar tráfico UDP a través de conexiones SSH (que solo soportan TCP). Esto es necesario para:

- 🎮 **Juegos Online** — Free Fire, PUBG, Mobile Legends, etc.
- 📞 **Llamadas VoIP** — WhatsApp, Telegram, Discord
- 🎥 **Streaming** — YouTube, TikTok en tiempo real
- 📡 **DNS** — Resolución DNS a través del túnel

Sin UDPGW, los paquetes UDP se pierden y los juegos/llamadas no funcionan.

---

## ⚡ Instalación Rápida

### Solo BadVPN

```bash
bash <(curl -sL https://raw.githubusercontent.com/Depwisescript/badvpn-installer/main/install_badvpn.sh) install
```

### BadVPN + SSH WebSocket (Combo Completo)

```bash
bash <(curl -sL https://raw.githubusercontent.com/Depwisescript/badvpn-installer/main/install_badvpn.sh) full
```

### Clonar y ejecutar

```bash
git clone https://github.com/Depwisescript/badvpn-installer.git
cd badvpn-installer
chmod +x install_badvpn.sh
./install_badvpn.sh
```

---

## 🏗️ Arquitectura

```
┌─────────────────────────────────────────────────────────────┐
│                    TU SERVIDOR VPS                          │
│                                                             │
│  ┌──────────────┐     ┌──────────────┐                     │
│  │  ssh-ws      │     │  OpenSSH     │                     │
│  │  Puerto 80   │────▶│  Puerto 22   │                     │
│  │  (WebSocket) │     │              │                     │
│  └──────────────┘     └──────┬───────┘                     │
│                              │                              │
│  ┌──────────────┐     ┌──────▼───────┐                     │
│  │  ssh-wss     │     │  badvpn      │                     │
│  │  Puerto 443  │────▶│  UDPGW       │                     │
│  │  (WSS + TLS) │     │  :7300 :7200 │                     │
│  └──────────────┘     └──────────────┘                     │
│                              │                              │
│                        ┌─────▼──────┐                      │
│                        │ Internet   │                      │
│                        │ UDP Traffic│                      │
│                        │ 🎮📞🎥    │                      │
│                        └────────────┘                      │
└─────────────────────────────────────────────────────────────┘
```

**Flujo de datos:**
1. 📱 Cliente → WebSocket (:80/:443) → SSH (:22)
2. SSH establece túnel TCP
3. Tráfico UDP del juego/llamada → UDPGW (:7300) → Internet

---

## 📋 Menú Interactivo

```
╔══════════════════════════════════════════════╗
║     BadVPN UDPGW Installer v1.0              ║
║     Para Juegos, Llamadas y VoIP             ║
╚══════════════════════════════════════════════╝

  1) 🎮 Instalar BadVPN UDPGW (solo)
  2) 🚀 Instalación Completa (BadVPN + SSH WebSocket)
  3) 📊 Ver Estado
  4) 🔄 Reiniciar Servicios
  5) 🗑️  Desinstalar
  0) ❌ Salir
```

---

## 🔧 Comandos Directos

| Comando | Descripción |
|---|---|
| `./install_badvpn.sh` | Menú interactivo |
| `./install_badvpn.sh install` | Instalar solo BadVPN |
| `./install_badvpn.sh full` | Instalar BadVPN + SSH WebSocket |
| `./install_badvpn.sh status` | Ver estado de servicios |
| `./install_badvpn.sh restart` | Reiniciar servicios |
| `./install_badvpn.sh uninstall` | Desinstalar completamente |

---

## 📱 Configuración de Clientes

### HTTP Injector

| Campo | Valor |
|---|---|
| **SSH Host** | `IP_DE_TU_VPS` |
| **SSH Port** | `22` |
| **Proxy Type** | `WebSocket` |
| **WebSocket Host** | `ws://IP:80` o `wss://IP:443` |
| **UDPGW Port** | `7300` |

### HTTP Custom

| Campo | Valor |
|---|---|
| **Método** | `SSH + WebSocket` |
| **Host** | `IP_DE_TU_VPS` |
| **Puerto SSH** | `22` |
| **Puerto WS** | `80` o `443` |
| **UDPGW** | `7300` |

### HA Tunnel Plus

| Campo | Valor |
|---|---|
| **Tipo** | `SSH` |
| **Host** | `IP_DE_TU_VPS:22` |
| **UDPGW** | `127.0.0.1:7300` |

---

## 📊 Monitoreo

```bash
# Estado de los servicios
systemctl status badvpn-udpgw-7300
systemctl status badvpn-udpgw-7200

# Logs en tiempo real
journalctl -u badvpn-udpgw-7300 -f

# Reiniciar
systemctl restart badvpn-udpgw-7300 badvpn-udpgw-7200

# Verificar integración completa
systemctl status ssh-ws ssh-wss badvpn-udpgw-7300 badvpn-udpgw-7200
```

---

## 📦 ¿Qué instala?

| Componente | Propósito |
|---|---|
| `build-essential` + `cmake` | Para compilar desde source |
| `badvpn-udpgw` | Gateway UDP en `/usr/local/bin/` |
| `badvpn-udpgw-7300.service` | Servicio systemd puerto 7300 |
| `badvpn-udpgw-7200.service` | Servicio systemd puerto 7200 |

---

## 🔗 Integración con SSH WebSocket

Este instalador se integra con [websock](https://github.com/Depwisescript/websock):

| Servicio | Puerto | Función |
|---|---|---|
| `ssh-ws` | 80 | WebSocket → SSH |
| `ssh-wss` | 443 | WebSocket SSL → SSH |
| `badvpn-udpgw-7300` | 7300 | UDP Gateway (Juegos) |
| `badvpn-udpgw-7200` | 7200 | UDP Gateway (VoIP) |

Para instalar todo junto:
```bash
bash <(curl -sL https://raw.githubusercontent.com/Depwisescript/badvpn-installer/main/install_badvpn.sh) full
```

---

## ⚙️ Requisitos

- Ubuntu 18.04+ / Debian 10+
- GCC / build-essential
- CMake 3.x+
- Acceso root (`sudo`)

---

## 🗑️ Desinstalación

```bash
./install_badvpn.sh uninstall
```

---

<p align="center">
  <b>Hecho con ❤️ por <a href="https://github.com/Depwisescript">Depwisescript</a></b>
</p>
