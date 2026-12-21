#!/usr/bin/env bash
# ==============================================================================
#  NOVA STUDIO — UNIFIED VPS PANEL HUB (APanel • DPanel • Mpanel • vPanel Pro)
#  Main Credit (Panel Author) : NOVA STUDIO
#  Hub & Neon Cyber UI        : SPARK TECH | SKA
# ==============================================================================

TMP_SCRIPT="/tmp/.spark_vpspanel_module_$$.sh"
TMP_LOG="/tmp/.spark_vpspanel_hub_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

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

BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/vpspanel"
URL_APANEL="${BASE_URL}/Apanel/install.sh"
URL_DPANEL="${BASE_URL}/Dpanel/install.sh"
URL_MPANEL="${BASE_URL}/Mpanel/install.sh"
URL_VPANEL="${BASE_URL}/VPanel/install.sh"

SYS_OS=""
SYS_IP=""
SYS_RAM=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

strip_ansi() {
    printf '%b' "$1" | sed -E 's/\x1B\[[0-9;]*[mK]//g'
}

# Print a single exact-width box row (pads plain text width to BOX_W - 2)
box_row() {
    local col="$1"
    local content="$2"
    local plain len pad
    plain=$(strip_ansi "$content")
    len=${#plain}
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
        box_row "$R" "${R}${BOLD}✕ ACCESS DENIED${N} ${D}│${N} ${W}Run as root: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

check_deps() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ Installing curl...${N}"
        if command -v apt-get >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl || {
                echo -e " ${R}✕ Failed to install curl.${N}\n"
                exit 1
            }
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
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(ascii_clean "${NAME:-Linux} ${VERSION_ID:-}")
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
    box_row "$C" "       ${M}${BOLD}█▄ █╗ █▀█╗ █ █╗ ▄▀█╗${N}   ${W}${BOLD}█▀▀╗ ▀█▀╗ █ █╗ █▀▄╗ █╗ █▀█╗${N}"
    box_row "$C" "       ${V}${BOLD}█ ▀█║ █ █║ █ █║ █▀█║${N}   ${C}${BOLD}▀▀█║  █╔╝ █ █║ █ █║ █║ █ █║${N}"
    box_row "$C" "       ${B}${BOLD}▀  ▀╝ ▀▀▀╝ ▀▄▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀▀▀╝  ▀╝  ▀▀▀╝ ▀▀╝  ▀╝ ▀▀▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "   ${M}✦${N} ${W}${BOLD}VPS PANEL HUB${N} ${C}|${N} ${W}BY NOVA STUDIO${N} ${C}|${N} ${W}UI: SPARK TECH | SKA${N} ${M}✦${N}"
    echo -e " ${C}╚${HR}╝${N}"
    echo ""

    local width=42
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar="" ebar=""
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

show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_row "$M" "       ${C}${BOLD}█▄ █╗ █▀█╗ █ █╗ ▄▀█╗${N}   ${W}${BOLD}█▀▀╗ ▀█▀╗ █ █╗ █▀▄╗ █╗ █▀█╗${N}"
    box_row "$M" "       ${V}${BOLD}█ ▀█║ █ █║ █ █║ █▀█║${N}   ${C}${BOLD}▀▀█║  █╔╝ █ █║ █ █║ █║ █ █║${N}"
    box_row "$M" "       ${B}${BOLD}▀  ▀╝ ▀▀▀╝ ▀▄▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀▀▀╝  ▀╝  ▀▀▀╝ ▀▀╝  ▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${G}● ONLINE${N} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    box_row "$M" "${Y}★${N} ${D}MAIN CREDIT:${N} ${Y}${BOLD}NOVA STUDIO${N}      ${D}│${N}      ${D}HUB UI:${N} ${C}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}NOVA STUDIO VPS PANEL HUB${N}                  ${D}[ SELECT PANEL ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" "${G}${BOLD}[1]${N}  ${G}▸${N} ${W}APanel Auto Installer${N}            ${D}Clone & Launch install.sh${N}"
    box_row "$C" "${C}${BOLD}[2]${N}  ${C}▸${N} ${W}DPanel Manager${N}                   ${D}Full Lifecycle Control${N}"
    box_row "$C" "${V}${BOLD}[3]${N}  ${V}▸${N} ${W}Mpanel Auto Installer${N}            ${D}Clone & Launch menu.sh${N}"
    box_row "$C" "${B}${BOLD}[4]${N}  ${B}▸${N} ${W}vPanel Pro Auto Installer${N}        ${D}Clone & Launch install.sh${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" "${Y}${BOLD}[C]${N}  ${Y}▸${N} ${W}Credits & Project Info${N}           ${D}NOVA STUDIO & SPARK TECH${N}"
    box_row "$C" "${D}${BOLD}[0]${N}  ${D}▸${N} ${D}Exit NOVA STUDIO Hub${N}             ${D}Close Session${N}"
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
        read -rp " Press Enter to return to NOVA STUDIO Hub..."
        return 1
    fi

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

show_credits() {
    clear
    echo ""
    echo -e " ${Y}╔${HR}╗${N}"
    box_row "$Y" "${M}◈${N}  ${W}${BOLD}PROJECT ATTRIBUTION & CREDITS${N}              ${D}[ NOVA STUDIO ]${N}"
    echo -e " ${Y}╠${HR}╣${N}"
    box_empty "$Y"
    box_row "$Y" "${Y}▸${N} ${D}Main Credit :${N} ${Y}${BOLD}NOVA STUDIO${N} ${D}(APanel/DPanel/Mpanel/vPanel)${N}"
    box_row "$Y" "${C}▸${N} ${D}Hub UI      :${N} ${C}${BOLD}SPARK TECH | SKA${N}"
    box_row "$Y" "${G}▸${N} ${D}Repository  :${N} ${W}https://github.com/coding-ultra/Command-${N}"
    box_empty "$Y"
    echo -e " ${Y}╚${HR}╝${N}\n"
    read -rp " Press Enter to return to NOVA STUDIO Hub..."
}

exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_row "$M" "                      ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "     ${C}Thank you for using ${W}${BOLD}NOVA STUDIO HUB${N} ${M}|${N} ${W}SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down NOVA STUDIO Hub safely..." 0.018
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
