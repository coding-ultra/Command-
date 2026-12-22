#!/usr/bin/env bash
# ==============================================================================
#  KUBEK SERVER CONTROL CENTER — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_kubek_$$.log"
PORT_FILE="$HOME/.kubek_port"
CONTAINER_NAME="kubek"
VOLUME_NAME="kubek-data"
IMAGE_NAME="seeroy/kubek-minecraft-dashboard:latest"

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

get_port() {
    local p=""
    [[ -f "$PORT_FILE" ]] && p=$(ascii_clean "$(cat "$PORT_FILE" 2>/dev/null)")
    [[ "$p" =~ ^[0-9]+$ ]] && echo "$p" || echo "8000"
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

kubek_exists() {
    command -v docker >/dev/null 2>&1 && docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
}

kubek_running() {
    command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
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

    local port docker_stat kubek_stat
    port=$(get_port)

    if command -v docker >/dev/null 2>&1 && systemctl is-active --quiet docker 2>/dev/null; then
        docker_stat="${G}● ON${N}"
    elif command -v docker >/dev/null 2>&1; then
        docker_stat="${Y}● STOPPED${N}"
    else
        docker_stat="${R}○ OFF${N}"
    fi

    if kubek_running; then
        kubek_stat="${G}● RUNNING${N}"
    elif kubek_exists; then
        kubek_stat="${Y}● STOPPED${N}"
    else
        kubek_stat="${R}○ OFF${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 21)); then
        box_center "$M" "${C}${BOLD}█ █ █ █ █▀▄ █▀▀ █ █${N}"
        box_center "$M" "${V}${BOLD}█▀▄ █ █ █▀▄ █▀▀ █▀▄${N}"
        box_center "$M" "${B}${BOLD}█ ▀ ▀▀▀ ▀▀  ▀▀▀ █ ▀${N}"
    else
        box_center "$M" "${C}${BOLD}KUBEK PANEL${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 60)); then
        box_center "$M" "${D}Docker:${N} ${docker_stat} ${D}│${N} ${D}Kubek:${N} ${kubek_stat} ${D}│${N} ${D}Port:${N} ${Y}${port}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${D}Docker:${N} ${docker_stat}" "${D}Kubek:${N} ${kubek_stat}"
        box_split "$M" "${D}Port:${N} ${Y}${port}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}KUBEK CONTROL CENTER${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install / Reinstall${N}" "${D}Docker + Kubek Panel${N}"
    box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start Kubek${N}" "${D}docker start kubek${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop Kubek${N}" "${D}docker stop kubek${N}"
    box_split "$C" " ${C}${BOLD}[4]${N} ${C}▸${N} ${W}Restart Kubek${N}" "${D}docker restart kubek${N}"
    box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Terminal (Console)${N}" "${D}Interactive Shell${N}"
    box_split "$C" " ${V}${BOLD}[6]${N} ${V}▸${N} ${W}Live Logs${N}" "${D}docker logs -f${N}"
    box_split "$C" " ${R}${BOLD}[7]${N} ${R}▸${N} ${W}Uninstall Kubek${N}" "${D}Remove Container/Data${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Center${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

install_docker_if_needed() {
    if ! command -v docker >/dev/null 2>&1; then
        export DEBIAN_FRONTEND=noninteractive
        command -v curl >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq curl)
        curl -fsSL https://get.docker.com | sh || return 1
    fi
    systemctl enable --now docker >/dev/null 2>&1 || true
}

port_in_use() {
    local port="$1"
    if command -v ss >/dev/null 2>&1; then
        ss -tuln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)"
    elif command -v netstat >/dev/null 2>&1; then
        netstat -tuln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)"
    else
        return 1
    fi
}

install_kubek() {
    show_header
    local def_port port
    def_port=$(get_port)

    echo -ne " ${C}▸ ${W}Enter Panel Port ${D}[Default: ${def_port}]${W}: ${C}"
    read -r port
    printf "${N}"
    port=$(ascii_clean "${port:-$def_port}")

    if [[ ! "$port" =~ ^[0-9]+$ ]] || ((port < 1 || port > 65535)); then
        echo -e "\n ${R}✕ Invalid port number (must be 1-65535).${N}"
        return 1
    fi

    if kubek_exists; then
        echo -ne "\n ${Y}▸ ${W}Existing '${CONTAINER_NAME}' container found. Recreate on port ${C}${port}${W}? ${D}(y/N)${W}: ${G}"
        read -r reconf
        printf "${N}"
        [[ ! "$reconf" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    fi

    if port_in_use "$port"; then
        echo -e "\n ${R}✕ Port ${port} is already in use by another process!${N}"
        return 1
    fi

    echo ""
    run_step 1 3 "Checking / installing Docker" install_docker_if_needed || return 1
    run_step 2 3 "Pulling Kubek Docker image" docker pull "$IMAGE_NAME" || return 1
    run_step 3 3 "Starting Kubek on port ${port}" bash -c "
        docker volume create '${VOLUME_NAME}' >/dev/null 2>&1 || true
        docker run -d \
            --name '${CONTAINER_NAME}' \
            --restart unless-stopped \
            -p '${port}:8000' \
            -v '${VOLUME_NAME}:/data' \
            '${IMAGE_NAME}'
    " || return 1

    echo "$port" > "$PORT_FILE"

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ KUBEK INSTALLED SUCCESSFULLY${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" "${C}▸${N} ${D}Web Panel :${N} ${W}${BOLD}http://${SYS_IP}:${port}${N}"
    box_row "$G" "${C}▸${N} ${D}Volume    :${N} ${C}${VOLUME_NAME} (/data)${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

start_kubek() {
    echo ""
    if ! kubek_exists; then
        echo -e " ${R}✕ Kubek is not installed! Choose [1] first.${N}"
        return 1
    fi
    run_step 1 1 "Starting Kubek container" docker start "$CONTAINER_NAME"
}

stop_kubek() {
    echo ""
    if ! kubek_exists; then
        echo -e " ${R}✕ Kubek is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Stopping Kubek container" docker stop "$CONTAINER_NAME"
}

restart_kubek() {
    echo ""
    if ! kubek_exists; then
        echo -e " ${R}✕ Kubek is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Restarting Kubek container" docker restart "$CONTAINER_NAME"
}

terminal_kubek() {
    echo ""
    if ! kubek_running; then
        echo -e " ${R}✕ Kubek container is not running! Start it first [2].${N}"
        return 1
    fi
    echo -e " ${C}▸${N} ${D}Opening container shell (type 'exit' to return)...${N}\n"
    docker exec -it "$CONTAINER_NAME" /bin/bash 2>/dev/null || docker exec -it "$CONTAINER_NAME" /bin/sh
}

logs_kubek() {
    echo ""
    if ! kubek_exists; then
        echo -e " ${R}✕ Kubek is not installed!${N}"
        return 1
    fi
    echo -e " ${C}▸${N} ${W}Streaming Kubek logs ${D}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    docker logs --tail 100 -f "$CONTAINER_NAME" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

uninstall_kubek() {
    echo ""
    if ! kubek_exists && [[ ! -f "$PORT_FILE" ]]; then
        echo -e " ${Y}▸ Kubek does not appear to be installed.${N}"
        return 0
    fi

    echo -ne " ${R}▸ ${W}Remove Kubek container? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    echo -ne " ${Y}▸ ${W}Also delete saved data volume '${VOLUME_NAME}'? ${D}(y/N)${W}: ${R}"
    read -r del_vol
    printf "${N}\n"

    run_step 1 1 "Removing Kubek container" bash -c "
        docker rm -f '${CONTAINER_NAME}' >/dev/null 2>&1 || true
        rm -f '${PORT_FILE}'
        if [[ '${del_vol,,}' == 'y' ]]; then
            docker volume rm '${VOLUME_NAME}' >/dev/null 2>&1 || true
        fi
    " || return 1

    echo -e "\n ${G}✓ Kubek removed successfully.${N}"
}

check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}KUBEK${N}${C}]═[${D}SELECT 0-7${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            install_kubek
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            start_kubek
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            stop_kubek
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            restart_kubek
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            terminal_kubek
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            logs_kubek
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        7)
            uninstall_kubek
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Bye bro 👋${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-7.${N}"
            sleep 0.9
            ;;
    esac
done
