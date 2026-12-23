#!/usr/bin/env bash
# ==============================================================================
#  PTERODACTYL PANEL UNIFIED LAUNCHER (V1 & V2)
#  Repository : coding-ultra/Command- (panel/ptero/install.sh)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

set -uo pipefail

REPO_RAW="https://raw.githubusercontent.com/coding-ultra/Command-/main"
V1_URL="${REPO_RAW}/panel/ptero/v1/install.sh"
V2_URL="${REPO_RAW}/panel/ptero/v2/install.sh"
MIGRATE_URL="${REPO_RAW}/tool/ptero-migrate/install.sh"
TMP_SCRIPT="/tmp/.spark_ptero_sub_$$.sh"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_SCRIPT"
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
P="\e[38;5;213m"
A="\e[38;5;214m"
BOLD="\e[1m"
N="\e[0m"

SYS_OS="Linux"
SYS_IP=""
SYS_RAM="N/A"
SYS_DISK="N/A"
BOX_W=74
INNER_W=72
LEFT_W=36
RIGHT_W=37
TWO_COL=1
HR=""
THIN=""
L_HR=""
R_HR=""
L_THIN=""
R_THIN=""

# ==========================================================
# UI PRIMITIVES (SPARK TECH | SKA)
# ==========================================================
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
        cols="${COLUMNS:-78}"
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=78

    BOX_W=$((cols - 4))
    ((BOX_W > 79)) && BOX_W=79
    ((BOX_W < 38)) && BOX_W=38
    INNER_W=$((BOX_W - 2))

    if ((BOX_W >= 63)); then
        TWO_COL=1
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

# ==========================================================
# SYSTEM CHECKS & LAUNCHER
# ==========================================================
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

get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null || true)
        fi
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
    fi
    SYS_OS="${SYS_OS:0:14}"

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_DISK=$(df -h / 2>/dev/null | awk 'NR==2 {print $4}' | tr -cd '0-9A-Za-z.')
    [[ -z "$SYS_DISK" ]] && SYS_DISK="N/A"
}

detect_ptero_status() {
    if [[ -f "/var/www/pterodactyl/.env" ]]; then
        if [[ -f "/var/www/pterodactyl/composer.json" ]] && grep -q '"version"' /var/www/pterodactyl/composer.json 2>/dev/null; then
            echo "${G}● Panel Installed${N}"
        else
            echo "${G}● Panel Detected${N}"
        fi
    else
        echo "${D}○ Panel Not Found${N}"
    fi
}

run_remote_script() {
    local label="$1" url="$2"

    echo -e "\n ${C}▸ Fetching ${W}${BOLD}${label}${N} ${D}from GitHub...${N}"
    rm -f "$TMP_SCRIPT"

    local ok=0
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --max-time 20 "$url" -o "$TMP_SCRIPT" 2>/dev/null && ok=1
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$TMP_SCRIPT" --timeout=20 "$url" 2>/dev/null && ok=1
    else
        echo -e " ${R}✕ Neither curl nor wget is installed. Run: apt-get install -y curl${N}"
        return 1
    fi

    if [[ "$ok" -ne 1 || ! -s "$TMP_SCRIPT" ]]; then
        echo -e " ${R}✕ Failed to download script:${N} ${D}${url}${N}"
        rm -f "$TMP_SCRIPT"
        return 1
    fi

    chmod +x "$TMP_SCRIPT"
    echo -e " ${G}✓ Launching ${W}${BOLD}${label}${N}${G}...${N}\n"
    sleep 0.3

    if [[ -r /dev/tty ]]; then
        bash "$TMP_SCRIPT" < /dev/tty
    else
        bash "$TMP_SCRIPT"
    fi
    local rc=$?
    rm -f "$TMP_SCRIPT"
    return "$rc"
}

# ==========================================================
# HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local p_st w_st
    p_st=$(detect_ptero_status)
    if systemctl is-active --quiet wings 2>/dev/null; then
        w_st="${G}● Wings:ON${N}"
    else
        w_st="${D}○ Wings:OFF${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 54)); then
        box_center "$M" "${C}${BOLD}█▀█ ▀█▀ █▀▀ █▀█ █▀█   █ █ ▄█    ▄█▄   █ █ ▀█${N}"
        box_center "$M" "${V}${BOLD}█▀▀  █  █▀▀ █▀▄ █ █   ▀▄▀  █    ▀█▀   ▀▄▀ █▄${N}"
        box_center "$M" "${B}${BOLD}▀    ▀  ▀▀▀ ▀ ▀ ▀▀▀    ▀  ▀▀▀    ▀     ▀  ▀▀${N}"
    else
        box_center "$M" "${C}${BOLD}PTERODACTYL V1 & V2${N} ${P}│${N} ${A}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    box_center "$M" "${D}✦${N} ${P}UNIFIED PTERODACTYL INSTALLER LAUNCHER${N} ${D}✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_split "$M" " ${p_st} ${D}│${N} ${w_st}" "${D}IP:${N} ${G}${SYS_IP}${N}"
    box_split "$M" " ${D}OS:${N} ${C}${SYS_OS}${N} ${D}│ RAM:${N} ${Y}${SYS_RAM}${N}" "${D}Free:${N} ${Y}${SYS_DISK}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}SELECT PTERODACTYL VERSION${N}" "${V}[ SPARK TECH │ SKA ]${N}"
    grid_top_join "$C"

    grid_pair "$C" \
        " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}${BOLD}Pterodactyl V1${N}" \
        "     ${D}Stable V1 Panel & Wings${N}" \
        " ${P}${BOLD}[2]${N} ${P}▸${N} ${W}${BOLD}Pterodactyl V2${N}" \
        "     ${D}Next-Gen V2 Panel & Wings${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}${BOLD}Backup & Migrate Hub${N}" \
        "     ${D}Zero-SFTP Google Drive Sync${N}" \
        " ${R}${BOLD}[0]${N} ${R}▸${N} ${W}${BOLD}Exit Launcher${N}" \
        "     ${D}Close Session Safely${N}"

    grid_bottom_end "$C"
    echo ""
}

# ==========================================================
# MAIN ENTRYPOINT
# ==========================================================
check_root

# Support direct CLI flags if passed
case "${1:-}" in
    --v1|v1|1) run_remote_script "Pterodactyl V1 Installer" "$V1_URL"; exit $? ;;
    --v2|v2|2) run_remote_script "Pterodactyl V2 Installer" "$V2_URL"; exit $? ;;
    --migrate) run_remote_script "Ptero Backup & Migrate Hub" "$MIGRATE_URL"; exit $? ;;
esac

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${P}${BOLD}PTERO LAUNCHER${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            run_remote_script "Pterodactyl V1 Installer" "$V1_URL"
            echo ""
            read -rp " Press Enter to return to launcher..."
            ;;
        2)
            run_remote_script "Pterodactyl V2 Installer" "$V2_URL"
            echo ""
            read -rp " Press Enter to return to launcher..."
            ;;
        3)
            run_remote_script "Ptero Backup & Migrate Hub" "$MIGRATE_URL"
            echo ""
            read -rp " Press Enter to return to launcher..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}PTERO LAUNCHER ${P}│${A} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-3.${N}"
            sleep 0.7
            ;;
    esac
done
