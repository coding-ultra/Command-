#!/usr/bin/env bash
# ==============================================================================
#  UNIFIED DASHBOARD HUB (MythicalDash v3 • Kubek)
#  Hub & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_SCRIPT="/tmp/.spark_dash_module_$$.sh"
TMP_LOG="/tmp/.spark_dash_hub_$$.log"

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
BOLD="\e[1m"
N="\e[0m"

BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/dash"

SYS_OS=""
SYS_IP=""
SYS_RAM=""
BOX_W=72
INNER_W=70
LEFT_W=35
RIGHT_W=36
TWO_COL=1
HR=""
THIN=""
L_HR=""
R_HR=""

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
        cols="${COLUMNS:-76}"
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=76

    BOX_W=$((cols - 4))
    ((BOX_W > 75)) && BOX_W=75
    ((BOX_W < 36)) && BOX_W=36
    INNER_W=$((BOX_W - 2))

    if ((BOX_W >= 61)); then
        TWO_COL=1
        LEFT_W=$(( (BOX_W - 1) / 2 ))
        RIGHT_W=$(( BOX_W - 1 - LEFT_W ))
        L_HR=$(repeat_str '═' "$LEFT_W")
        R_HR=$(repeat_str '═' "$RIGHT_W")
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

grid_bottom_join() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╠%s╩%s╣${N}\n" "$L_HR" "$R_HR"
    else
        printf " ${col}╠%s╣${N}\n" "$HR"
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

show_header() {
    clear
    refresh_box_dims
    get_sys_info

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 34)); then
        box_center "$M" "${C}${BOLD}█▀▄ ▄▀█ █▀▀ █ █   █ █ █ █ █▀▄${N}"
        box_center "$M" "${V}${BOLD}█ █ █▀█ ▀▀█ █▀█   █▀█ █ █ █▀▄${N}"
        box_center "$M" "${B}${BOLD}▀▀  ▀ ▀ ▀▀▀ ▀ ▀   ▀ ▀ ▀▀▀ ▀▀ ${N}"
    else
        box_center "$M" "${C}${BOLD}DASH HUB${N} ${P}│${N} ${Y}${BOLD}SPARK TECH${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 58)); then
        box_center "$M" "${G}● ONLINE${N} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}RAM:${SYS_RAM}${N} ${D}│${N} ${G}${SYS_IP}${N}"
    else
        box_split "$M" "${G}● ONLINE${N}" "${W}${SYS_OS}${N}"
        box_split "$M" "${D}RAM:${N} ${C}${SYS_RAM}${N}" "${D}IP:${N} ${G}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}DASHBOARD HUB${N}" "${V}[ SPARK TECH │ SKA ]${N}"
    grid_top_join "$C"

    grid_pair "$C" \
        " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}${BOLD}MythicalDash${N}" \
        "     ${D}Client Area Dashboard (run.sh)${N}" \
        " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}${BOLD}Kubek Control Center${N}" \
        "     ${D}Docker Minecraft Panel${N}"

    grid_bottom_join "$C"
    box_split "$C" " ${R}${BOLD}[0]${N} ${R}▸${N} ${D}Exit Dashboard Hub${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

launch_module() {
    local name="$1"
    shift
    local urls=("$@")
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')

    echo ""
    printf "\e[?25l"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"

    (
        local u
        for u in "${urls[@]}"; do
            if curl -fsSL "${u}?t=$(date +%s)" -o "$TMP_SCRIPT" 2>>"$TMP_LOG" && [[ -s "$TMP_SCRIPT" ]]; then
                exit 0
            fi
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
        [[ -s "$TMP_LOG" ]] && echo -e " ${D}  $(tail -n 1 "$TMP_LOG")${N}"
        echo ""
        read -rp " Press Enter to return to Dashboard Hub..."
        return 1
    fi

    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-15s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to Dashboard Hub..."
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
    box_center "$M" "${C}DASHBOARD HUB ${P}│${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Dashboard Hub safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

check_root
check_deps

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${P}${BOLD}DASH HUB${N}${C}]═[${D}SELECT 0-2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            launch_module "MythicalDash" \
                "${BASE_URL}/Mythicaldash/run.sh"
            ;;
        2)
            launch_module "Kubek Control Center" \
                "${BASE_URL}/kubek/install.sh"
            ;;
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
