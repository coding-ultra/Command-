#!/usr/bin/env bash
# ==============================================================================
#  PLAYIT.GG AUTO INSTALLER & MANAGER — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_playit_$$.log"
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

BOX_W=75
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
THIN=$(printf '─%.0s' $(seq 1 71))

SYS_OS=""
SYS_RAM=""
SYS_IP=""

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
    get_sys_info
    local p_stat
    if systemctl is-active --quiet playit 2>/dev/null; then
        p_stat="${G}● RUNNING${N}"
    elif command -v playit >/dev/null 2>&1; then
        p_stat="${Y}● INSTALLED${N}"
    else
        p_stat="${R}○ NOT INSTALLED${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_row "$M" "           ${C}${BOLD}█▀█╗ █╗     ▄▀█╗ █ █╗ ▀█▀╗ ▀█▀╗   █▀▀╗ █▀▀╗${N}"
    box_row "$M" "           ${V}${BOLD}█▀▀╝ █║     █▀█║ ▀█╔╝  █╔╝  █╔╝   █ ▀█╗ █ ▀█╗${N}"
    box_row "$M" "           ${B}${BOLD}▀╝   ▀▀▀╝   ▀ ▀╝  ▀╝   ▀╝   ▀╝    ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${p_stat} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'PLAYIT.GG CONTROL PANEL')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install & Configure Playit.GG')${N}${D}$(printf '%26.26s' 'APT Repo + Setup')${N}"
    box_row "$C" " ${B}${BOLD}[2]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Run / Check Status')${N}${D}$(printf '%26.26s' 'systemctl + playit')${N}"
    box_row "$C" " ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall Playit.GG')${N}${D}$(printf '%26.26s' 'Purge Package & Repo')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit Playit Panel')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

install_playit() {
    run_step 1 3 "Updating OS & dependencies" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -y &&
        apt-get install -y curl gpg ca-certificates
    " || return 1

    run_step 2 3 "Adding Playit.GG APT repository" bash -c "
        mkdir -p /etc/apt/trusted.gpg.d &&
        curl -fsSL https://playit-cloud.github.io/ppa/key.gpg | gpg --dearmor --yes -o /etc/apt/trusted.gpg.d/playit.gpg &&
        echo 'deb [signed-by=/etc/apt/trusted.gpg.d/playit.gpg] https://playit-cloud.github.io/ppa/data ./' > /etc/apt/sources.list.d/playit-cloud.list &&
        apt-get update -y
    " || return 1

    run_step 3 3 "Installing & enabling playit" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        apt-get install -y playit &&
        systemctl enable --now playit >/dev/null 2>&1 || true
    " || return 1

    echo -e "\n ${C}▸${N} ${W}Launching interactive ${BOLD}playit setup${N}${W}...${N}\n"
    playit setup || true
    echo -e "\n ${G}✓ Playit.GG installation complete!${N}"
}

check_playit_status() {
    echo ""
    if ! command -v playit >/dev/null 2>&1; then
        echo -e " ${R}✕ Playit is not installed! Choose [1] first.${N}"
        return 1
    fi
    systemctl --no-pager -l status playit 2>/dev/null | head -n 12 || true
    echo -e "\n ${C}▸${N} ${D}Press Ctrl+C to return to menu.${N}\n"
    trap 'echo ""' INT
    playit || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

uninstall_playit() {
    echo -ne "\n ${R}▸ ${W}Remove Playit.GG package & APT repo? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    run_step 1 1 "Stopping & purging Playit.GG" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        systemctl stop playit 2>/dev/null || true
        systemctl disable playit 2>/dev/null || true
        apt-get purge -y playit 2>/dev/null || true
        rm -f /etc/apt/sources.list.d/playit-cloud.list /etc/apt/trusted.gpg.d/playit.gpg
        apt-get autoremove -y --purge >/dev/null 2>&1 || true
    " || return 1

    echo -e " ${G}✓ Playit.GG uninstalled successfully!${N}"
}

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}PLAYIT.GG${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1|a|A)
            install_playit
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2|b|B)
            check_playit_status
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            uninstall_playit
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|c|C|q|Q|exit)
            echo -e "\n ${C}Bye bro 👋${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option!${N}"
            sleep 0.9
            ;;
    esac
done
