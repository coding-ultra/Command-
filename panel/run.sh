#!/usr/bin/env bash
# ==============================================================================
#  UNIFIED GAME PANEL HUB (Pterodactyl • Reviactyl • Jexactyl • PufferPanel)
#  Hub & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_SCRIPT="/tmp/.spark_panel_module_$$.sh"
TMP_LOG="/tmp/.spark_panel_hub_$$.log"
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
BOX_W=75
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
THIN=$(printf '─%.0s' $(seq 1 71))

# Remote Module URLs (coding-ultra/Command-/panel)
BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/panel"
URL_PTERO="${BASE_URL}/ptero/install.sh"
URL_REVIACTYL="${BASE_URL}/reviactyl/install.sh"
URL_JEXACTYL="${BASE_URL}/Jexactyl/install.sh"
URL_PUFFER="${BASE_URL}/Pufferpanel/install.sh"

# Cached Telemetry
SYS_OS=""
SYS_IP=""
SYS_RAM=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Exact UTF-8 visual width box row (zero border drift)
box_row() {
    local col="$1"
    local content="$2"
    local plain len pad
    plain=$(printf '%b' "$content" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
    len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m)
    len=${len// /}
    pad=$((BOX_W - 2 - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_row "$R" "${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}Please run this hub as root: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

# Dependency Check (curl)
check_deps() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ Installing curl...${N}"
        if command -v apt-get >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl || {
                echo -e " ${R}✕ Failed to install curl. Please install curl manually.${N}\n"
                exit 1
            }
        elif command -v dnf >/dev/null 2>&1; then
            dnf install -y -q curl || exit 1
        else
            echo -e " ${R}✕ curl is required. Please install curl manually.${N}\n"
            exit 1
        fi
    fi
}

# Live System Telemetry
get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-Offline}")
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

# Typing Effect
type_text() {
    local text="$1"
    local delay="${2:-0.015}"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

# Startup Splash Animation (PANEL HUB — Exact 75-char inner box)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_empty "$C"
    box_row "$C" "               ${M}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}   ${W}${BOLD}█ █╗ █ █╗ █▀▄╗${N}"
    box_row "$C" "               ${V}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╝ █║  ${N}   ${C}${BOLD}█▀█║ █ █║ █▀▄║${N}"
    box_row "$C" "               ${B}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "      ${M}✦${N}  ${W}${BOLD}GAME PANEL HUB${N}  ${C}|${N}  ${W}ALL-IN-ONE${N}  ${C}|${N}  ${Y}${BOLD}SPARK TECH | SKA${N}  ${M}✦${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    local width=42
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar="" ebar=""
        for ((i=0; i<filled; i++)); do fbar+="█"; done
        for ((i=0; i<empty; i++)); do ebar+="░"; done
        local sidx=$(( (p / 5) % ${#spin[@]} ))
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Game Panel Hub...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!         ${N}\n" "$(printf '█%.0s' {1..42})"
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
    box_row "$M" "               ${C}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}   ${W}${BOLD}█ █╗ █ █╗ █▀▄╗${N}"
    box_row "$M" "               ${V}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╝ █║  ${N}   ${C}${BOLD}█▀█║ █ █║ █▀▄║${N}"
    box_row "$M" "               ${B}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${G}● ONLINE${N} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Hub Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'SELECT GAME PANEL')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Pterodactyl Panel')${N}${D}$(printf '%26.26s' 'Official Panel (ptero)')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'Reviactyl Panel')${N}${D}$(printf '%26.26s' 'Modern Fork (reviactyl)')${N}"
    box_row "$C" " ${V}${BOLD}[3]${N}  ${V}▸${N} ${W}$(printf '%-34.34s' 'Jexactyl Panel')${N}${D}$(printf '%26.26s' 'Billing & Store (v11.0)')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'PufferPanel')${N}${D}$(printf '%26.26s' 'Lightweight DEB / RPM')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit Panel Hub')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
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
        read -rp " Press Enter to return to Panel Hub..."
        return 1
    fi

    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-20s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to Panel Hub..."
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}verified - Launching...%-18s${N}\n" "$name" ""
    sleep 0.3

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
    box_row "$M" "                           ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "          ${C}Thank you for using ${W}${BOLD}GAME PANEL HUB ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Game Panel Hub safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}PANEL HUB${N}${C}]═[${D}SELECT 0-4${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1) launch_module "Pterodactyl Panel" "$URL_PTERO" ;;
        2) launch_module "Reviactyl Panel" "$URL_REVIACTYL" ;;
        3) launch_module "Jexactyl Panel" "$URL_JEXACTYL" ;;
        4) launch_module "PufferPanel" "$URL_PUFFER" ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-4.${N}"
            sleep 0.9
            ;;
    esac
done
