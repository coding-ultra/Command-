#!/usr/bin/env bash
# ==============================================================================
#  NOVA STUDIO — UNIFIED VPS PANEL HUB (APanel • DPanel • Mpanel • vPanel Pro)
#  Main Credit (Panel Author) : NOVA STUDIO
#  Hub & Neon Cyber UI        : SPARK TECH | SKA
# ==============================================================================

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_SCRIPT="/tmp/.spark_vpspanel_module_$$.sh"
TMP_LOG="/tmp/.spark_vpspanel_hub_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Neon Cyber Color Palette (NOVA STUDIO | SPARK TECH | SKA)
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

# Remote Module URLs (coding-ultra/Command-/vpspanel)
BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel"
URL_APANEL="${BASE_URL}/Apanel/install.sh"
URL_DPANEL="${BASE_URL}/Dpanel/install.sh"
URL_MPANEL="${BASE_URL}/Mpanel/install.sh"
URL_VPANEL="${BASE_URL}/VPanel/install.sh"

# Cached Telemetry
SYS_OS=""
SYS_IP=""
SYS_HOST=""
SYS_RAM=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        printf " ${R}║${N}  ${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}%-51.51s${N}  ${R}║${N}\n" "Please run this hub as root: sudo bash $0"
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
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(ascii_clean "$(printf '%s' "${NAME:-Linux} ${VERSION_ID:-}" | sed 's/GNU\/Linux //g' | xargs)")
    else
        SYS_OS="Linux"
    fi

    SYS_HOST=$(ascii_clean "$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo 'server')")
    SYS_RAM=$(ascii_clean "$(free -h 2>/dev/null | awk '/^Mem:/ {print $3"/"$2}')")
    [[ -z "$SYS_RAM" ]] && SYS_RAM="N/A"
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

# Startup Splash Animation (NOVA STUDIO Logo Banner — Exact 75-char inner width)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local pad75
    pad75=$(printf '%75s' '')
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║${pad75}║${N}"
        " ${C}║        ${M}${BOLD}█▄ █╗ █▀█╗ █ █╗ ▄▀█╗${N}   ${W}${BOLD}█▀▀╗ ▀█▀╗ █ █╗ █▀▄╗ █╗ █▀█╗${N}                ${C}║${N}"
        " ${C}║        ${V}${BOLD}█ ▀█║ █ █║ █ █║ █▀█║${N}   ${C}${BOLD}▀▀█║  █╔╝ █ █║ █ █║ █║ █ █║${N}                ${C}║${N}"
        " ${C}║        ${B}${BOLD}▀  ▀╝ ▀▀▀╝ ▀▄▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀▀▀╝  ▀╝  ▀▀▀╝ ▀▀╝  ▀╝ ▀▀▀╝${N}                ${C}║${N}"
        " ${C}║${pad75}║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║     ${M}✦${W}${BOLD}  VPS PANEL HUB  ${C}|${W}  BY NOVA STUDIO  ${C}|${W}  UI: SPARK TECH | SKA  ${M}✦${N}     ${C}║${N}"
        " ${C}╚${HR}╝${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.045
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading NOVA STUDIO Hub...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}NOVA STUDIO | SPARK TECH | SKA!${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live Telemetry + Credits (Exact 75-char inner width)
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║        ${C}${BOLD}█▄ █╗ █▀█╗ █ █╗ ▄▀█╗${N}   ${W}${BOLD}█▀▀╗ ▀█▀╗ █ █╗ █▀▄╗ █╗ █▀█╗${N}                ${M}║${N}"
    echo -e " ${M}║        ${V}${BOLD}█ ▀█║ █ █║ █ █║ █▀█║${N}   ${C}${BOLD}▀▀█║  █╔╝ █ █║ █ █║ █║ █ █║${N}                ${M}║${N}"
    echo -e " ${M}║        ${B}${BOLD}▀  ▀╝ ▀▀▀╝ ▀▄▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀▀▀╝  ▀╝  ▀▀▀╝ ▀▀╝  ▀╝ ▀▀▀╝${N}                ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}● ONLINE${N}  ${D}│${N} ${D}OS: ${W}%-16.16s${N} ${D}│${N} ${D}RAM: ${C}%-13.13s${N} ${D}│${N} ${D}IP: ${C}%-15.15s${N}  ${M}║${N}\n" "$SYS_OS" "$SYS_RAM" "$SYS_IP"
    echo -e " ${M}║  ${Y}★ ${D}MAIN CREDIT: ${Y}${BOLD}NOVA STUDIO${N}         ${D}│${N}         ${D}HUB UI: ${C}${BOLD}SPARK TECH | SKA${N}    ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Hub Menu (Exact 75-char inner width)
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "NOVA STUDIO VPS PANEL HUB" "[ SELECT PANEL ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "APanel Auto Installer" "Clone & Launch install.sh"
    printf " ${C}║${N}  ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "DPanel Manager" "Full Lifecycle Control"
    printf " ${C}║${N}  ${V}${BOLD}[3]${N}  ${V}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Mpanel Auto Installer" "Clone & Launch menu.sh"
    printf " ${C}║${N}  ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "vPanel Pro Auto Installer" "Clone & Launch install.sh"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${Y}${BOLD}[C]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Credits & Project Info" "NOVA STUDIO & SPARK TECH"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Exit NOVA STUDIO Hub" "Close Session"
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
        read -rp " Press Enter to return to NOVA STUDIO Hub..."
        return 1
    fi

    # Strip Windows CRLF if present & verify bash syntax
    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-20s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to NOVA STUDIO Hub..."
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}verified - Launching...%-18s${N}\n" "$name" ""
    sleep 0.3

    chmod +x "$TMP_SCRIPT"
    bash "$TMP_SCRIPT"
    rm -f "$TMP_SCRIPT"
}

# Credits Page (Exact 75-char inner width)
show_credits() {
    clear
    echo ""
    echo -e " ${Y}╔${HR}╗${N}"
    printf " ${Y}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${Y}║${N}\n" "PROJECT ATTRIBUTION & CREDITS" "[ NOVA STUDIO ]"
    echo -e " ${Y}╠${HR}╣${N}"
    box_empty "$Y"
    printf " ${Y}║${N}  ${Y}▸${N} ${D}%-14.14s :${N} ${Y}${BOLD}%-52.52s${N}  ${Y}║${N}\n" "Main Credit" "NOVA STUDIO (Author of APanel/DPanel/Mpanel/vPanel)"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}${BOLD}%-52.52s${N}  ${Y}║${N}\n" "Hub UI Credit" "SPARK TECH | SKA (Unified Hub & Neon Cyber UI)"
    printf " ${Y}║${N}  ${G}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${Y}║${N}\n" "Repository" "https://github.com/coding-ultra/Command-"
    box_empty "$Y"
    echo -e " ${Y}╚${HR}╝${N}\n"
    read -rp " Press Enter to return to NOVA STUDIO Hub..."
}

# Exit Animation (Exact 75-char inner width)
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║     ${C}Thank you for using ${W}${BOLD}NOVA STUDIO HUB ${M}|${W} UI: SPARK TECH | SKA${N}             ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down NOVA STUDIO Hub safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}NOVA STUDIO${N}${C}]═[${D}SELECT 0-4 / C${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1) launch_module "APanel Auto Installer" "$URL_APANEL" ;;
        2) launch_module "DPanel Manager" "$URL_DPANEL" ;;
        3) launch_module "Mpanel Auto Installer" "$URL_MPANEL" ;;
        4) launch_module "vPanel Pro Auto Installer" "$URL_VPANEL" ;;
        c|C) show_credits ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-4 or C.${N}"
            sleep 0.9
            ;;
    esac
done
