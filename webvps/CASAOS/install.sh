#!/usr/bin/env bash
# ==============================================================================
#  CASAOS PERSONAL CLOUD CONTROL CENTER (Ubuntu • Debian)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_casaos_$$.log"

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

CASAOS_SERVICES=(
    "casaos-message-bus.service"
    "casaos-user-service.service"
    "casaos-local-storage.service"
    "casaos-app-management.service"
    "casaos-gateway.service"
    "casaos.service"
)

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

get_casaos_port() {
    local port=""
    if [[ -f /etc/casaos/gateway.ini ]]; then
        port=$(grep -iE '^[[:space:]]*port[[:space:]]*=' /etc/casaos/gateway.ini 2>/dev/null | head -n1 | cut -d'=' -f2 | tr -cd '0-9')
    fi
    [[ "$port" =~ ^[0-9]+$ ]] && printf '%s' "$port" || printf '80'
}

casaos_installed() {
    command -v casaos >/dev/null 2>&1 || [[ -d /etc/casaos ]] || [[ -x /usr/bin/casaos ]] || [[ -x /usr/local/bin/casaos ]]
}

casaos_running() {
    if command -v systemctl >/dev/null 2>&1; then
        systemctl is-active --quiet casaos-gateway.service 2>/dev/null || systemctl is-active --quiet casaos.service 2>/dev/null
        return $?
    fi
    pgrep -x casaos >/dev/null 2>&1
}

get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        if [[ -z "$SYS_IP" ]] && command -v ip >/dev/null 2>&1; then
            SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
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
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${D}│ ${W}%-26.26s${N}" "$percent" "$label"
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-26.26s${N}\n" "$percent" "$label"
        return 0
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-26.26s${N}\n" "$percent" "${label} (Fail)"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

ensure_curl() {
    command -v curl >/dev/null 2>&1 && return 0
    if command -v apt-get >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q curl
    else
        echo "curl is required to install CasaOS."
        return 1
    fi
}

manage_casaos_services() {
    local action="$1"
    local svc found=0
    for svc in "${CASAOS_SERVICES[@]}"; do
        if systemctl list-unit-files "$svc" --no-legend 2>/dev/null | grep -q "$svc"; then
            systemctl "$action" "$svc" >/dev/null 2>&1 || true
            found=1
        fi
    done
    ((found == 1))
}

# ==========================================================
# HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local casa_stat casa_port
    casa_port=$(get_casaos_port)

    if casaos_running; then
        casa_stat="${G}● RUNNING${N}"
    elif casaos_installed; then
        casa_stat="${Y}● STOPPED${N}"
    else
        casa_stat="${R}○ OFF${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_center "$M" "${C}${BOLD}█▀▀ ▄▀█ █▀▀ ▄▀█ █▀█ █▀▀${N}"
    box_center "$M" "${V}${BOLD}█   █▀█ ▀▀█ █▀█ █ █ ▀▀█${N}"
    box_center "$M" "${B}${BOLD}▀▀▀ ▀ ▀ ▀▀▀ ▀ ▀ ▀▀▀ ▀▀▀${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 58)); then
        box_center "$M" "${casa_stat} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}Port:${N} ${Y}${casa_port}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${casa_stat}" "${D}Port:${N} ${Y}${casa_port}${N}"
        box_split "$M" "${D}OS:${N} ${W}${SYS_OS}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}CASAOS CONTROL CENTER${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install CasaOS${N}" "${D}Official get.casaos.io Script${N}"
    box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start CasaOS${N}" "${D}Turn ON All CasaOS Services${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop CasaOS${N}" "${D}Turn OFF All CasaOS Services${N}"
    box_split "$C" " ${B}${BOLD}[4]${N} ${B}▸${N} ${W}Restart CasaOS${N}" "${D}Reload CasaOS Stack${N}"
    box_split "$C" " ${V}${BOLD}[5]${N} ${V}▸${N} ${W}Access Info & Live Logs${N}" "${D}Web URL + Service Status${N}"
    box_split "$C" " ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Uninstall CasaOS${N}" "${D}Official Remove + Deep Clean${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Center${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# ACTIONS
# ==========================================================
install_casaos() {
    show_header
    run_step 1 1 "Checking curl dependency" ensure_curl || return 1

    echo -e "\n ${C}▸${N} ${W}Launching official ${G}${BOLD}CasaOS${N}${W} installer...${N}\n"
    curl -fsSL https://get.casaos.io | bash
    local rc=$?

    if [[ $rc -eq 0 ]]; then
        local port access_url
        port=$(get_casaos_port)
        access_url="http://${SYS_IP}:${port}"
        [[ "$port" == "80" ]] && access_url="http://${SYS_IP}"

        refresh_box_dims
        echo ""
        echo -e " ${G}╔${HR}╗${N}"
        box_center "$G" "${G}${BOLD}✓ CASAOS INSTALLED SUCCESSFULLY${N}"
        echo -e " ${G}╠${HR}╣${N}"
        box_row "$G" " ${C}▸${N} ${D}Web URL :${N} ${C}${BOLD}${access_url}${N}"
        box_row "$G" " ${C}▸${N} ${D}Port    :${N} ${Y}${port}${N}   ${D}│   Powered by ${M}SPARK TECH | SKA${N}"
        echo -e " ${G}╚${HR}╝${N}"
    else
        echo -e "\n ${R}✕ CasaOS installation exited with status ${rc}.${N}"
    fi
}

start_casaos() {
    echo ""
    if ! casaos_installed; then
        echo -e " ${R}✕ CasaOS is not installed! Choose [1] first.${N}"
        return 1
    fi
    run_step 1 1 "Starting CasaOS services" manage_casaos_services start
}

stop_casaos() {
    echo ""
    if ! casaos_installed; then
        echo -e " ${R}✕ CasaOS is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Stopping CasaOS services" manage_casaos_services stop
}

restart_casaos() {
    echo ""
    if ! casaos_installed; then
        echo -e " ${R}✕ CasaOS is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Restarting CasaOS services" manage_casaos_services restart
}

show_info_and_logs() {
    show_header
    local port access_url
    port=$(get_casaos_port)
    access_url="http://${SYS_IP}:${port}"
    [[ "$port" == "80" ]] && access_url="http://${SYS_IP}"

    echo -e " ${C}╔${HR}╗${N}"
    box_center "$C" "${W}${BOLD}CASAOS ACCESS & SERVICES${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" " ${D}Web URL :${N} ${C}${BOLD}${access_url}${N}"
    box_row "$C" " ${D}Port    :${N} ${Y}${port}${N}"
    box_divider "$C"

    local svc st
    for svc in "${CASAOS_SERVICES[@]}"; do
        if systemctl list-unit-files "$svc" --no-legend 2>/dev/null | grep -q "$svc"; then
            if systemctl is-active --quiet "$svc" 2>/dev/null; then
                st="${G}● ACTIVE${N}"
            else
                st="${R}○ INACTIVE${N}"
            fi
            box_split "$C" " ${W}${svc}${N}" "${st}"
        fi
    done
    echo -e " ${C}╚${HR}╝${N}\n"

    if ! casaos_installed; then
        echo -e " ${R}✕ CasaOS is not installed on this server.${N}"
        return 1
    fi

    echo -e " ${C}▸${N} ${W}Streaming live CasaOS logs ${D}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    journalctl -u "casaos*" -n 40 -f --no-pager || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

uninstall_casaos() {
    echo ""
    if ! casaos_installed && ! command -v casaos-uninstall >/dev/null 2>&1; then
        echo -e " ${Y}▸ CasaOS does not appear to be installed.${N}"
        return 0
    fi

    echo -ne " ${R}▸ ${W}Completely uninstall CasaOS from this server? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}\n"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    if command -v casaos-uninstall >/dev/null 2>&1; then
        echo -e " ${C}▸${N} ${W}Running official ${BOLD}casaos-uninstall${N}${W}...${N}\n"
        casaos-uninstall || true
        echo ""
    fi

    run_step 1 2 "Stopping & disabling CasaOS services" bash -c '
        for svc in casaos.service casaos-gateway.service casaos-app-management.service casaos-local-storage.service casaos-user-service.service casaos-message-bus.service; do
            systemctl stop "$svc" 2>/dev/null || true
            systemctl disable "$svc" 2>/dev/null || true
            rm -f "/etc/systemd/system/$svc" "/lib/systemd/system/$svc"
        done
        systemctl daemon-reload 2>/dev/null || true
    '

    run_step 2 2 "Cleaning residual CasaOS files" bash -c '
        rm -rf \
            /casaos \
            /usr/lib/casaos \
            /etc/casaos \
            /var/lib/casaos \
            /usr/bin/casaos* \
            /usr/local/bin/casaos*
    '

    echo -e "\n ${G}✓ CasaOS completely removed.${N}"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}CASAOS${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            install_casaos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            start_casaos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            stop_casaos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            restart_casaos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            show_info_and_logs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            uninstall_casaos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}CASAOS PANEL ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
