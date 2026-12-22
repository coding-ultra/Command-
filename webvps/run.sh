#!/usr/bin/env bash
# ==============================================================================
#  UNIFIED WEBVPS HUB (Main Panels + OS & Cloud OS Sub-Menu)
#  Hub & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_SCRIPT="/tmp/.spark_webvps_module_$$.sh"
TMP_LOG="/tmp/.spark_webvps_hub_$$.log"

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

BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/webvps"

SYS_OS=""
SYS_IP=""
SYS_RAM=""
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
    local cols
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-72}")
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72
    BOX_W=$((cols - 4))
    ((BOX_W > 75)) && BOX_W=75
    ((BOX_W < 34)) && BOX_W=34
    INNER_W=$((BOX_W - 2))
    HR=$(repeat_str '═' "$BOX_W")
    THIN=$(repeat_str '─' "$INNER_W")
}

visible_len() {
    local esc=$'\033'
    local plain len
    plain=$(printf '%b' "$1" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g")
    len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m 2>/dev/null)
    len=${len// /}
    [[ "$len" =~ ^[0-9]+$ ]] || len=${#plain}
    printf '%s' "$len"
}

box_row() {
    local col="$1" content="$2"
    local esc=$'\033' plain len pad
    len=$(visible_len "$content")
    if ((len > INNER_W)); then
        plain=$(printf '%b' "$content" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g")
        plain="${plain:0:$((INNER_W - 1))}…"
        content="${W}${plain}${N}"
        len=$(visible_len "$content")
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

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        refresh_box_dims
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_center "$R" "${R}${BOLD}✕ ROOT REQUIRED${N} ${D}│${N} ${W}Run: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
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
        SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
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
    else
        SYS_RAM="N/A"
    fi
}

# ==========================================================
# LIVE STATUS INDICATORS
# ==========================================================
docker_status_badge() {
    if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
        printf '%s' "${G}● DOCKER READY${N}"
    else
        printf '%s' "${Y}○ DOCKER OFF${N}"
    fi
}

container_dot() {
    local cname="$1"
    if command -v docker >/dev/null 2>&1; then
        if docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$cname"; then
            printf '%s' "${G}●${N}"
            return
        elif docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$cname"; then
            printf '%s' "${Y}●${N}"
            return
        fi
    fi
    printf '%s' "${D}○${N}"
}

proxmox_dot() {
    if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet pveproxy 2>/dev/null; then
        printf '%s' "${G}●${N}"
    elif command -v pveversion >/dev/null 2>&1 || [[ -d /etc/pve ]]; then
        printf '%s' "${Y}●${N}"
    else
        printf '%s' "${D}○${N}"
    fi
}

convoy_dot() {
    if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' 2>/dev/null | grep -qi "convoy"; then
        printf '%s' "${G}●${N}"
    elif [[ -d /var/www/convoy ]] || { command -v docker >/dev/null 2>&1 && docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qi "convoy"; }; then
        printf '%s' "${Y}●${N}"
    else
        printf '%s' "${D}○${N}"
    fi
}

cockpit_dot() {
    if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet cockpit.socket 2>/dev/null; then
        printf '%s' "${G}●${N}"
    elif command -v cockpit-bridge >/dev/null 2>&1 || [[ -d /etc/cockpit ]]; then
        printf '%s' "${Y}●${N}"
    else
        printf '%s' "${D}○${N}"
    fi
}

cpanel_dot() {
    if { command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet cpanel 2>/dev/null; } || pgrep -f "cpsrvd" >/dev/null 2>&1; then
        printf '%s' "${G}●${N}"
    elif [[ -d /usr/local/cpanel ]]; then
        printf '%s' "${Y}●${N}"
    else
        printf '%s' "${D}○${N}"
    fi
}

casaos_dot() {
    if command -v systemctl >/dev/null 2>&1 && { systemctl is-active --quiet casaos-gateway.service 2>/dev/null || systemctl is-active --quiet casaos.service 2>/dev/null; }; then
        printf '%s' "${G}●${N}"
    elif command -v casaos >/dev/null 2>&1 || [[ -d /etc/casaos ]]; then
        printf '%s' "${Y}●${N}"
    else
        printf '%s' "${D}○${N}"
    fi
}

type_text() {
    local text="$1"
    local delay="${2:-0.015}"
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
    local doc_stat
    doc_stat=$(docker_status_badge)

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_center "$M" "${C}${BOLD}█   █ █▀▀ █▀▄ █ █ █▀█ █▀▀${N}"
    box_center "$M" "${V}${BOLD}█ █ █ █▀▀ █▀▄ ▀▄▀ █▀▀ ▀▀█${N}"
    box_center "$M" "${B}${BOLD}▀▄▀▄▀ ▀▀▀ ▀▀   ▀  ▀   ▀▀▀${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 58)); then
        box_center "$M" "${doc_stat} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${doc_stat}" "${W}${SYS_OS}${N}"
        box_split "$M" "${D}RAM:${N} ${C}${SYS_RAM}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_main_menu() {
    refresh_box_dims
    local d_pve d_cnv d_ckp d_cpn d_sng
    d_pve=$(proxmox_dot)
    d_cnv=$(convoy_dot)
    d_ckp=$(cockpit_dot)
    d_cpn=$(cpanel_dot)
    d_sng=$(container_dot "shellngn")

    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}WEBVPS MAIN CONTROL HUB${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${d_pve} ${W}Proxmox VE${N}" "${D}KVM & LXC Hypervisor Node${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${d_cnv} ${W}Convoy Panel${N}" "${D}KVM VPS Management Panel${N}"
    box_split "$C" " ${B}${BOLD}[3]${N} ${d_ckp} ${W}Cockpit + KVM${N}" "${D}Web Console + Virtualization (9090)${N}"
    box_split "$C" " ${Y}${BOLD}[4]${N} ${d_cpn} ${W}cPanel / WHM${N}" "${D}Web Hosting Control Panel (2087)${N}"
    box_split "$C" " ${V}${BOLD}[5]${N} ${d_sng} ${W}ShellNGN Pro${N}" "${D}Web SSH/SFTP/RDP Client (8080)${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${M}${BOLD}[6]${N} ${M}▸${N} ${W}${BOLD}OS & Cloud OS Menu${N}" "${C}macOS • CasaOS • Umbrel ▸${N}"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Exit WebVPS Hub${N}" "${G}●${D}=On ${Y}●${D}=Stop ${D}○=Off${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

show_os_submenu() {
    refresh_box_dims
    local d_mac d_cas d_umb
    d_mac=$(container_dot "macos")
    d_cas=$(casaos_dot)
    d_umb=$(container_dot "umbrel")

    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}OS & CLOUD OS SUB-MENU${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_empty "$V"
    box_split "$V" " ${C}${BOLD}[1]${N} ${d_mac} ${W}macOS (Docker)${N}" "${D}macOS 11–15 Web Viewer (8006)${N}"
    box_split "$V" " ${Y}${BOLD}[2]${N} ${d_cas} ${W}CasaOS${N}" "${D}Personal Cloud OS Panel (80)${N}"
    box_split "$V" " ${M}${BOLD}[3]${N} ${d_umb} ${W}Umbrel (umbrelOS)${N}" "${D}Self-Hosted App Cloud OS (80)${N}"
    box_empty "$V"
    box_divider "$V"
    box_split "$V" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${G}●${D}=On ${Y}●${D}=Stop ${D}○=Off${N}"
    echo -e " ${V}╚${HR}╝${N}\n"
}

# ==========================================================
# MODULE LAUNCHER
# ==========================================================
launch_module() {
    local name="$1"
    local url="$2"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')

    echo ""
    printf "\e[?25l"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"

    (
        curl -fsSL "${url}?t=$(date +%s)" -o "$TMP_SCRIPT" 2>>"$TMP_LOG" && [[ -s "$TMP_SCRIPT" ]]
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

os_submenu_loop() {
    while true; do
        show_header
        show_os_submenu

        echo -e " ${V}╔═[${M}${BOLD}OS SUB-MENU${N}${V}]═[${D}SELECT 0-3${V}]${N}"
        echo -ne " ${V}╚═${M}❯ ${W}"
        read -r os_opt
        printf "${N}"

        case "$os_opt" in
            1)
                launch_module "macOS Docker Control Center" "${BASE_URL}/Macos/install.sh"
                ;;
            2)
                launch_module "CasaOS Control Center" "${BASE_URL}/CASAOS/install.sh"
                ;;
            3)
                launch_module "Umbrel Control Center" "${BASE_URL}/UMBREL/install.sh"
                ;;
            0|b|B|back)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid selection! Please choose 0-3.${N}"
                sleep 0.9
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
    box_center "$M" "${C}WEBVPS CONTROL HUB ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down WebVPS Hub safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_root
check_deps

while true; do
    show_header
    show_main_menu

    echo -e " ${C}╔═[${M}${BOLD}WEBVPS HUB${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            launch_module "Proxmox VE Installer" "${BASE_URL}/proxmox/install.sh"
            ;;
        2)
            launch_module "Convoy Panel Installer" "${BASE_URL}/convey/install.sh"
            ;;
        3)
            launch_module "Cockpit + KVM Control Center" "${BASE_URL}/Cockpit/install.sh"
            ;;
        4)
            launch_module "cPanel / WHM Control Center" "${BASE_URL}/Cpanel/install.sh"
            ;;
        5)
            launch_module "ShellNGN Pro Control Center" "${BASE_URL}/ShellNGN/install.sh"
            ;;
        6)
            os_submenu_loop
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
