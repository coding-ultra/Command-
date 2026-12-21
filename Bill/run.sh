#!/usr/bin/env bash
# ==============================================================================
#  UNIFIED BILLING PANEL HUB (Paymenter • WHMCS)
#  Hub & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_SCRIPT="/tmp/.spark_bill_module_$$.sh"
TMP_LOG="/tmp/.spark_bill_hub_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"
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

BOX_W=75
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
THIN=$(printf '─%.0s' $(seq 1 71))

BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/Bill"
URL_PAYMENTER="${BASE_URL}/Paymenter/install.sh"
URL_WHMCS="${BASE_URL}/WHMC/install.sh"

SYS_OS=""
SYS_IP=""
SYS_RAM=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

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

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_row "$R" "${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}Please run this hub as root: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

check_deps() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ Installing curl...${N}"
        if command -v apt-get >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl || exit 1
        elif command -v dnf >/dev/null 2>&1; then
            dnf install -y -q curl || exit 1
        else
            echo -e " ${R}✕ curl is required.${N}\n"
            exit 1
        fi
    fi
}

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

type_text() {
    local text="$1"
    local delay="${2:-0.015}"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_empty "$C"
    box_row "$C" "             ${M}${BOLD}█▀▄╗ ▀█▀╗ █╗   █╗     █╗  █╗ █ █╗ █▀▄╗${N}"
    box_row "$C" "             ${V}${BOLD}█▀▄╝  █╔╝ █║   █║     █▀▀█║ █ █║ █▀▄║${N}"
    box_row "$C" "             ${B}${BOLD}▀▀▀╝  ▀╝  ▀▀▀╝ ▀▀▀╝   ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "      ${M}✦${N}  ${W}${BOLD}BILLING PANEL HUB${N}  ${C}|${N}  ${W}ALL-IN-ONE${N}  ${C}|${N}  ${Y}${BOLD}SPARK TECH | SKA${N}  ${M}✦${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Billing Panel Hub...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!       ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_row "$M" "             ${C}${BOLD}█▀▄╗ ▀█▀╗ █╗   █╗     █╗  █╗ █ █╗ █▀▄╗${N}"
    box_row "$M" "             ${V}${BOLD}█▀▄╝  █╔╝ █║   █║     █▀▀█║ █ █║ █▀▄║${N}"
    box_row "$M" "             ${B}${BOLD}▀▀▀╝  ▀╝  ▀▀▀╝ ▀▀▀╝   ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${G}● ONLINE${N} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'SELECT BILLING PANEL')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Paymenter Control Center')${N}${D}$(printf '%26.26s' 'Panel, SSL & Obsidian Theme')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'WHMCS Installer & Manager')${N}${D}$(printf '%26.26s' 'Nginx, PHP 8.4 & ionCube')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit Billing Hub')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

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
        read -rp " Press Enter to return to Billing Hub..."
        return 1
    fi

    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-20s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to Billing Hub..."
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}verified - Launching...%-18s${N}\n" "$name" ""
    sleep 0.3

    chmod +x "$TMP_SCRIPT"
    bash "$TMP_SCRIPT"
    rm -f "$TMP_SCRIPT"
}

exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_row "$M" "                           ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "         ${C}Thank you for using ${W}${BOLD}BILLING PANEL HUB ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Billing Panel Hub safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

check_root
check_deps
startup_animation

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}BILLING HUB${N}${C}]═[${D}SELECT 0-2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1) launch_module "Paymenter Control Center" "$URL_PAYMENTER" ;;
        2) launch_module "WHMCS Installer & Manager" "$URL_WHMCS" ;;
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
