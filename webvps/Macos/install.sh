#!/usr/bin/env bash
# ==============================================================================
#  MACOS DOCKER CONTROL CENTER (dockurr/macos — Ubuntu • Debian • Alpine)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

MACOS_PORT_FILE="/root/.macos_port"
CONF_FILE="/root/.spark_macos.conf"
CONTAINER_NAME="macos"
IMAGE_NAME="docker.io/dockurr/macos"
DEFAULT_STORAGE_DIR="/root/macos"
TMP_LOG="/tmp/.spark_macos_$$.log"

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

# Supported macOS Versions (Display Name|VERSION tag)
MACOS_VERSIONS=(
    "macOS 15 Sequoia|15"
    "macOS 14 Sonoma (Default)|14"
    "macOS 13 Ventura|13"
    "macOS 12 Monterey|12"
    "macOS 11 Big Sur|11"
)

SYS_OS=""
SYS_RAM_STR=""
SYS_RAM_GB=4
SYS_DISK_FREE_GB=0
SYS_CPU_CORES=2
SYS_KVM=0
SYS_IP=""
BOX_W=68
INNER_W=66
HR=""
THIN=""

# Runtime Deploy Params
DEPLOY_VER="14"
DEPLOY_VER_NAME="macOS 14 Sonoma"
DEPLOY_PORT="8006"
DEPLOY_RAM="4G"
DEPLOY_CPU="2"
DEPLOY_DISK="64G"
DEPLOY_STORAGE="$DEFAULT_STORAGE_DIR"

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
    if [[ -f "$MACOS_PORT_FILE" ]]; then
        local p
        p=$(ascii_clean "$(cat "$MACOS_PORT_FILE" 2>/dev/null)")
        [[ "$p" =~ ^[0-9]+$ ]] && { printf '%s' "$p"; return; }
    fi
    printf '8006'
}

macos_exists() {
    command -v docker >/dev/null 2>&1 && docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
}

macos_running() {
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

    if [[ -r /proc/meminfo ]]; then
        local mem_tot_kb mem_avail_kb mem_used_gb
        mem_tot_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
        mem_avail_kb=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
        [[ -z "$mem_avail_kb" ]] && mem_avail_kb=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
        SYS_RAM_GB=$(( (mem_tot_kb + 524288) / 1048576 ))
        ((SYS_RAM_GB < 1)) && SYS_RAM_GB=1
        mem_used_gb=$(( (mem_tot_kb - mem_avail_kb) * 10 / 1048576 ))
        SYS_RAM_STR="$((mem_used_gb / 10)).$((mem_used_gb % 10))G/${SYS_RAM_GB}G"
    else
        SYS_RAM_GB=4
        SYS_RAM_STR="N/A"
    fi

    local free_kb
    free_kb=$(df -k / 2>/dev/null | awk 'NR==2 {print $4}')
    [[ "$free_kb" =~ ^[0-9]+$ ]] && SYS_DISK_FREE_GB=$((free_kb / 1048576)) || SYS_DISK_FREE_GB=0

    SYS_CPU_CORES=$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 2)
    [[ "$SYS_CPU_CORES" =~ ^[0-9]+$ ]] || SYS_CPU_CORES=2

    [[ -e /dev/kvm ]] && SYS_KVM=1 || SYS_KVM=0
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

    modprobe tun 2>/dev/null || true

    local tries=0
    while ! docker info >/dev/null 2>&1 && ((tries < 10)); do
        sleep 1
        ((tries++))
    done
    docker info >/dev/null 2>&1
}

_deploy_macos() {
    mkdir -p "$DEPLOY_STORAGE"
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true

    local args=(
        run -d
        --name "$CONTAINER_NAME"
        -e "VERSION=${DEPLOY_VER}"
        -e "RAM_SIZE=${DEPLOY_RAM}"
        -e "CPU_CORES=${DEPLOY_CPU}"
        -e "DISK_SIZE=${DEPLOY_DISK}"
        -p "${DEPLOY_PORT}:8006"
        --cap-add NET_ADMIN
        -v "${DEPLOY_STORAGE}:/storage"
        --stop-timeout 120
        --restart=always
    )

    if ((SYS_KVM == 1)); then
        args+=(--device=/dev/kvm)
    else
        args+=(-e "KVM=N")
    fi
    [[ -e /dev/net/tun ]] && args+=(--device=/dev/net/tun)

    args+=("$IMAGE_NAME")
    docker "${args[@]}"
}

# ==========================================================
# HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local doc_stat mac_stat kvm_stat mac_port
    mac_port=$(get_port)

    if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
        doc_stat="${G}Docker:ON${N}"
    else
        doc_stat="${R}Docker:OFF${N}"
    fi

    if macos_running; then
        mac_stat="${G}● RUNNING${N}"
    elif macos_exists; then
        mac_stat="${Y}● STOPPED${N}"
    else
        mac_stat="${R}○ OFF${N}"
    fi

    ((SYS_KVM == 1)) && kvm_stat="${G}KVM:ON${N}" || kvm_stat="${R}KVM:OFF${N}"

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_center "$M" "${C}${BOLD}█▄ ▄█ ▄▀█ █▀▀ █▀█ █▀▀${N}"
    box_center "$M" "${V}${BOLD}█ ▀ █ █▀█ █   █ █ ▀▀█${N}"
    box_center "$M" "${B}${BOLD}▀   ▀ ▀ ▀ ▀▀▀ ▀▀▀ ▀▀▀${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 62)); then
        box_center "$M" "${mac_stat} ${D}│${N} ${doc_stat} ${D}│${N} ${kvm_stat} ${D}│${N} ${D}Port:${N} ${Y}${mac_port}${N} ${D}│${N} ${C}${SYS_RAM_STR}${N}"
    else
        box_split "$M" "${mac_stat} ${D}│${N} ${kvm_stat}" "${D}Port:${N} ${Y}${mac_port}${N}"
        box_split "$M" "${doc_stat} ${D}│${N} ${W}${SYS_OS}${N}" "${D}RAM:${N} ${C}${SYS_RAM_STR}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}MACOS CONTROL CENTER${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install macOS${N}" "${D}macOS 11–15 • Port 8006/Custom${N}"
    box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start macOS${N}" "${D}Turn ON Container${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop macOS${N}" "${D}Safe Shutdown (120s timeout)${N}"
    box_split "$C" " ${B}${BOLD}[4]${N} ${B}▸${N} ${W}Restart macOS${N}" "${D}Reload macOS Container${N}"
    box_split "$C" " ${V}${BOLD}[5]${N} ${V}▸${N} ${W}Access Info & Live Logs${N}" "${D}Web URL + Live Boot Logs${N}"
    box_split "$C" " ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Uninstall macOS${N}" "${D}Remove Container & Storage${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Center${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# INSTALL MACOS
# ==========================================================
install_macos() {
    show_header

    if ((SYS_KVM == 0)); then
        echo -e " ${R}╔${HR}╗${N}"
        box_center "$R" "${R}${BOLD}✕ WARNING: /dev/kvm NOT DETECTED${N}"
        box_center "$R" "${D}dockurr/macos requires KVM for smooth performance.${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        echo -ne " ${Y}▸ ${W}Continue anyway without KVM? ${D}(y/N)${W}: ${R}"
        read -r cont_nokvm
        printf "${N}"
        [[ ! "$cont_nokvm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
        echo ""
    fi

    # 1. Select macOS Version
    local total=${#MACOS_VERSIONS[@]}
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT MACOS VERSION${N}" "${D}dockurr/macos${N}"
    echo -e " ${C}╠${HR}╣${N}"
    local i line v_name v_tag
    for i in "${!MACOS_VERSIONS[@]}"; do
        line="${MACOS_VERSIONS[$i]}"
        IFS='|' read -r v_name v_tag <<< "$line"
        box_split "$C" " ${G}${BOLD}[$((i + 1))]${N} ${W}${v_name}${N}" "${D}VERSION=${v_tag}${N}"
    done
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Cancel${N}" "${D}Enter = Default (14 Sonoma)${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -e " ${C}╔═[${M}${BOLD}MACOS VERSION${N}${C}]═[${D}0-${total}, Default: 2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r ver_choice
    printf "${N}"

    [[ "$ver_choice" == "0" ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
    [[ -z "$ver_choice" ]] && ver_choice="2"
    if [[ ! "$ver_choice" =~ ^[0-9]+$ ]] || ((ver_choice < 1 || ver_choice > total)); then
        echo -e "\n ${R}✕ Invalid version choice!${N}"
        return 1
    fi

    IFS='|' read -r DEPLOY_VER_NAME DEPLOY_VER <<< "${MACOS_VERSIONS[$((ver_choice - 1))]}"

    # 2. Port Choice
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}PORT CONFIGURATION${N}" "${D}Web Viewer${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Default Port${N}" "${C}8006${N}"
    box_split "$C" " ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Custom Port${N}" "${D}e.g. 8007, 8090, 9006${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select Port Option ${D}[Default: 1]${W}: ${C}"
    read -r port_choice
    printf "${N}"
    port_choice="${port_choice:-1}"

    local port="8006"
    if [[ "$port_choice" == "2" ]]; then
        echo -ne " ${C}▸ ${W}Enter Custom Port ${D}(1-65535)${W}: ${C}"
        read -r port
        printf "${N}"
        port=$(ascii_clean "$port")
        if [[ ! "$port" =~ ^[0-9]+$ ]] || ((port < 1 || port > 65535)); then
            echo -e "\n ${R}✕ Invalid port number!${N}"
            return 1
        fi
    elif [[ "$port_choice" != "1" ]]; then
        echo -e "\n ${R}✕ Invalid port option!${N}"
        return 1
    fi

    # 3. Resource & Storage Options (Smart Defaults)
    local def_ram=$((SYS_RAM_GB / 2))
    ((def_ram < 4)) && def_ram=4
    ((def_ram >= SYS_RAM_GB && SYS_RAM_GB > 1)) && def_ram=$((SYS_RAM_GB - 1))

    local def_cpu=$SYS_CPU_CORES
    ((def_cpu > 4)) && def_cpu=4
    ((def_cpu < 2)) && def_cpu=2

    local def_disk=64
    local max_disk=$((SYS_DISK_FREE_GB - 6))
    ((max_disk >= 32 && max_disk < def_disk)) && def_disk=$max_disk

    echo -e "\n ${M}━━━ Resources & Storage ${D}(Press Enter for Defaults)${M} ━━━${N}\n"

    echo -ne " ${C}▸ ${W}RAM Size in GB ${D}[Default: ${def_ram}]${W}: ${C}"
    read -r inp_ram
    printf "${N}"
    inp_ram=$(printf '%s' "${inp_ram:-$def_ram}" | tr -cd '0-9')
    [[ -z "$inp_ram" || "$inp_ram" -lt 2 ]] && inp_ram="$def_ram"

    echo -ne " ${C}▸ ${W}CPU Cores ${D}[Default: ${def_cpu}]${W}: ${C}"
    read -r inp_cpu
    printf "${N}"
    inp_cpu=$(printf '%s' "${inp_cpu:-$def_cpu}" | tr -cd '0-9')
    [[ -z "$inp_cpu" || "$inp_cpu" -lt 1 ]] && inp_cpu="$def_cpu"

    echo -ne " ${C}▸ ${W}Disk Size in GB ${D}[Default: ${def_disk}]${W}: ${C}"
    read -r inp_disk
    printf "${N}"
    inp_disk=$(printf '%s' "${inp_disk:-$def_disk}" | tr -cd '0-9')
    [[ -z "$inp_disk" || "$inp_disk" -lt 32 ]] && inp_disk="$def_disk"

    echo -ne " ${C}▸ ${W}Storage Folder ${D}[Default: ${DEFAULT_STORAGE_DIR}]${W}: ${C}"
    read -r inp_storage
    printf "${N}"
    inp_storage=$(ascii_clean "${inp_storage:-$DEFAULT_STORAGE_DIR}")
    [[ -z "$inp_storage" ]] && inp_storage="$DEFAULT_STORAGE_DIR"

    if macos_exists; then
        echo -ne "\n ${Y}▸ ${W}Existing '${CONTAINER_NAME}' container found. Replace it? ${D}(y/N)${W}: ${G}"
        read -r reconf
        printf "${N}"
        [[ ! "$reconf" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    fi

    if port_in_use "$port"; then
        echo -e "\n ${R}✕ Port ${port} is already in use! Choose another port.${N}"
        return 1
    fi

    DEPLOY_PORT="$port"
    DEPLOY_RAM="${inp_ram}G"
    DEPLOY_CPU="$inp_cpu"
    DEPLOY_DISK="${inp_disk}G"
    DEPLOY_STORAGE="$inp_storage"

    echo ""
    run_step 1 3 "Checking & starting Docker" install_docker || return 1
    run_step 2 3 "Pulling dockurr/macos image" docker pull "$IMAGE_NAME" || return 1
    run_step 3 3 "Launching ${DEPLOY_VER_NAME}" _deploy_macos || return 1

    echo "$port" > "$MACOS_PORT_FILE"
    cat <<EOF > "$CONF_FILE"
MACOS_VER="${DEPLOY_VER}"
MACOS_VER_NAME="${DEPLOY_VER_NAME}"
MACOS_PORT="${port}"
MACOS_RAM="${DEPLOY_RAM}"
MACOS_CPU="${DEPLOY_CPU}"
MACOS_DISK="${DEPLOY_DISK}"
MACOS_STORAGE="${DEPLOY_STORAGE}"
EOF
    chmod 600 "$CONF_FILE"

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ MACOS DEPLOYED SUCCESSFULLY${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Version   :${N} ${W}${BOLD}${DEPLOY_VER_NAME}${N} ${D}(${DEPLOY_RAM} RAM / ${DEPLOY_CPU} CPU / ${DEPLOY_DISK})${N}"
    box_row "$G" " ${C}▸${N} ${D}Web URL   :${N} ${C}${BOLD}http://${SYS_IP}:${port}${N}"
    box_row "$G" " ${C}▸${N} ${D}Storage   :${N} ${W}${DEPLOY_STORAGE}${N}"
    box_divider "$G"
    box_row "$G" " ${Y}▸${N} ${D}Open Web URL in browser to watch macOS recovery download & setup.${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

start_macos() {
    echo ""
    if ! macos_exists; then
        echo -e " ${R}✕ macOS is not installed! Choose [1] first.${N}"
        return 1
    fi
    run_step 1 1 "Starting macOS" docker start "$CONTAINER_NAME"
}

stop_macos() {
    echo ""
    if ! macos_exists; then
        echo -e " ${R}✕ macOS is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Stopping macOS safely" docker stop -t 120 "$CONTAINER_NAME"
}

restart_macos() {
    echo ""
    if ! macos_exists; then
        echo -e " ${R}✕ macOS is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Restarting macOS" docker restart -t 120 "$CONTAINER_NAME"
}

show_info_and_logs() {
    show_header
    local port ver_name ram cpu disk storage
    port=$(get_port)
    ver_name="macOS (VERSION=14)"
    ram="4G"; cpu="2"; disk="64G"; storage="$DEFAULT_STORAGE_DIR"

    if [[ -f "$CONF_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$CONF_FILE"
        ver_name="${MACOS_VER_NAME:-$ver_name}"
        ram="${MACOS_RAM:-$ram}"
        cpu="${MACOS_CPU:-$cpu}"
        disk="${MACOS_DISK:-$disk}"
        storage="${MACOS_STORAGE:-$storage}"
    fi

    echo -e " ${C}╔${HR}╗${N}"
    box_center "$C" "${W}${BOLD}MACOS ACCESS DETAILS${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" " ${D}Version   :${N} ${W}${ver_name}${N} ${D}(${ram}, ${cpu} CPU, ${disk})${N}"
    box_row "$C" " ${D}Web URL   :${N} ${C}${BOLD}http://${SYS_IP}:${port}${N}"
    box_row "$C" " ${D}Storage   :${N} ${W}${storage}${N}"
    box_row "$C" " ${D}Image     :${N} ${D}${IMAGE_NAME}${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    if ! macos_exists; then
        echo -e " ${R}✕ Container '${CONTAINER_NAME}' not found.${N}"
        return 1
    fi

    echo -e " ${C}▸${N} ${W}Streaming live container logs ${D}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    docker logs --tail 60 -f "$CONTAINER_NAME" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

uninstall_macos() {
    echo ""
    if ! macos_exists && [[ ! -f "$MACOS_PORT_FILE" && ! -f "$CONF_FILE" ]]; then
        echo -e " ${Y}▸ macOS does not appear to be installed.${N}"
        return 0
    fi

    local storage_dir="$DEFAULT_STORAGE_DIR"
    if [[ -f "$CONF_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$CONF_FILE"
        [[ -n "${MACOS_STORAGE:-}" ]] && storage_dir="$MACOS_STORAGE"
    fi

    echo -ne " ${R}▸ ${W}Remove macOS container and config? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    local del_storage="n"
    if [[ -d "$storage_dir" ]]; then
        echo -ne " ${Y}▸ ${W}Also wipe macOS storage folder '${storage_dir}'? ${D}(y/N)${W}: ${R}"
        read -r del_storage
        printf "${N}"
    fi
    echo ""

    run_step 1 1 "Removing macOS" bash -c "
        docker rm -f '${CONTAINER_NAME}' >/dev/null 2>&1 || true
        rm -f '${MACOS_PORT_FILE}' '${CONF_FILE}'
        if [[ '${del_storage,,}' == 'y' && -n '${storage_dir}' && '${storage_dir}' != '/' ]]; then
            rm -rf '${storage_dir}'
        fi
    " || return 1

    echo -e "\n ${G}✓ macOS uninstalled successfully.${N}"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}MACOS${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            install_macos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            start_macos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            stop_macos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            restart_macos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            show_info_and_logs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            uninstall_macos
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}MACOS PANEL ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
