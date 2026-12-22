#!/usr/bin/env bash
# ==============================================================================
#  UMBREL (umbrelOS) DOCKER CONTROL CENTER (Ubuntu • Debian • Alpine • Fedora)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

UMBREL_PORT_FILE="/root/.umbrel_port"
CONF_FILE="/root/.spark_umbrel.conf"
CONTAINER_NAME="umbrel"
IMAGE_NAME="docker.io/dockurr/umbrel"
DEFAULT_DATA_DIR="/root/umbrel"
TMP_LOG="/tmp/.spark_umbrel_$$.log"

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

# Runtime Deploy Params
DEPLOY_PORT="80"
DEPLOY_DATA_DIR="$DEFAULT_DATA_DIR"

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
    if [[ -f "$UMBREL_PORT_FILE" ]]; then
        local p
        p=$(ascii_clean "$(cat "$UMBREL_PORT_FILE" 2>/dev/null)")
        [[ "$p" =~ ^[0-9]+$ ]] && { printf '%s' "$p"; return; }
    fi
    printf '80'
}

umbrel_exists() {
    command -v docker >/dev/null 2>&1 && docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
}

umbrel_running() {
    command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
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

install_docker() {
    if ! command -v docker >/dev/null 2>&1; then
        if command -v apk >/dev/null 2>&1; then
            apk update && apk add --no-cache docker curl || return 1
        elif command -v apt-get >/dev/null 2>&1; then
            export DEBIAN_FRONTEND=noninteractive
            apt-get update -qq && apt-get install -y -qq curl ca-certificates || return 1
            curl -fsSL https://get.docker.com | sh || return 1
        elif command -v dnf >/dev/null 2>&1; then
            dnf install -y -q curl && curl -fsSL https://get.docker.com | sh || return 1
        else
            echo "Unsupported package manager. Install Docker manually."
            return 1
        fi
    fi

    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        systemctl enable --now docker >/dev/null 2>&1 || true
    elif command -v rc-service >/dev/null 2>&1; then
        rc-update add docker default >/dev/null 2>&1 || true
        rc-service docker start >/dev/null 2>&1 || true
    elif command -v service >/dev/null 2>&1; then
        service docker start >/dev/null 2>&1 || true
    fi

    local tries=0
    while ! docker info >/dev/null 2>&1 && ((tries < 10)); do
        sleep 1
        ((tries++))
    done
    docker info >/dev/null 2>&1
}

_deploy_umbrel() {
    mkdir -p "$DEPLOY_DATA_DIR"
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    docker run -d \
        --name "$CONTAINER_NAME" \
        --pid=host \
        -p "${DEPLOY_PORT}:80" \
        -v "${DEPLOY_DATA_DIR}:/data" \
        -v "/var/run/docker.sock:/var/run/docker.sock" \
        --stop-timeout 60 \
        --restart=always \
        "$IMAGE_NAME"
}

# ==========================================================
# HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local doc_stat umb_stat umb_port
    umb_port=$(get_port)

    if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
        doc_stat="${G}Docker:ON${N}"
    else
        doc_stat="${R}Docker:OFF${N}"
    fi

    if umbrel_running; then
        umb_stat="${G}● RUNNING${N}"
    elif umbrel_exists; then
        umb_stat="${Y}● STOPPED${N}"
    else
        umb_stat="${R}○ OFF${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_center "$M" "${C}${BOLD}█ █ █▄ ▄█ █▀▄ █▀█ █▀▀ █  ${N}"
    box_center "$M" "${V}${BOLD}█ █ █ ▀ █ █▀▄ █▀▄ █▀▀ █  ${N}"
    box_center "$M" "${B}${BOLD}▀▀▀ ▀   ▀ ▀▀  ▀ ▀ ▀▀▀ ▀▀▀${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 60)); then
        box_center "$M" "${umb_stat} ${D}│${N} ${doc_stat} ${D}│${N} ${D}Port:${N} ${Y}${umb_port}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${umb_stat} ${D}│${N} ${doc_stat}" "${D}Port:${N} ${Y}${umb_port}${N}"
        box_split "$M" "${D}OS:${N} ${W}${SYS_OS}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}UMBREL CONTROL CENTER${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install Umbrel${N}" "${D}Default (80) or Custom Port${N}"
    box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start Umbrel${N}" "${D}Turn ON Container${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop Umbrel${N}" "${D}Safe Shutdown (60s timeout)${N}"
    box_split "$C" " ${B}${BOLD}[4]${N} ${B}▸${N} ${W}Restart Umbrel${N}" "${D}Reload Umbrel Service${N}"
    box_split "$C" " ${V}${BOLD}[5]${N} ${V}▸${N} ${W}Access Info & Live Logs${N}" "${D}Web URL + Container Logs${N}"
    box_split "$C" " ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Uninstall Umbrel${N}" "${D}Remove Container & Data${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Center${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# INSTALL UMBREL
# ==========================================================
install_umbrel() {
    show_header

    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}INSTALL UMBREL (umbrelOS)${N}" "${D}Port Setup${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Default Port${N}" "${C}80${N}"
    box_split "$C" " ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Custom Port${N}" "${D}e.g. 8088, 8888, 9080${N}"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Cancel${N}" "${D}Back to Main Menu${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -e " ${C}╔═[${M}${BOLD}PORT MODE${N}${C}]═[${D}SELECT 0-2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r port_choice
    printf "${N}"

    local port="80"
    case "$port_choice" in
        1)
            port="80"
            ;;
        2)
            echo -ne "\n ${C}▸ ${W}Enter Custom Port ${D}(1-65535)${W}: ${C}"
            read -r port
            printf "${N}"
            port=$(ascii_clean "$port")
            if [[ ! "$port" =~ ^[0-9]+$ ]] || ((port < 1 || port > 65535)); then
                echo -e "\n ${R}✕ Invalid port number!${N}"
                return 1
            fi
            ;;
        0|"")
            echo -e "\n ${D}○ Cancelled.${N}"
            return 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option!${N}"
            return 1
            ;;
    esac

    echo -ne "\n ${C}▸ ${W}Data Folder ${D}[Default: ${DEFAULT_DATA_DIR}]${W}: ${C}"
    read -r inp_data
    printf "${N}"
    inp_data=$(ascii_clean "${inp_data:-$DEFAULT_DATA_DIR}")
    [[ -z "$inp_data" ]] && inp_data="$DEFAULT_DATA_DIR"

    if umbrel_exists; then
        echo -ne "\n ${Y}▸ ${W}Existing '${CONTAINER_NAME}' container found. Replace it? ${D}(y/N)${W}: ${G}"
        read -r reconf
        printf "${N}"
        [[ ! "$reconf" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    fi

    if port_in_use "$port"; then
        echo -e "\n ${R}✕ Port ${port} is already in use on this server!${N}"
        echo -e " ${D}  Tip: Choose option [2] and pick a free port (e.g. 8088 or 8888).${N}"
        return 1
    fi

    DEPLOY_PORT="$port"
    DEPLOY_DATA_DIR="$inp_data"

    echo ""
    run_step 1 3 "Checking & starting Docker" install_docker || return 1
    run_step 2 3 "Pulling dockurr/umbrel image" docker pull "$IMAGE_NAME" || return 1
    run_step 3 3 "Deploying Umbrel on port ${port}" _deploy_umbrel || return 1

    echo "$port" > "$UMBREL_PORT_FILE"
    cat <<EOF > "$CONF_FILE"
UMBREL_PORT="${port}"
UMBREL_DATA_DIR="${DEPLOY_DATA_DIR}"
EOF
    chmod 600 "$CONF_FILE"

    local access_url="http://${SYS_IP}:${port}"
    [[ "$port" == "80" ]] && access_url="http://${SYS_IP}"

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ UMBREL (umbrelOS) INSTALLED SUCCESSFULLY${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Web URL   :${N} ${C}${BOLD}${access_url}${N}"
    box_row "$G" " ${C}▸${N} ${D}Data Dir  :${N} ${W}${DEPLOY_DATA_DIR}${N}"
    box_row "$G" " ${C}▸${N} ${D}Container :${N} ${W}${CONTAINER_NAME}${N} ${D}(${IMAGE_NAME})${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

start_umbrel() {
    echo ""
    if ! umbrel_exists; then
        echo -e " ${R}✕ Umbrel is not installed! Choose [1] first.${N}"
        return 1
    fi
    run_step 1 1 "Starting Umbrel" docker start "$CONTAINER_NAME"
}

stop_umbrel() {
    echo ""
    if ! umbrel_exists; then
        echo -e " ${R}✕ Umbrel is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Stopping Umbrel safely" docker stop -t 60 "$CONTAINER_NAME"
}

restart_umbrel() {
    echo ""
    if ! umbrel_exists; then
        echo -e " ${R}✕ Umbrel is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Restarting Umbrel" docker restart -t 60 "$CONTAINER_NAME"
}

show_info_and_logs() {
    show_header
    local port data_dir access_url
    port=$(get_port)
    data_dir="$DEFAULT_DATA_DIR"

    if [[ -f "$CONF_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$CONF_FILE"
        [[ -n "${UMBREL_DATA_DIR:-}" ]] && data_dir="$UMBREL_DATA_DIR"
    fi

    access_url="http://${SYS_IP}:${port}"
    [[ "$port" == "80" ]] && access_url="http://${SYS_IP}"

    echo -e " ${C}╔${HR}╗${N}"
    box_center "$C" "${W}${BOLD}UMBREL ACCESS DETAILS${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" " ${D}Web URL   :${N} ${C}${BOLD}${access_url}${N}"
    box_row "$C" " ${D}Port Map  :${N} ${Y}${port}${N} ${D}→ 80 (Container)${N}"
    box_row "$C" " ${D}Data Dir  :${N} ${W}${data_dir}${N}"
    box_row "$C" " ${D}Image     :${N} ${D}${IMAGE_NAME}${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    if ! umbrel_exists; then
        echo -e " ${R}✕ Container '${CONTAINER_NAME}' not found.${N}"
        return 1
    fi

    echo -e " ${C}▸${N} ${W}Streaming live container logs ${D}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    docker logs --tail 50 -f "$CONTAINER_NAME" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

uninstall_umbrel() {
    echo ""
    if ! umbrel_exists && [[ ! -f "$UMBREL_PORT_FILE" && ! -f "$CONF_FILE" ]]; then
        echo -e " ${Y}▸ Umbrel does not appear to be installed.${N}"
        return 0
    fi

    local data_dir="$DEFAULT_DATA_DIR"
    if [[ -f "$CONF_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$CONF_FILE"
        [[ -n "${UMBREL_DATA_DIR:-}" ]] && data_dir="$UMBREL_DATA_DIR"
    fi

    echo -ne " ${R}▸ ${W}Remove Umbrel container and port config? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    local del_data="n"
    if [[ -d "$data_dir" ]]; then
        echo -ne " ${Y}▸ ${W}Also wipe Umbrel data folder '${data_dir}'? ${D}(y/N)${W}: ${R}"
        read -r del_data
        printf "${N}"
    fi
    echo ""

    run_step 1 1 "Removing Umbrel" bash -c "
        docker rm -f '${CONTAINER_NAME}' >/dev/null 2>&1 || true
        rm -f '${UMBREL_PORT_FILE}' '${CONF_FILE}'
        if [[ '${del_data,,}' == 'y' && -n '${data_dir}' && '${data_dir}' != '/' ]]; then
            rm -rf '${data_dir}'
        fi
    " || return 1

    echo -e "\n ${G}✓ Umbrel uninstalled successfully.${N}"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}UMBREL${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            install_umbrel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            start_umbrel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            stop_umbrel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            restart_umbrel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            show_info_and_logs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            uninstall_umbrel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}UMBREL PANEL ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
