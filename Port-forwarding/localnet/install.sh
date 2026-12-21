#!/usr/bin/env bash
# ==============================================================================
#  LOCALNET CONTROL PANEL — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_localtonet_$$.log"
TOKEN_FILE="/root/localtonet_token.txt"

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

BOX_W=79
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
THIN=$(printf '─%.0s' $(seq 1 "$((BOX_W - 4))"))

SYS_OS=""
SYS_RAM=""
SYS_IP=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

display_width() {
    local plain="$1"
    if command -v python3 >/dev/null 2>&1; then
        python3 -c '
import sys, unicodedata
s = sys.argv[1]
w = 0
for ch in s:
    if unicodedata.combining(ch):
        continue
    w += 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1
print(w)
' "$plain"
    else
        printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m | tr -d ' '
    fi
}

box_row() {
    local col="$1"
    local content="$2"
    local plain len pad
    plain=$(printf '%b' "$content" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
    len=$(display_width "$plain")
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

detect_localtonet_bin() {
    if command -v localtonet >/dev/null 2>&1; then
        command -v localtonet
        return 0
    elif [[ -x /usr/local/bin/localtonet ]]; then
        echo "/usr/local/bin/localtonet"
        return 0
    elif [[ -x "$HOME/.localtonet/localtonet" ]]; then
        echo "$HOME/.localtonet/localtonet"
        return 0
    fi
    return 1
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
    local l_stat
    if detect_localtonet_bin >/dev/null 2>&1; then
        l_stat="${G}● INSTALLED${N}"
    else
        l_stat="${R}○ NOT INSTALLED${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_row "$M" "  ${C}${BOLD}██╗      ██████╗  ██████╗ █████╗ ██╗     ███╗   ██╗███████╗████████╗${N}"
    box_row "$M" "  ${V}${BOLD}██║     ██╔═══██╗██╔════╝██╔══██╗██║     ████╗  ██║██╔════╝╚══██╔══╝${N}"
    box_row "$M" "  ${B}${BOLD}██║     ██║   ██║██║     ███████║██║     ██╔██╗ ██║█████╗     ██║   ${N}"
    box_row "$M" "  ${V}${BOLD}██║     ██║   ██║██║     ██╔══██║██║     ██║╚██╗██║██╔══╝     ██║   ${N}"
    box_row "$M" "  ${C}${BOLD}███████╗╚██████╔╝╚██████╗██║  ██║███████╗██║ ╚████║███████╗   ██║   ${N}"
    box_row "$M" "  ${D}${BOLD}═══════════════  S P A R K   T E C H   •   S K A   P A N E L  ════════════${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${l_stat} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-46.46s' 'LOCALNET CONTROL PANEL')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-38.38s' 'Install Localtonet')${N}${D}$(printf '%26.26s' 'Official CLI Script')${N}"
    box_row "$C" " ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}$(printf '%-38.38s' 'Uninstall Localtonet')${N}${D}$(printf '%26.26s' 'Remove Binary & Config')${N}"
    box_row "$C" " ${B}${BOLD}[3]${N}  ${B}▸${N} ${W}$(printf '%-38.38s' 'Run Localtonet Tunnel')${N}${D}$(printf '%26.26s' 'Auth-Token & TCP Port')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-38.38s' 'Exit Control Panel')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

install_localtonet() {
    echo -e "\n ${C}▸${N} ${W}Installing Localtonet CLI...${N}"
    if ! command -v curl >/dev/null 2>&1; then
        run_step 1 2 "Installing curl" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl' || return 1
        run_step 2 2 "Running Localtonet installer" bash -c 'curl -fsSL https://localtonet.com/install.sh | sh' || return 1
    else
        run_step 1 1 "Running Localtonet installer" bash -c 'curl -fsSL https://localtonet.com/install.sh | sh' || return 1
    fi
    echo -e " ${G}✓ Localtonet installation complete!${N}"
}

uninstall_localtonet() {
    echo -ne "\n ${R}▸ ${W}Remove Localtonet binary & ~/.localtonet? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    run_step 1 1 "Removing Localtonet files" bash -c 'rm -rf "$HOME/.localtonet" /root/.localtonet /usr/local/bin/localtonet' || return 1
    echo -e " ${G}✓ Uninstalled successfully!${N}"
}

run_localtonet() {
    local bin_path saved_token user_token port
    if ! bin_path=$(detect_localtonet_bin); then
        echo -e "\n ${R}✕ Localtonet not found! Choose [1] to install first.${N}"
        return 1
    fi

    saved_token=""
    [[ -f "$TOKEN_FILE" ]] && saved_token=$(cat "$TOKEN_FILE" 2>/dev/null)

    echo ""
    if [[ -n "$saved_token" ]]; then
        echo -ne " ${C}▸ ${W}Use saved Auth-Token? ${D}(Y/n)${W}: ${G}"
        read -r use_saved
        printf "${N}"
        if [[ "${use_saved,,}" == "n" ]]; then
            saved_token=""
        fi
    fi

    if [[ -z "$saved_token" ]]; then
        echo -ne " ${Y}▸ ${W}Enter your Auth-Token: ${C}"
        read -r user_token
        printf "${N}"
        user_token=$(ascii_clean "$user_token")
        if [[ -z "$user_token" ]]; then
            echo -e " ${R}✕ Token missing!${N}"
            return 1
        fi
        printf '%s' "$user_token" > "$TOKEN_FILE"
        chmod 600 "$TOKEN_FILE"
    else
        user_token="$saved_token"
    fi

    echo -ne " ${C}▸ ${W}Enter Port ${D}[Default: 8080]${W}: ${C}"
    read -r port
    printf "${N}"
    port=$(ascii_clean "${port:-8080}")
    [[ ! "$port" =~ ^[0-9]+$ ]] && port=8080

    run_step 1 1 "Setting Auth-Token" "$bin_path" authtoken "$user_token" || return 1

    echo -e "\n ${M}▸ Starting TCP tunnel on port ${W}${port}${M} (Ctrl+C to return)...${N}\n"
    trap 'echo ""' INT
    "$bin_path" tcp --port "$port" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}LOCALNET${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r choice
    printf "${N}"

    case "$choice" in
        1)
            install_localtonet
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            uninstall_localtonet
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            run_localtonet
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Bye bro 👋${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option!${N}"
            sleep 0.9
            ;;
    esac
done
