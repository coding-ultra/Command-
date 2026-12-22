#!/usr/bin/env bash
# ==============================================================================
#  PLAYITGG AUTO INSTALLER & MANAGER — SPARK TECH | SKA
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

SYS_OS=""
SYS_RAM=""
SYS_IP=""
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

    local width=16
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))
    local fbar ebar
    fbar=$(repeat_str '█' "$filled")
    ebar=$(repeat_str '░' "$empty")

    : > "$TMP_LOG"
    "$@" > "$TMP_LOG" 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${D}│ ${W}%-24.24s${N}" "$percent" "$label"
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-24.24s${N}\n" "$percent" "$label"
        return 0
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-24.24s${N}\n" "$percent" "${label} (Fail)"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

show_header() {
    clear
    refresh_box_dims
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
    if ((INNER_W >= 33)); then
        box_center "$M" "${C}${BOLD}█▀█ █   ▄▀█ █ █ ▀█▀ ▀█▀ █▀▀▀ █▀▀▀${N}"
        box_center "$M" "${V}${BOLD}█▀▀ █   █▀█ ▀█▀  █   █  █ ▀█ █ ▀█${N}"
        box_center "$M" "${B}${BOLD}▀   ▀▀▀ ▀ ▀  ▀  ▀▀▀  ▀  ▀▀▀▀ ▀▀▀▀${N}"
    else
        box_center "$M" "${C}${BOLD}PLAYITGG${N} ${D}│${N} ${Y}${BOLD}SPARK TECH${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 58)); then
        box_center "$M" "${p_stat} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${p_stat}" "${W}${SYS_OS}${N}"
        box_split "$M" "${D}RAM:${N} ${C}${SYS_RAM}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}PLAYITGG PANEL${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install & Setup${N}" "${D}APT Repo + Setup${N}"
    box_split "$C" " ${B}${BOLD}[2]${N} ${B}▸${N} ${W}Run / Check Status${N}" "${D}systemctl + playit${N}"
    box_split "$C" " ${R}${BOLD}[3]${N} ${R}▸${N} ${W}Uninstall PlayitGG${N}" "${D}Purge Pkg & Repo${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Panel${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

install_playit() {
    run_step 1 3 "Updating OS & deps" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -y &&
        apt-get install -y curl gpg ca-certificates
    " || return 1

    run_step 2 3 "Adding Playit APT repo" bash -c "
        mkdir -p /etc/apt/trusted.gpg.d &&
        curl -fsSL https://playit-cloud.github.io/ppa/key.gpg | gpg --dearmor --yes -o /etc/apt/trusted.gpg.d/playit.gpg &&
        echo 'deb [signed-by=/etc/apt/trusted.gpg.d/playit.gpg] https://playit-cloud.github.io/ppa/data ./' > /etc/apt/sources.list.d/playit-cloud.list &&
        apt-get update -y
    " || return 1

    run_step 3 3 "Installing playit" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        apt-get install -y playit &&
        systemctl enable --now playit >/dev/null 2>&1 || true
    " || return 1

    echo -e "\n ${C}▸${N} ${W}Launching interactive ${BOLD}playit setup${N}${W}...${N}\n"
    playit setup || true
    echo -e "\n ${G}✓ PlayitGG installation complete!${N}"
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
    echo -ne "\n ${R}▸ ${W}Remove PlayitGG package & APT repo? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    run_step 1 1 "Purging PlayitGG" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        systemctl stop playit 2>/dev/null || true
        systemctl disable playit 2>/dev/null || true
        apt-get purge -y playit 2>/dev/null || true
        rm -f /etc/apt/sources.list.d/playit-cloud.list /etc/apt/trusted.gpg.d/playit.gpg
        apt-get autoremove -y --purge >/dev/null 2>&1 || true
    " || return 1

    echo -e " ${G}✓ PlayitGG uninstalled successfully!${N}"
}

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}PLAYITGG${N}${C}]═[${D}SELECT 0-3${C}]${N}"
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
