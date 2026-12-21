#!/usr/bin/env bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_SCRIPT="/tmp/.spark_rdp_module_$$.sh"
TMP_LOG="/tmp/.spark_rdp_hub_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Neon Cyber Color Palette (SPARK TECH | SKA)
M="\e[95m"          # Neon Magenta
C="\e[96m"          # Electric Cyan
B="\e[94m"          # Neon Blue
G="\e[92m"          # Neon Green
Y="\e[93m"          # Bright Yellow
R="\e[91m"          # Bright Red
W="\e[97m"          # Pure White
D="\e[90m"          # Dim Gray
V="\e[38;5;141m"    # Neon Violet
BOLD="\e[1m"
N="\e[0m"

# Exact 75-char Inner Box Width
HR=$(printf '═%.0s' {1..75})
THIN=$(printf '─%.0s' {1..71})
LINE=$(printf '─%.0s' {1..75})

# Remote Module URLs (coding-ultra/Command-)
BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/Rdp"
URL_NOVNC="${BASE_URL}/novnc/novnc.sh"
URL_ONLY_RDP="${BASE_URL}/only-rdp/rdp.sh"

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo -e "\n ${R}✕ Please run this hub as root: ${W}sudo bash $0${N}\n"
        exit 1
    fi
}

# Dependency Check (curl)
check_deps() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ Installing curl...${N}"
        DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl || {
            echo -e " ${R}✕ Failed to install curl. Please install curl manually.${N}\n"
            exit 1
        }
    fi
}

# Live System & RDP/noVNC Telemetry
get_sys_info() {
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS="${NAME:-Linux} ${VERSION_ID:-}"
        SYS_OS=$(printf '%s' "$SYS_OS" | sed 's/GNU\/Linux //g' | xargs)
    else
        SYS_OS="Linux"
    fi

    if systemctl is-active --quiet xrdp 2>/dev/null; then
        SYS_XRDP_TXT="ONLINE"
        SYS_XRDP_COL="$G"
    else
        SYS_XRDP_TXT="STOPPED"
        SYS_XRDP_COL="$R"
    fi

    if systemctl is-active --quiet novnc 2>/dev/null; then
        SYS_NOVNC_TXT="ONLINE"
        SYS_NOVNC_COL="$G"
    else
        SYS_NOVNC_TXT="STOPPED"
        SYS_NOVNC_COL="$R"
    fi
}

# Typing Effect
type_text() {
    local text="$1"
    local delay="${2:-0.015}"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

# Startup Splash Animation (RDP HUB)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                      ${M}${BOLD}█▀█╗ █▀▄╗ █▀█╗${N}   ${W}${BOLD}█ █╗ █ █╗ █▀▄╗${N}                      ${C}║${N}"
        " ${C}║                      ${V}${BOLD}█▀▄╝ █ █║ █▀▀╝${N}   ${C}${BOLD}█▀█║ █ █║ █▀▄║${N}                      ${C}║${N}"
        " ${C}║                      ${B}${BOLD}▀ ▀╝ ▀▀╝  ▀╝  ${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀╝ ${N}                      ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║   ${M}✦${W}${BOLD}  UNIFIED RDP LAUNCHER  ${C}|${W}  noVNC & ONLY-RDP  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}    ${C}║${N}"
        " ${C}╚${HR}╝${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.05
    done

    echo ""
    local width=42
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar=""
        local ebar=""
        for ((i=0; i<filled; i++)); do fbar+="█"; done
        for ((i=0; i<empty; i++)); do ebar+="░"; done
        local sidx=$(( (p / 5) % ${#spin[@]} ))
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading RDP Hub...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!   ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live Telemetry
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║                      ${C}${BOLD}█▀█╗ █▀▄╗ █▀█╗${N}   ${W}${BOLD}█ █╗ █ █╗ █▀▄╗${N}                      ${M}║${N}"
    echo -e " ${M}║                      ${V}${BOLD}█▀▄╝ █ █║ █▀▀╝${N}   ${C}${BOLD}█▀█║ █ █║ █▀▄║${N}                      ${M}║${N}"
    echo -e " ${M}║                      ${B}${BOLD}▀ ▀╝ ▀▀╝  ▀╝  ${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀╝ ${N}                      ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_XRDP_COL}● xRDP: %-7.7s${N}   ${D}│${N}   ${SYS_NOVNC_COL}● noVNC: %-7.7s${N}   ${D}│${N}   ${D}OS: ${W}%-22.22s${N}  ${M}║${N}\n" "$SYS_XRDP_TXT" "$SYS_NOVNC_TXT" "$SYS_OS"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Hub Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "SELECT RDP MODULE TO LAUNCH" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "RDP + noVNC Control Panel" "XFCE, xRDP, VNC & Browser"
    printf " ${C}║${N}  ${V}${BOLD}[2]${N}  ${V}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Only RDP Manager (Auto OS)" "Ubuntu & Debian 11/12/13"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit RDP Hub" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Fetch, Sanitize, Syntax-Check & Launch Module
launch_module() {
    local name="$1"
    local url="$2"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')

    echo ""
    printf "\e[?25l"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"

    curl -fsSL "${url}?t=$(date +%s)" -o "$TMP_SCRIPT" 2>"$TMP_LOG" &
    local pid=$!
    local idx=0
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${frames[$idx]} ${C}Fetching latest ${W}${BOLD}%s${N}${C}...${N}" "$name"
        idx=$(( (idx + 1) % ${#frames[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -ne 0 || ! -s "$TMP_SCRIPT" ]]; then
        printf "\r ${R}✕ Failed to fetch ${W}%s${R}!%-25s${N}\n" "$name" ""
        [[ -s "$TMP_LOG" ]] && echo -e " ${D}  $(tail -n 1 "$TMP_LOG")${N}"
        echo ""
        read -rp " Press Enter to return to RDP Hub..."
        return 1
    fi

    # Strip Windows CRLF if present & verify bash syntax
    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-20s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to RDP Hub..."
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}verified — Launching...%-18s${N}\n" "$name" ""
    sleep 0.35

    chmod +x "$TMP_SCRIPT"
    bash "$TMP_SCRIPT"
    rm -f "$TMP_SCRIPT"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║              ${C}Thank you for using ${W}${BOLD}RDP HUB ${M}|${W} SPARK TECH | SKA${N}               ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down RDP Hub safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Initialize
check_root
check_deps
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}RDP HUB${N}${C}]═[${D}SELECT 0-2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            launch_module "RDP + noVNC Control Panel" "$URL_NOVNC"
            ;;
        2)
            launch_module "Only RDP Manager (Auto OS)" "$URL_ONLY_RDP"
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-2.${N}"
            sleep 0.9
            ;;
    esac
done
