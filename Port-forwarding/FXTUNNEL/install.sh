#!/usr/bin/env bash
# ==============================================================================
#  FXTUNNEL AUTO INSTALLER & MANAGER — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_fxtunnel_$$.log"
SERVICE_FILE="/etc/systemd/system/skahost-fxtunnel.service"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Neon Cyber Color Palette (SPARK TECH | SKA)
M="\e[95m"
C="\e[96m"
B="\e[94m"
G="\e[92m"
Y="\e[93m"
R="\e[91m"
W="\e[97m"
D="\e[90m"
V="\e[38;5;141m"
BOLD="\e[1m"
N="\e[0m"

SYS_OS=""
SYS_RAM=""
SYS_IP=""
BOX_W=75
HR=""
THIN=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

refresh_box_dims() {
    local cols
    cols=$(tput cols 2>/dev/null || echo 75)
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=75
    BOX_W=$((cols - 4))
    ((BOX_W > 75)) && BOX_W=75
    ((BOX_W < 46)) && BOX_W=46
    HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
    THIN=$(printf '─%.0s' $(seq 1 $((BOX_W - 4))))
}

strip_ansi() {
    printf '%b' "$1" | sed -E 's/\x1B\[[0-9;]*[mK]//g'
}

box_row() {
    refresh_box_dims
    local col="$1"
    local content="$2"
    local max_inner=$((BOX_W - 2))
    local plain len pad

    plain=$(strip_ansi "$content")
    len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m)
    len=${len// /}

    if ((len > max_inner)); then
        plain="${plain:0:$((max_inner - 1))}…"
        content="${W}${plain}${N}"
        len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m)
        len=${len// /}
    fi

    pad=$((max_inner - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_empty() {
    refresh_box_dims
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(ascii_clean "${NAME:-Linux}")
        SYS_OS="${SYS_OS%% *}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS="${SYS_OS} ${VERSION_ID}"
    else
        SYS_OS="Linux"
    fi
    SYS_OS="${SYS_OS:0:14}"

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_RAM="${SYS_RAM:0:12}"
}

detect_fxtunnel_bin() {
    if command -v fxtunnel >/dev/null 2>&1; then
        command -v fxtunnel
        return 0
    elif [[ -x /root/.local/bin/fxtunnel ]]; then
        echo "/root/.local/bin/fxtunnel"
        return 0
    elif [[ -x /usr/local/bin/fxtunnel ]]; then
        echo "/usr/local/bin/fxtunnel"
        return 0
    fi
    return 1
}

run_step() {
    local current=$1
    local total=$2
    local label=$3
    shift 3

    local width=24
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))
    local fbar="" ebar=""
    for ((i=0; i<filled; i++)); do fbar+="█"; done
    for ((i=0; i<empty; i++)); do ebar+="░"; done

    : > "$TMP_LOG"
    "$@" > "$TMP_LOG" 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${D}│ ${W}%-36s${N}" "$percent" "$label..."
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-36s${N}\n" "$percent" "$label"
        return 0
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-36s${N}\n" "$percent" "$label (Failed)"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local f_stat
    if systemctl is-active --quiet skahost-fxtunnel.service 2>/dev/null; then
        f_stat="${G}● RUNNING${N}"
    elif detect_fxtunnel_bin >/dev/null 2>&1; then
        f_stat="${Y}● STOPPED${N}"
    else
        f_stat="${R}○ NOT INSTALLED${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((BOX_W >= 62)); then
        box_row "$M" "      ${C}${BOLD}█▀▀╗ █ █╗ ▀█▀╗ █ █╗ █▄ █╗ █▄ █╗ █▀▀╗ █╗  ${N}"
        box_row "$M" "      ${V}${BOLD}█▀▀╝ ▀█╔╝  █╔╝ █ █║ █ ▀█║ █ ▀█║ █▀▀╝ █║  ${N}"
        box_row "$M" "      ${B}${BOLD}▀╝    ▀╝   ▀╝  ▀▀▀╝ ▀  ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    else
        box_row "$M" "  ${C}${BOLD}FXTUNNEL${N} ${D}│${N} ${Y}${BOLD}SPARK TECH | SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${f_stat} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    local title_w=$((BOX_W - 26))
    local item_w=$((BOX_W - 36))
    local hint_w=24
    ((title_w < 16)) && title_w=16
    ((item_w < 18)) && item_w=18

    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf "%-${title_w}.${title_w}s" 'FXTUNNEL PANEL')${N}${D}$(printf "%${hint_w}.${hint_w}s" '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf "%-${item_w}.${item_w}s" 'Install Core')${N}${D}$(printf "%${hint_w}.${hint_w}s" 'CLI + PATH')${N}"
    box_row "$C" " ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}$(printf "%-${item_w}.${item_w}s" 'Start Tunnel')${N}${D}$(printf "%${hint_w}.${hint_w}s" 'Port/Token')${N}"
    box_row "$C" " ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}$(printf "%-${item_w}.${item_w}s" 'Stop Tunnel')${N}${D}$(printf "%${hint_w}.${hint_w}s" 'Remove Svc')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf "%-${item_w}.${item_w}s" 'Check Status')${N}${D}$(printf "%${hint_w}.${hint_w}s" 'systemd')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf "%-${item_w}.${item_w}s" 'Exit Panel')${N}${D}$(printf "%${hint_w}.${hint_w}s" 'Close')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

install_fxtunnel() {
    run_step 1 2 "Downloading & installing fxTunnel" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        command -v curl >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq curl)
        curl -fsSL https://fxtun.dev/install.sh | sh
    " || return 1

    run_step 2 2 "Configuring PATH in /root/.bashrc" bash -c "
        grep -q '/root/.local/bin' /root/.bashrc 2>/dev/null || echo 'export PATH=\$PATH:/root/.local/bin' >> /root/.bashrc
    " || return 1

    export PATH="$PATH:/root/.local/bin"
    echo -e "\n ${G}✓ fxTunnel installed successfully!${N}"
}

setup_fxtunnel_service() {
    local fx_bin port token
    if ! fx_bin=$(detect_fxtunnel_bin); then
        echo -e "\n ${R}✕ fxTunnel binary not found! Choose [1] first.${N}"
        return 1
    fi

    echo -ne "\n ${C}▸ ${W}Enter Port ${D}(e.g. 22 or 8080)${W}: ${C}"
    read -r port
    printf "${N}"
    port=$(ascii_clean "$port")

    echo -ne " ${C}▸ ${W}Enter Token: ${C}"
    read -r token
    printf "${N}"
    token=$(ascii_clean "$token")

    if [[ -z "$port" || -z "$token" ]]; then
        echo -e "\n ${R}✕ Port and Token cannot be empty!${N}"
        return 1
    fi

    cat <<EOF > "$SERVICE_FILE"
[Unit]
Description=SKA HOST - fxTunnel Tunnel
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
Environment="PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/root/.local/bin"
ExecStart=${fx_bin} tcp ${port} -t ${token}
Restart=on-failure
RestartSec=10
TimeoutStartSec=30
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

    run_step 1 1 "Enabling & starting fxTunnel service" bash -c "
        systemctl daemon-reload &&
        systemctl restart skahost-fxtunnel.service &&
        systemctl enable skahost-fxtunnel.service
    " || return 1

    echo -e "\n ${G}✓ Tunnel configured & started on port ${W}${port}${G}!${N}"
}

stop_fxtunnel_service() {
    echo -ne "\n ${R}▸ ${W}Stop & remove fxTunnel systemd service? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    run_step 1 1 "Stopping & removing fxTunnel" bash -c "
        systemctl stop skahost-fxtunnel.service 2>/dev/null || true
        systemctl disable skahost-fxtunnel.service 2>/dev/null || true
        rm -f '${SERVICE_FILE}'
        systemctl daemon-reload
        pkill -f 'fxtunnel' 2>/dev/null || true
    " || return 1

    echo -e "\n ${G}✓ fxTunnel stopped & removed.${N}"
}

check_fxtunnel_status() {
    echo ""
    if [[ ! -f "$SERVICE_FILE" ]]; then
        echo -e " ${Y}▸ fxTunnel service is not configured yet.${N}"
        return 0
    fi
    systemctl --no-pager -l status skahost-fxtunnel.service | head -n 18
}

refresh_box_dims

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}FXTUNNEL${N}${C}]═[${D}SELECT 0-4${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1|01)
            install_fxtunnel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2|02)
            setup_fxtunnel_service
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3|03)
            stop_fxtunnel_service
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4|04)
            check_fxtunnel_status
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|00|q|Q|exit)
            echo -e "\n ${C}Bye bro 👋${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option!${N}"
            sleep 0.9
            ;;
    esac
done
