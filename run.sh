#!/usr/bin/env bash
# ==============================================================================
#  SPARK TECH | SKA — MASTER COMMAND CONTROL HUB (coding-ultra/Command-)
#  Unified Launcher for Panels, Wings, Themes, WebVPS, VMs, Windows & Tools
# ==============================================================================

BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || echo "")"
TMP_SCRIPT="/tmp/.spark_master_mod_$$.sh"
TMP_LOG="/tmp/.spark_master_hub_$$.log"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Auto-detect working UTF-8 locale so box borders never break
for _loc in "${LC_ALL:-}" "${LANG:-}" "C.UTF-8" "C.utf8" "en_US.UTF-8" "en_US.utf8"; do
    [[ -z "$_loc" ]] && continue
    if [[ $(LC_ALL="$_loc" bash -c 's="█"; echo ${#s}' 2>/dev/null) == "1" ]]; then
        export LC_ALL="$_loc"
        break
    fi
done
unset _loc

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

SYS_OS="Linux"
SYS_IP=""
SYS_RAM="N/A"
SYS_CPU="1"
BOX_W=68
INNER_W=66
HR=""
THIN=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

repeat_str() {
    local ch="$1" n="$2" out="" i
    for ((i=0; i<n; i++)); do out+="$ch"; done
    printf '%s' "$out"
}

refresh_box_dims() {
    local cols=""
    cols=$(tput cols 2>/dev/null || true)
    if [[ ! "$cols" =~ ^[0-9]+$ || "$cols" -lt 20 ]]; then
        cols=$(stty size 2>/dev/null | awk '{print $2}' || true)
    fi
    if [[ ! "$cols" =~ ^[0-9]+$ || "$cols" -lt 20 ]]; then
        cols="${COLUMNS:-72}"
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72

    BOX_W=$((cols - 4))
    ((BOX_W > 74)) && BOX_W=74
    ((BOX_W < 38)) && BOX_W=38
    INNER_W=$((BOX_W - 2))
    HR=$(repeat_str '═' "$BOX_W")
    THIN=$(repeat_str '─' "$INNER_W")
}

strip_ansi() {
    local esc=$'\033'
    printf '%b' "$1" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g"
}

visible_len() {
    local plain
    plain=$(strip_ansi "$1")
    printf '%s' "${#plain}"
}

box_row() {
    local col="$1" content="$2"
    local plain len pad
    len=$(visible_len "$content")
    if ((len > INNER_W)); then
        plain=$(strip_ansi "$content")
        plain="${plain:0:$((INNER_W - 1))}…"
        content="${W}${plain}${N}"
        len=${#plain}
    fi
    pad=$((INNER_W - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_center() {
    local col="$1" content="$2"
    local len lpad rpad
    len=$(visible_len "$content")
    if ((len >= INNER_W)); then
        box_row "$col" "$content"
        return
    fi
    lpad=$(( (INNER_W - len) / 2 ))
    rpad=$(( INNER_W - len - lpad ))
    printf " ${col}║${N} %*s%b%*s ${col}║${N}\n" "$lpad" "" "$content" "$rpad" ""
}

box_split() {
    local col="$1" left="$2" right="$3"
    local llen rlen gap
    llen=$(visible_len "$left")
    rlen=$(visible_len "$right")
    if ((llen + rlen + 1 <= INNER_W)); then
        gap=$((INNER_W - llen - rlen))
        printf " ${col}║${N} %b%*s%b ${col}║${N}\n" "$left" "$gap" "" "$right"
    else
        box_row "$col" "$left"
    fi
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

box_divider() {
    local col="${1:-$C}"
    printf " ${col}║${N} ${D}%s${N} ${col}║${N}\n" "$THIN"
}

check_deps() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ Installing curl...${N}"
        if command -v apk >/dev/null 2>&1; then
            apk add --no-cache curl || exit 1
        elif command -v apt-get >/dev/null 2>&1; then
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
        SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null || true)
        if [[ -z "$SYS_IP" ]] && command -v ip >/dev/null 2>&1; then
            SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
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

    if [[ -r /proc/meminfo ]]; then
        local tot avail used_t tot_g
        tot=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
        avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
        [[ -z "$avail" ]] && avail=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
        tot_g=$(( (tot + 524288) / 1048576 ))
        ((tot_g < 1)) && tot_g=1
        used_t=$(( (tot - avail) * 10 / 1048576 ))
        SYS_RAM="$((used_t / 10)).$((used_t % 10))G/${tot_g}G"
    fi

    SYS_CPU=$(nproc 2>/dev/null || echo 1)
}

type_text() {
    local text="$1" delay="${2:-0.015}" i
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

# ==========================================================
# HEADER & MENUS
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local role_badge
    if [[ "$EUID" -eq 0 ]]; then
        role_badge="${G}● ROOT${N}"
    else
        role_badge="${Y}▲ USER${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 48)); then
        box_center "$M" "${C}${BOLD}█▀▀ █▀█ ▄▀█ █▀█ █▄▀   ▀█▀ █▀▀ █▀▀ █ █   █   █▀▀ █▄▀ ▄▀█${N}"
        box_center "$M" "${V}${BOLD}▀▀█ █▀▀ █▀█ █▀▄ █▀▄    █  █▀▀ █   █▀█   █   ▀▀█ █▀▄ █▀█${N}"
        box_center "$M" "${B}${BOLD}▀▀▀ ▀   ▀ ▀ ▀ ▀ ▀ ▀    ▀  ▀▀▀ ▀▀▀ ▀ ▀   ▀   ▀▀▀ ▀ ▀ ▀ ▀${N}"
    else
        box_center "$M" "${C}${BOLD}SPARK TECH${N} ${D}|${N} ${Y}${BOLD}SKA HUB${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 60)); then
        box_center "$M" "${role_badge} ${D}|${N} ${W}${SYS_OS}${N} ${D}|${N} ${C}${SYS_RAM}${N} ${D}|${N} ${C}${SYS_CPU}c${N} ${D}|${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${role_badge} ${D}|${N} ${W}${SYS_OS}${N}" "${C}${SYS_RAM}${N}"
        box_split "$M" "${D}CPU:${N} ${C}${SYS_CPU} cores${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_main_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}MASTER COMMAND CONTROL HUB${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${M}${BOLD}[1]${N} ${M}▸${N} ${W}${BOLD}Panel Hub ▸${N}" "${C}Panel • Billing • Dash • VPS Panel${N}"
    box_divider "$C"
    box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Wings${N}" "${D}Pterodactyl Wings Daemon${N}"
    box_split "$C" " ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Theme & Extensions${N}" "${D}Blueprint, Themes & Addons${N}"
    box_split "$C" " ${B}${BOLD}[4]${N} ${B}▸${N} ${W}WebVPS Control Hub${N}" "${D}Proxmox, Convoy, Cockpit, cPanel, OS${N}"
    box_split "$C" " ${V}${BOLD}[5]${N} ${V}▸${N} ${W}VM & IDX Launcher${N}" "${D}RDX Tool, KVM, No-KVM & ALL SETUP${N}"
    box_split "$C" " ${Y}${BOLD}[6]${N} ${Y}▸${N} ${W}Windows${N}" "${D}Windows RDP / KVM Setup${N}"
    box_split "$C" " ${C}${BOLD}[7]${N} ${C}▸${N} ${W}Port Forwarding${N}" "${D}Tunnels, Reverse Proxy & Ports${N}"
    box_split "$C" " ${G}${BOLD}[8]${N} ${G}▸${N} ${W}24/7 Keep-Alive${N}" "${D}Auto Keep-Alive Scripts${N}"
    box_split "$C" " ${Y}${BOLD}[9]${N} ${Y}▸${N} ${W}Server Tools${N}" "${D}Utilities, Firewall & Optimizers${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${R}${BOLD}[0]${N} ${R}▸${N} ${D}Exit Master Hub${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

show_panel_submenu() {
    refresh_box_dims
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}PANEL HUB SUB-MENU${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_empty "$V"
    box_split "$V" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Panel${N}" "${D}Game & Server Control Panels${N}"
    box_split "$V" " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Billing${N}" "${D}Paymenter, FOSSBilling & Store${N}"
    box_split "$V" " ${M}${BOLD}[3]${N} ${M}▸${N} ${W}Dash${N}" "${D}Unified Client Dashboards${N}"
    box_split "$V" " ${Y}${BOLD}[4]${N} ${Y}▸${N} ${W}VPS Panel${N}" "${D}LXC / Incus / KVM VPS Panels${N}"
    box_empty "$V"
    box_divider "$V"
    box_split "$V" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${V}╚${HR}╝${N}\n"
}

# ==========================================================
# SMART MODULE LAUNCHER (Auto-tries run.sh / install.sh)
# ==========================================================
launch_module() {
    local name="$1"
    local folder="$2"
    shift 2
    local candidates=("$@")
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')

    # Local repo execution first (if run from cloned repo)
    if [[ -n "$SCRIPT_DIR" ]]; then
        local c
        for c in "${candidates[@]}"; do
            if [[ -f "${SCRIPT_DIR}/${folder}/${c}" ]]; then
                echo -e "\n ${G}✓${N} ${W}Launching local ${BOLD}${name}${N} ${D}(${folder}/${c})${N}\n"
                sleep 0.2
                bash "${SCRIPT_DIR}/${folder}/${c}"
                return $?
            fi
        done
    fi

    echo ""
    printf "\e[?25l"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"

    (
        local c url ts
        ts=$(date +%s)
        for c in "${candidates[@]}"; do
            url="${BASE_URL}/${folder}/${c}?t=${ts}"
            if curl -fsSL "$url" -o "$TMP_SCRIPT" 2>>"$TMP_LOG" && [[ -s "$TMP_SCRIPT" ]]; then
                exit 0
            fi
            rm -f "$TMP_SCRIPT"
        done
        exit 1
    ) &
    local pid=$!
    local idx=0
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${frames[$idx]} ${C}Fetching ${W}${BOLD}%s${N}${C}...${N}" "$name"
        idx=$(( (idx + 1) % ${#frames[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -ne 0 || ! -s "$TMP_SCRIPT" ]]; then
        printf "\r ${R}✕ Failed to fetch ${W}%s${R}!%-20s${N}\n" "$name" ""
        echo -e " ${D}  Checked: ${BASE_URL}/${folder}/{${candidates[*]}}${N}"
        [[ -s "$TMP_LOG" ]] && echo -e " ${D}  $(tail -n 1 "$TMP_LOG")${N}"
        echo ""
        read -rp " Press Enter to return to menu..."
        return 1
    fi

    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-15s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to menu..."
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}ready - Launching...%-15s${N}\n" "$name" ""
    sleep 0.25

    chmod +x "$TMP_SCRIPT"
    bash "$TMP_SCRIPT"
    rm -f "$TMP_SCRIPT"
}

# ==========================================================
# PANEL SUB-MENU LOOP
# ==========================================================
panel_submenu_loop() {
    while true; do
        show_header
        show_panel_submenu

        echo -e " ${V}╔═[${M}${BOLD}PANEL HUB${N}${V}]═[${D}SELECT 0-4${V}]${N}"
        echo -ne " ${V}╚═${M}❯ ${W}"
        read -r p_opt
        printf "${N}"

        case "$p_opt" in
            1) launch_module "Panel Hub" "panel" "run.sh" "install.sh" ;;
            2) launch_module "Billing Hub" "Bill" "run.sh" "install.sh" ;;
            3) launch_module "Dashboard Hub" "dash" "run.sh" "install.sh" ;;
            4) launch_module "VPS Panel Hub" "vpspanel" "run.sh" "install.sh" ;;
            0|b|B|back) return 0 ;;
            *)
                echo -e "\n ${R}✕ Invalid selection! Choose 0-4.${N}"
                sleep 0.8
                ;;
        esac
    done
}

exit_animation() {
    clear
    refresh_box_dims
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_center "$M" "${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_center "$M" "${C}MASTER COMMAND HUB ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Closing SPARK TECH | SKA Control Hub safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_deps

while true; do
    show_header
    show_main_menu

    echo -e " ${C}╔═[${M}${BOLD}MASTER HUB${N}${C}]═[${D}SELECT 0-9${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1) panel_submenu_loop ;;
        2) launch_module "Wings Installer" "wings" "run.sh" "install.sh" ;;
        3) launch_module "Theme & Extensions Hub" "theme-extension" "run.sh" "install.sh" ;;
        4) launch_module "WebVPS Control Hub" "webvps" "run.sh" "install.sh" ;;
        5) launch_module "VM & IDX Launcher" "Vm" "install.sh" "run.sh" ;;
        6) launch_module "Windows RDP / KVM" "windows" "install.sh" "run.sh" ;;
        7) launch_module "Port Forwarding Hub" "Port-forwarding" "run.sh" "install.sh" ;;
        8) launch_module "24/7 Keep-Alive Hub" "24-7" "run.sh" "install.sh" ;;
        9) launch_module "Server Tools Hub" "tool" "run.sh" "install.sh" ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-9.${N}"
            sleep 0.8
            ;;
    esac
done
