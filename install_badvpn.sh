#!/bin/bash
# ═══════════════════════════════════════════════════════════════
#  BadVPN UDPGW Installer v1.0
#  Instala y configura badvpn-udpgw para juegos y llamadas
#  Se integra con SSH WebSocket (websock)
#  Autor: Depwise | github.com/Depwisescript
# ═══════════════════════════════════════════════════════════════

set -e

# ── Colores ──
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
PURPLE='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

BADVPN_BIN="/usr/local/bin/badvpn-udpgw"
SERVICE_7300="badvpn-udpgw-7300"
SERVICE_7200="badvpn-udpgw-7200"
PORT_1=7300
PORT_2=7200
BADVPN_REPO="https://github.com/ambrop72/badvpn.git"

# ── Verificación de root ──
check_root() {
    if [ "$(id -u)" != "0" ]; then
        echo -e "${RED}[✘] Este script debe ejecutarse como root (sudo).${NC}"
        exit 1
    fi
}

# ── Banner ──
show_banner() {
    clear
    echo -e "${PURPLE}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${PURPLE}║${CYAN}${BOLD}     BadVPN UDPGW Installer v1.0             ${NC}${PURPLE}║${NC}"
    echo -e "${PURPLE}║${NC}     Para Juegos, Llamadas y VoIP            ${PURPLE}║${NC}"
    echo -e "${PURPLE}║${NC}     Puertos: 7300 + 7200                    ${PURPLE}║${NC}"
    echo -e "${PURPLE}║${NC}     github.com/Depwisescript                ${PURPLE}║${NC}"
    echo -e "${PURPLE}╚══════════════════════════════════════════════╝${NC}"
    echo ""
}

# ── Instalar dependencias de compilación ──
install_build_deps() {
    echo -e "${CYAN}[1/4] Instalando dependencias de compilación...${NC}"
    apt-get update -qq > /dev/null 2>&1
    apt-get install -y -qq build-essential cmake git > /dev/null 2>&1
    echo -e "${GREEN}  ✔ build-essential, cmake y git instalados.${NC}"
}

# ── Compilar BadVPN desde source ──
compile_badvpn() {
    echo -e "${CYAN}[2/4] Compilando BadVPN UDPGW desde source...${NC}"

    # Si ya existe el binario, preguntar
    if [ -f "$BADVPN_BIN" ]; then
        echo -e "${YELLOW}  ⚠ BadVPN ya está instalado en ${BADVPN_BIN}${NC}"
        echo -e "${YELLOW}    Recompilando...${NC}"
    fi

    # Clonar y compilar
    local BUILD_DIR="/tmp/badvpn-build"
    rm -rf "$BUILD_DIR"
    
    echo -e "  ${CYAN}→ Clonando repositorio...${NC}"
    git clone --quiet "$BADVPN_REPO" "$BUILD_DIR" > /dev/null 2>&1

    echo -e "  ${CYAN}→ Configurando con CMake...${NC}"
    cd "$BUILD_DIR"
    mkdir -p build && cd build
    cmake .. -DBUILD_NOTHING_BY_DEFAULT=1 -DBUILD_UDPGW=1 > /dev/null 2>&1

    echo -e "  ${CYAN}→ Compilando...${NC}"
    make -j$(nproc) > /dev/null 2>&1

    # Instalar binario
    if [ -f "udpgw/badvpn-udpgw" ]; then
        cp udpgw/badvpn-udpgw "$BADVPN_BIN"
        chmod +x "$BADVPN_BIN"
        echo -e "${GREEN}  ✔ BadVPN UDPGW compilado e instalado en ${BADVPN_BIN}${NC}"
    else
        echo -e "${RED}  ✘ Error: No se encontró el binario compilado.${NC}"
        echo -e "${YELLOW}    Intentando método alternativo (descarga directa)...${NC}"
        download_binary
    fi

    # Limpiar
    rm -rf "$BUILD_DIR"
}

# ── Descargar binario pre-compilado (fallback) ──
download_binary() {
    echo -e "${CYAN}  → Descargando binario pre-compilado...${NC}"
    
    local ARCH
    ARCH=$(uname -m)
    local URL=""
    
    case "$ARCH" in
        x86_64|amd64)
            # Intentar compilar con un método más simple
            apt-get install -y -qq badvpn > /dev/null 2>&1 && {
                # Si el paquete existe en los repos
                if command -v badvpn-udpgw &> /dev/null; then
                    ln -sf "$(which badvpn-udpgw)" "$BADVPN_BIN"
                    echo -e "${GREEN}  ✔ BadVPN instalado desde repositorio.${NC}"
                    return
                fi
            }
            
            # Método alternativo: compilar solo udpgw manualmente
            compile_minimal
            ;;
        aarch64|arm64)
            compile_minimal
            ;;
        *)
            echo -e "${RED}  ✘ Arquitectura no soportada: ${ARCH}${NC}"
            exit 1
            ;;
    esac
}

# ── Compilación mínima sin CMake ──
compile_minimal() {
    echo -e "${CYAN}  → Compilación mínima directa...${NC}"
    
    local BUILD_DIR="/tmp/badvpn-minimal"
    rm -rf "$BUILD_DIR"
    git clone --quiet "$BADVPN_REPO" "$BUILD_DIR" > /dev/null 2>&1
    
    cd "$BUILD_DIR"
    
    # Compilar solo udpgw con gcc directo
    gcc -o badvpn-udpgw \
        udpgw/udpgw.c \
        base/BLog.c \
        base/BPending.c \
        system/BReactor_badvpn.c \
        system/BTime.c \
        system/BUnixSignal.c \
        system/BNetwork.c \
        system/BConnection_unix.c \
        system/BDatagram_unix.c \
        system/BSignal.c \
        flowextra/PacketPassInactivityMonitor.c \
        flow/PacketPassFairQueue.c \
        flow/PacketProtoFlow.c \
        flow/PacketStreamSender.c \
        flow/PacketProtoDecoder.c \
        flow/PacketProtoEncoder.c \
        flow/StreamPassInterface.c \
        flow/StreamRecvInterface.c \
        flow/PacketPassInterface.c \
        flow/PacketRecvInterface.c \
        flow/SinglePacketBuffer.c \
        flow/BufferWriter.c \
        flow/PacketBuffer.c \
        flow/PacketCopier.c \
        -I. \
        -DBADVPN_USE_SIGNALFD \
        -DBADVPN_USE_EPOLL \
        -DBADVPN_LINUX \
        -DBADVPN_BREACTOR_BADVPN \
        -DBADVPN_THREAD_SAFE=0 \
        -lrt -lpthread \
        -o "$BADVPN_BIN" 2>/dev/null || {
            # Si la compilación directa falla, usar CMake como último recurso
            echo -e "${YELLOW}  ⚠ Compilación directa falló, usando CMake...${NC}"
            mkdir -p build && cd build
            cmake .. -DBUILD_NOTHING_BY_DEFAULT=1 -DBUILD_UDPGW=1 > /dev/null 2>&1
            make -j$(nproc) > /dev/null 2>&1
            cp udpgw/badvpn-udpgw "$BADVPN_BIN" 2>/dev/null || {
                echo -e "${RED}  ✘ Error: No se pudo compilar BadVPN.${NC}"
                rm -rf "$BUILD_DIR"
                exit 1
            }
        }
    
    chmod +x "$BADVPN_BIN"
    rm -rf "$BUILD_DIR"
    echo -e "${GREEN}  ✔ BadVPN UDPGW compilado exitosamente.${NC}"
}

# ── Crear servicios systemd ──
create_services() {
    echo -e "${CYAN}[3/4] Creando servicios systemd...${NC}"

    # Servicio Puerto 7300 (Principal - Juegos)
    cat > "/etc/systemd/system/${SERVICE_7300}.service" << EOF
[Unit]
Description=BadVPN UDPGW Puerto ${PORT_1} (Juegos/Llamadas)
After=network.target

[Service]
Type=simple
ExecStart=${BADVPN_BIN} --listen-addr 127.0.0.1:${PORT_1} --max-clients 999 --max-connections-for-client 10
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

    # Servicio Puerto 7200 (Secundario - VoIP)
    cat > "/etc/systemd/system/${SERVICE_7200}.service" << EOF
[Unit]
Description=BadVPN UDPGW Puerto ${PORT_2} (VoIP/Backup)
After=network.target

[Service]
Type=simple
ExecStart=${BADVPN_BIN} --listen-addr 127.0.0.1:${PORT_2} --max-clients 999 --max-connections-for-client 10
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    echo -e "${GREEN}  ✔ Servicios creados en puertos ${PORT_1} y ${PORT_2}.${NC}"
}

# ── Iniciar servicios ──
start_services() {
    echo -e "${CYAN}[4/4] Iniciando servicios...${NC}"

    systemctl enable "${SERVICE_7300}" > /dev/null 2>&1
    systemctl enable "${SERVICE_7200}" > /dev/null 2>&1
    systemctl start "${SERVICE_7300}"
    systemctl start "${SERVICE_7200}"

    sleep 2

    if systemctl is-active --quiet "${SERVICE_7300}"; then
        echo -e "${GREEN}  ✔ UDPGW Puerto ${PORT_1} → ACTIVO ✅ (Juegos)${NC}"
    else
        echo -e "${RED}  ✘ UDPGW Puerto ${PORT_1} → ERROR ❌${NC}"
        echo -e "${YELLOW}    journalctl -u ${SERVICE_7300} -n 20${NC}"
    fi

    if systemctl is-active --quiet "${SERVICE_7200}"; then
        echo -e "${GREEN}  ✔ UDPGW Puerto ${PORT_2} → ACTIVO ✅ (VoIP)${NC}"
    else
        echo -e "${RED}  ✘ UDPGW Puerto ${PORT_2} → ERROR ❌${NC}"
        echo -e "${YELLOW}    journalctl -u ${SERVICE_7200} -n 20${NC}"
    fi
}

# ── Resumen final ──
show_summary() {
    local PUBLIC_IP
    PUBLIC_IP=$(curl -s ifconfig.me 2>/dev/null || curl -s icanhazip.com 2>/dev/null || echo "N/A")

    # Detectar si SSH WebSocket está instalado
    local WS_STATUS="${RED}No instalado${NC}"
    local WSS_STATUS="${RED}No instalado${NC}"
    if systemctl is-active --quiet ssh-ws 2>/dev/null; then
        WS_STATUS="${GREEN}ACTIVO (:80)${NC}"
    fi
    if systemctl is-active --quiet ssh-wss 2>/dev/null; then
        WSS_STATUS="${GREEN}ACTIVO (:443)${NC}"
    fi

    echo ""
    echo -e "${PURPLE}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${PURPLE}║${GREEN}${BOLD}       ✅ INSTALACIÓN COMPLETADA             ${NC}${PURPLE}║${NC}"
    echo -e "${PURPLE}╚══════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BOLD}🎮 BadVPN UDPGW:${NC}"
    echo -e "  Puerto Juegos:  ${CYAN}${PORT_1}${NC} (principal)"
    echo -e "  Puerto VoIP:    ${CYAN}${PORT_2}${NC} (secundario)"
    echo -e "  Max Clientes:   ${CYAN}999${NC}"
    echo -e "  Escucha en:     ${CYAN}127.0.0.1${NC} (solo local)"
    echo ""
    echo -e "${BOLD}🌐 SSH WebSocket (Integración):${NC}"
    echo -e "  WS:   ${WS_STATUS}"
    echo -e "  WSS:  ${WSS_STATUS}"
    echo ""
    echo -e "${BOLD}📡 Datos de Conexión:${NC}"
    echo -e "  IP:         ${CYAN}${PUBLIC_IP}${NC}"
    echo -e "  SSH:        ${CYAN}22${NC}"
    echo -e "  UDPGW:      ${CYAN}${PORT_1}${NC} o ${CYAN}${PORT_2}${NC}"
    echo ""
    echo -e "${BOLD}📱 Config HTTP Injector (SSH + UDPGW):${NC}"
    echo -e "  SSH Host:      ${CYAN}${PUBLIC_IP}${NC}"
    echo -e "  SSH Port:      ${CYAN}22${NC}"
    echo -e "  UDPGW Port:    ${CYAN}${PORT_1}${NC}"
    echo -e "  WS Host:       ${CYAN}ws://${PUBLIC_IP}:80${NC}"
    echo ""
    echo -e "${BOLD}📱 Config HTTP Custom (SSH + UDPGW):${NC}"
    echo -e "  Método:        ${CYAN}SSH + WebSocket${NC}"
    echo -e "  Host:          ${CYAN}${PUBLIC_IP}${NC}"
    echo -e "  Puerto SSH:    ${CYAN}22${NC}"
    echo -e "  Puerto UDPGW:  ${CYAN}${PORT_1}${NC}"
    echo -e "  WS/WSS:        ${CYAN}ws://${PUBLIC_IP}:80${NC}"
    echo ""
    echo -e "${BOLD}📋 Comandos:${NC}"
    echo -e "  Estado:    ${YELLOW}systemctl status ${SERVICE_7300}${NC}"
    echo -e "  Logs:      ${YELLOW}journalctl -u ${SERVICE_7300} -f${NC}"
    echo -e "  Reiniciar: ${YELLOW}systemctl restart ${SERVICE_7300} ${SERVICE_7200}${NC}"
    echo ""

    if ! systemctl is-active --quiet ssh-ws 2>/dev/null; then
        echo -e "${YELLOW}💡 TIP: Instala SSH WebSocket para acceso por puertos 80/443:${NC}"
        echo -e "  ${CYAN}bash <(curl -sL https://raw.githubusercontent.com/Depwisescript/websock/main/install_ssh_ws.sh) install${NC}"
        echo ""
    fi
}

# ── Mostrar estado ──
show_status() {
    show_banner
    echo -e "${BOLD}📊 Estado de BadVPN UDPGW:${NC}"
    echo ""

    # Verificar binario
    if [ -f "$BADVPN_BIN" ]; then
        echo -e "  ${GREEN}✔ Binario: ${BADVPN_BIN}${NC}"
    else
        echo -e "  ${RED}✘ Binario no encontrado${NC}"
    fi

    echo ""
    for svc in "$SERVICE_7300" "$SERVICE_7200"; do
        if systemctl is-active --quiet "$svc" 2>/dev/null; then
            echo -e "  ${GREEN}● ${svc} → ACTIVO${NC}"
        else
            echo -e "  ${RED}● ${svc} → INACTIVO${NC}"
        fi
    done

    echo ""
    echo -e "${BOLD}🔌 Puertos Escuchando:${NC}"
    ss -tlnp | grep -E ":(${PORT_1}|${PORT_2}) " 2>/dev/null || echo -e "  ${YELLOW}Ningún puerto activo.${NC}"
    echo ""

    # Estado de WebSocket (integración)
    echo -e "${BOLD}🌐 SSH WebSocket (Integración):${NC}"
    if systemctl is-active --quiet ssh-ws 2>/dev/null; then
        echo -e "  ${GREEN}● ssh-ws  (Puerto 80)  → ACTIVO${NC}"
    else
        echo -e "  ${RED}● ssh-ws  (Puerto 80)  → NO INSTALADO${NC}"
    fi
    if systemctl is-active --quiet ssh-wss 2>/dev/null; then
        echo -e "  ${GREEN}● ssh-wss (Puerto 443) → ACTIVO${NC}"
    else
        echo -e "  ${RED}● ssh-wss (Puerto 443) → NO INSTALADO${NC}"
    fi
    echo ""
}

# ── Desinstalar ──
uninstall() {
    show_banner
    echo -e "${YELLOW}⚠ Desinstalando BadVPN UDPGW...${NC}"
    echo ""

    systemctl stop "${SERVICE_7300}" 2>/dev/null || true
    systemctl stop "${SERVICE_7200}" 2>/dev/null || true
    systemctl disable "${SERVICE_7300}" 2>/dev/null || true
    systemctl disable "${SERVICE_7200}" 2>/dev/null || true

    rm -f "/etc/systemd/system/${SERVICE_7300}.service"
    rm -f "/etc/systemd/system/${SERVICE_7200}.service"
    rm -f "$BADVPN_BIN"

    systemctl daemon-reload

    echo -e "${GREEN}✅ BadVPN UDPGW desinstalado completamente.${NC}"
    echo -e "  ${CYAN}Servicios, binario y configuraciones eliminados.${NC}"
    echo ""
}

# ── Instalar integración completa (BadVPN + WebSocket) ──
install_full() {
    show_banner
    echo -e "${BOLD}🚀 INSTALACIÓN COMPLETA: BadVPN + SSH WebSocket${NC}"
    echo ""

    # 1. Instalar BadVPN
    install_build_deps
    compile_badvpn
    create_services
    start_services

    # 2. Instalar SSH WebSocket si no está
    if ! systemctl is-active --quiet ssh-ws 2>/dev/null; then
        echo ""
        echo -e "${CYAN}🌐 Instalando SSH WebSocket (websock)...${NC}"
        bash <(curl -sL https://raw.githubusercontent.com/Depwisescript/websock/main/install_ssh_ws.sh) install
    else
        echo -e "${GREEN}  ✔ SSH WebSocket ya está activo.${NC}"
    fi

    show_summary
}

# ── Menú Principal ──
show_menu() {
    show_banner
    echo -e "${BOLD}Selecciona una opción:${NC}"
    echo ""
    echo -e "  ${GREEN}1)${NC} 🎮 Instalar BadVPN UDPGW (solo)"
    echo -e "  ${CYAN}2)${NC} 🚀 Instalación Completa (BadVPN + SSH WebSocket)"
    echo -e "  ${YELLOW}3)${NC} 📊 Ver Estado"
    echo -e "  ${YELLOW}4)${NC} 🔄 Reiniciar Servicios"
    echo -e "  ${RED}5)${NC} 🗑️  Desinstalar"
    echo -e "  ${PURPLE}0)${NC} ❌ Salir"
    echo ""
    read -rp "Opción [0-5]: " opcion

    case "$opcion" in
        1)
            show_banner
            install_build_deps
            compile_badvpn
            create_services
            start_services
            show_summary
            ;;
        2)
            install_full
            ;;
        3)
            show_status
            ;;
        4)
            show_banner
            echo -e "${CYAN}🔄 Reiniciando servicios...${NC}"
            systemctl restart "${SERVICE_7300}" 2>/dev/null
            systemctl restart "${SERVICE_7200}" 2>/dev/null
            sleep 2
            show_status
            ;;
        5)
            uninstall
            ;;
        0)
            echo -e "${CYAN}Saliendo...${NC}"
            exit 0
            ;;
        *)
            echo -e "${RED}Opción inválida.${NC}"
            sleep 1
            show_menu
            ;;
    esac
}

# ── Soporte para argumentos directos ──
case "${1:-}" in
    install)
        check_root
        show_banner
        install_build_deps
        compile_badvpn
        create_services
        start_services
        show_summary
        ;;
    full)
        check_root
        install_full
        ;;
    status)
        check_root
        show_status
        ;;
    restart)
        check_root
        systemctl restart "${SERVICE_7300}" "${SERVICE_7200}"
        echo -e "${GREEN}✅ Servicios reiniciados.${NC}"
        ;;
    uninstall)
        check_root
        uninstall
        ;;
    *)
        check_root
        show_menu
        ;;
esac
