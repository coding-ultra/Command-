#!/usr/bin/env bash
# ==============================================================================
#  SPARK TECH | SKA — MASTER COMMAND CONTROL HUB (coding-ultra/Command-)
#  Flagship 2-Column Neon Cyber CLI Hub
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

# Auto-detect working UTF-8 locale so box borders never misalign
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
P="\e[38;5;213m"
A="\e[38;5;214m"
BOLD="\e[1m"
N="\e[0m"

SYS_OS="Linux"
SYS_IP=""
SYS_RAM="N/A"
SYS_DISK="N/A"
SYS_CPU="1"
SYS_UP="N/A"

BOX_W=76
INNER_W=74
LEFT_W=37
RIGHT_W=38
TWO_COL=1
HR=""
THIN=""
L_HR=""
R_HR=""
L_THIN=""
R_THIN=""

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
        cols="${COLUMNS:-80}"
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=80

    BOX_W=$((cols - 4))
    ((BOX_W > 79)) && BOX_W=79
    ((BOX_W < 38)) && BOX_W=38
    INNER_W=$((BOX_W - 2))

    # 2-column grid activates cleanly when BOX_W >= 63
    if ((BOX_W >= 63)); then
        TWO_COL=1
        # BOX_W = LEFT_W + 1 (center divider) + RIGHT_W
        LEFT_W=$(( (BOX_W - 1) / 2 ))
        RIGHT_W=$(( BOX_W - 1 - LEFT_W ))
        L_HR=$(repeat_str '═' "$LEFT_W")
        R_HR=$(repeat_str '═' "$RIGHT_W")
        L_THIN=$(repeat_str '─' "$LEFT_W")
        R_THIN=$(repeat_str '─' "$RIGHT_W")
    else
        TWO_COL=0
    fi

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

fit_cell() {
    local content="$1" max_w="$2"
    local plain len pad
    len=$(visible_len "$content")
    if ((len > max_w)); then
        plain=$(strip_ansi "$content")
        plain="${plain:0:$((max_w - 1))}…"
        content="${W}${plain}${N}"
        len=${#plain}
    fi
    pad=$((max_w - len))
    ((pad < 0)) && pad=0
    printf "%b%*s" "$content" "$pad" ""
}

box_row() {
    local col="$1" content="$2"
    local cell
    cell=$(fit_cell "$content" "$INNER_W")
    printf " ${col}║${N} %b ${col}║${N}\n" "$cell"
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

# 2-Column Grid Drawing Primitives
grid_top_join() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╠%s╦%s╣${N}\n" "$L_HR" "$R_HR"
    else
        printf " ${col}╠%s╣${N}\n" "$HR"
    fi
}

grid_mid_sep() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╟${D}%s${col}┼${D}%s${col}╢${N}\n" "$L_THIN" "$R_THIN"
    else
        box_divider "$col"
    fi
}

grid_bottom_join() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╠%s╩%s╣${N}\n" "$L_HR" "$R_HR"
    else
        printf " ${col}╠%s╣${N}\n" "$HR"
    fi
}

grid_bottom_end() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╚%s╩%s╝${N}\n" "$L_HR" "$R_HR"
    else
        printf " ${col}╚%s╝${N}\n" "$HR"
    fi
}

grid_pair() {
    local col="$1"
    local l_title="$2" l_sub="$3"
    local r_title="$4" r_sub="$5"

    if ((TWO_COL == 1)); then
        local lc1 rc1 lc2 rc2
        lc1=$(fit_cell "$l_title" $((LEFT_W - 2)))
        rc1=$(fit_cell "$r_title" $((RIGHT_W - 2)))
        lc2=$(fit_cell "$l_sub"   $((LEFT_W - 2)))
        rc2=$(fit_cell "$r_sub"   $((RIGHT_W - 2)))
        printf " ${col}║${N} %b ${col}│${N} %b ${col}║${N}\n" "$lc1" "$rc1"
        printf " ${col}║${N} %b ${col}│${N} %b ${col}║${N}\n" "$lc2" "$rc2"
    else
        box_split "$col" "$l_title" "$l_sub"
        box_split "$col" "$r_title" "$r_sub"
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
    SYS_DISK=$(df -h / 2>/dev/null | awk 'NR==2 {print $4}' | tr -cd '0-9A-Za-z.')
    [[ -z "$SYS_DISK" ]] && SYS_DISK="N/A"
    SYS_UP=$(uptime -p 2>/dev/null | sed 's/^up //; s/ hours\?/h/g; s/ minutes\?/m/g; s/ days\?/d/g; s/,//g' | cut -c1-14)
    [[ -z "$SYS_UP" ]] && SYS_UP="Online"
}

type_text() {
    local text="$1" delay="${2:-0.014}" i
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

# ==========================================================
# FLAGSHIP HEADER & 2-COLUMN MENUS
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
    if ((INNER_W >= 60)); then
        box_center "$M" "${C}${BOLD}█▀▀ █▀█ ▄▀█ █▀█ █▄▀   ▀█▀ █▀▀ █▀▀ █ █  ${P}│  ${A}${BOLD}█▀▀ █▄▀ ▄▀█${N}"
        box_center "$M" "${V}${BOLD}▀▀█ █▀▀ █▀█ █▀▄ █▀▄    █  █▀▀ █   █▀█  ${P}│  ${Y}${BOLD}▀▀█ █▀▄ █▀█${N}"
        box_center "$M" "${B}${BOLD}▀▀▀ ▀   ▀ ▀ ▀ ▀ ▀ ▀    ▀  ▀▀▀ ▀▀▀ ▀ ▀  ${P}│  ${M}${BOLD}▀▀▀ ▀ ▀ ▀ ▀${N}"
    else
        box_center "$M" "${C}${BOLD}SPARK TECH${N} ${P}│${N} ${A}${BOLD}SKA HUB${N}"
    fi
    box_empty "$M"
    box_center "$M" "${D}✦${N} ${P}ALL-IN-ONE CLOUD, PANEL & VPS COMMAND CENTER${N} ${D}✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 68)); then
        box_center "$M" "${role_badge} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}RAM:${SYS_RAM}${N} ${D}│${N} ${V}CPU:${SYS_CPU}c${N} ${D}│${N} ${Y}Disk:${SYS_DISK}${N} ${D}│${N} ${G}${SYS_IP}${N}"
    else
        box_split "$M" "${role_badge} ${D}│${N} ${W}${SYS_OS}${N}" "${C}RAM:${SYS_RAM}${N} ${D}│${N} ${Y}Disk:${SYS_DISK}${N}"
        box_split "$M" "${V}CPU:${SYS_CPU} cores${N} ${D}│${N} ${D}Up:${SYS_UP}${N}" "${D}IP:${N} ${G}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_main_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}MASTER COMMAND CONTROL HUB${N}" "${V}[ SPARK TECH │ SKA ]${N}"
    grid_top_join "$C"

    grid_pair "$C" \
        " ${P}${BOLD}[1]${N} ${P}▸${N} ${W}${BOLD}Panel Hub ▸${N}" \
        "     ${C}Panel • Bill • Dash • VPS Panel${N}" \
        " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}${BOLD}Wings Daemon${N}" \
        "     ${D}Pterodactyl Wings Installer${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${C}${BOLD}[3]${N} ${C}▸${N} ${W}${BOLD}Theme & Extensions${N}" \
        "     ${D}Blueprint, Themes & Addons${N}" \
        " ${B}${BOLD}[4]${N} ${B}▸${N} ${W}${BOLD}WebVPS Control Hub${N}" \
        "     ${D}Proxmox, Cockpit, cPanel, OS${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${V}${BOLD}[5]${N} ${V}▸${N} ${W}${BOLD}VM & IDX Launcher${N}" \
        "     ${D}RDX Tool, KVM, No-KVM, noVNC${N}" \
        " ${Y}${BOLD}[6]${N} ${Y}▸${N} ${W}${BOLD}Windows RDP / KVM${N}" \
        "     ${D}Automated Windows VPS Setup${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${C}${BOLD}[7]${N} ${C}▸${N} ${W}${BOLD}Port Forwarding${N}" \
        "     ${D}Tunnels, Proxies & Ports${N}" \
        " ${G}${BOLD}[8]${N} ${G}▸${N} ${W}${BOLD}24/7 Keep-Alive${N}" \
        "     ${D}Auto Uptime & Keep-Alive${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${A}${BOLD}[9]${N} ${A}▸${N} ${W}${BOLD}Server Tools${N}" \
        "     ${D}Utilities, Firewall & Tweaks${N}" \
        " ${R}${BOLD}[0]${N} ${R}▸${N} ${W}${BOLD}Exit Master Hub${N}" \
        "     ${D}Close Session Safely${N}"

    grid_bottom_end "$C"
    echo ""
}

show_panel_submenu() {
    refresh_box_dims
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${P}◈${N} ${W}${BOLD}PANEL HUB${N} ${D}(Direct Module Launchers)${N}" "${C}[ SPARK TECH │ SKA ]${N}"
    grid_top_join "$V"

    grid_pair "$V" \
        " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}${BOLD}Panel${N}" \
        "     ${D}panel/run.sh • Game Panels${N}" \
        " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}${BOLD}Billing${N}" \
        "     ${D}Bill/run.sh • Billing & Store${N}"

    grid_mid_sep "$V"

    grid_pair "$V" \
        " ${P}${BOLD}[3]${N} ${P}▸${N} ${W}${BOLD}Dash${N}" \
        "     ${D}dash/run.sh • Client Dashboards${N}" \
        " ${A}${BOLD}[4]${N} ${A}▸${N} ${W}${BOLD}VPS Panel${N}" \
        "     ${D}vpspanel/run.sh • VPS Panels${N}"

    grid_bottom_join "$V"
    box_split "$V" " ${R}${BOLD}[0]${N} ${R}▸${N} ${W}Back to Master Hub${N}" "${D}Return to Main Menu${N}"
    echo -e " ${V}╚${HR}╝${N}\n"
}

# ==========================================================
# DIRECT MODULE LAUNCHER (run.sh primary, install.sh fallback)
# ==========================================================
launch_module() {
    local name="$1"
    local folder="$2"
    shift 2
    local candidates=("$@")
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')

    # Local repo execution if running from a cloned folder
    if [[ -n "$SCRIPT_DIR" ]]; then
        local c
        for c in "${candidates[@]}"; do
            if [[ -f "${SCRIPT_DIR}/${folder}/${c}" ]]; then
                echo -e "\n ${G}✓${N} ${W}Launching ${BOLD}${name}${N} ${D}(${folder}/${c})${N}\n"
                sleep 0.15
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
        printf "\r ${M}${frames[$idx]} ${C}Launching ${W}${BOLD}%s${N}${C}...${N}" "$name"
        idx=$(( (idx + 1) % ${#frames[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -ne 0 || ! -s "$TMP_SCRIPT" ]]; then
        printf "\r ${R}✕ Failed to fetch ${W}%s${R}!%-20s${N}\n" "$name" ""
        echo -e " ${D}  URL: ${BASE_URL}/${folder}/${candidates[0]}${N}"
        [[ -s "$TMP_LOG" ]] && echo -e " ${D}  $(tail -n 1 "$TMP_LOG")${N}"
        echo ""
        read -rp " Press Enter to return to menu..."
        return 1
    fi

    sed -i 's/\r$//' "$TMP_SCRIPT"
    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}ready!%-24s${N}\n" "$name" ""
    sleep 0.18

    chmod +x "$TMP_SCRIPT"
    bash "$TMP_SCRIPT"
    rm -f "$TMP_SCRIPT"
}

# ==========================================================
# PANEL HUB SUB-MENU LOOP
# ==========================================================
panel_submenu_loop() {
    while true; do
        show_header
        show_panel_submenu

        echo -e " ${V}╔═[${P}${BOLD}PANEL HUB${N}${V}]═[${D}SELECT 0-4${V}]${N}"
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
    box_center "$M" "${W}${BOLD}✦   GOODBYE   ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_center "$M" "${C}MASTER COMMAND HUB ${P}│${A} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Closing SPARK TECH | SKA Master Hub safely..." 0.016
    printf " ${G}[OK]${N}\n\n"
    sleep 0.2
    printf "\e[?25h"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_deps

while true; do
    show_header
    show_main_menu

    echo -e " ${C}╔═[${P}${BOLD}MASTER HUB${N}${C}]═[${D}SELECT 0-9${C}]${N}"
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
