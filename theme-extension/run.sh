#!/usr/bin/env bash
# ==============================================================================
#  UNIFIED PTERODACTYL ADDONS HUB (Blueprint • Themes • Extensions)
#  Hub & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_SCRIPT="/tmp/.spark_te_module_$$.sh"
TMP_LOG="/tmp/.spark_te_hub_$$.log"
PTERO_DIR="/var/www/pterodactyl"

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

BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/theme-extension"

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

bp_status_badge() {
    if [[ -d "${PTERO_DIR}/.blueprint" ]] || command -v blueprint >/dev/null 2>&1; then
        printf '%s' "${G}● BLUEPRINT READY${N}"
    else
        printf '%s' "${R}○ NO BLUEPRINT${N}"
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

show_header() {
    clear
    refresh_box_dims
    get_sys_info
    local bp_stat
    bp_stat=$(bp_status_badge)

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 42)); then
        box_center "$M" "${C}${BOLD}▀█▀ █ █ █▀▀ █▄ ▄█ █▀▀   ▄   █▀▀ ▀▄▀ ▀█▀${N}"
        box_center "$M" "${V}${BOLD} █  █▀█ █▀▀ █ ▀ █ █▀▀  ▀▄▀  █▀▀  █   █ ${N}"
        box_center "$M" "${B}${BOLD} ▀  ▀ ▀ ▀▀▀ ▀   ▀ ▀▀▀   ▀   ▀▀▀ ▀ ▀  ▀ ${N}"
    else
        box_center "$M" "${C}${BOLD}THEME & EXT HUB${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 60)); then
        box_center "$M" "${bp_stat} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${bp_stat}" "${W}${SYS_OS}${N}"
        box_split "$M" "${D}RAM:${N} ${C}${SYS_RAM}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}PTERODACTYL ADDONS HUB${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${Y}${BOLD}[1]${N} ${Y}▸${N} ${W}Blueprint Framework${N}" "${D}Install • Downgrade • Remove${N}"
    box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Theme UI Manager${N}" "${D}22 Themes (Blueprint/Arix/Stark)${N}"
    box_split "$C" " ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Extension PX Manager${N}" "${D}65 Extensions • Batch Select${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Addons Hub${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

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
        read -rp " Press Enter to return to Addons Hub..."
        return 1
    fi

    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-15s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to Addons Hub..."
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}ready - Launching...%-15s${N}\n" "$name" ""
    sleep 0.25

    chmod +x "$TMP_SCRIPT"
    bash "$TMP_SCRIPT"
    rm -f "$TMP_SCRIPT"
}

exit_animation() {
    clear
    refresh_box_dims
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_center "$M" "${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_center "$M" "${C}THEME & EXTENSION HUB ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Addons Hub safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

check_root
check_deps

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}ADDONS HUB${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            launch_module "Blueprint Framework Manager" "${BASE_URL}/blueprint/install.sh"
            ;;
        2)
            launch_module "Theme UI Manager" "${BASE_URL}/Theme/install.sh"
            ;;
        3)
            launch_module "Extension PX Manager" "${BASE_URL}/Extension/install.sh"
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-3.${N}"
            sleep 0.9
            ;;
    esac
done
