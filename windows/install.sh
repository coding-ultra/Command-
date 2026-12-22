#!/usr/bin/env bash
# ==============================================================================
#  WINDOWS RDP AUTO INSTALLER & MANAGER (Ubuntu • Debian • Alpine)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_winrdp_$$.log"
CONF_FILE="$HOME/.spark_winrdp.conf"
CONTAINER_NAME="win-rdp"
VOLUME_NAME="win-rdp-data"
IMAGE_NAME="dockurr/windows:latest"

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

# Windows Versions: Display Name|dockurr VERSION tag|Min RAM (GB)|Min Disk (GB)|Category
WIN_VERSIONS=(
    "Windows 7 Ultimate|7u|2|20|Desktop"
    "Windows 8.1 Enterprise|8e|2|24|Desktop"
    "Windows 10 LTSC|10l|2|28|Desktop"
    "Windows 10 Pro|10|4|32|Desktop"
    "Windows 11 LTSC|11l|4|36|Desktop"
    "Windows 11 Pro|11|4|40|Desktop"
    "Windows Server 2012 R2|2012|2|24|Server"
    "Windows Server 2016|2016|3|30|Server"
    "Windows Server 2019|2019|4|32|Server"
    "Windows Server 2022|2022|4|36|Server"
    "Windows Server 2025|2025|4|40|Server"
)

SYS_OS_ID="unknown"
SYS_OS_NAME="Linux"
SYS_OS_SUPPORTED=0
SYS_IP=""
SYS_RAM_STR=""
SYS_RAM_GB=0
SYS_DISK_FREE_GB=0
SYS_CPU_CORES=1
SYS_KVM=0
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

# ==========================================================
# SYSTEM, OS (UBUNTU/DEBIAN/ALPINE) & HARDWARE DETECTION
# ==========================================================
get_sys_info() {
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS_ID="${ID,,}"
        local name_clean
        name_clean=$(ascii_clean "${NAME:-Linux}")
        name_clean="${name_clean%% *}"
        SYS_OS_NAME="${name_clean}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS_NAME="${name_clean} ${VERSION_ID}"
        SYS_OS_NAME="${SYS_OS_NAME:0:14}"
        case "$SYS_OS_ID" in
            ubuntu|debian|alpine) SYS_OS_SUPPORTED=1 ;;
            *)
                [[ "${ID_LIKE,,}" == *"debian"* || "${ID_LIKE,,}" == *"ubuntu"* ]] && SYS_OS_SUPPORTED=1 || SYS_OS_SUPPORTED=0
                ;;
        esac
    fi

    # POSIX-safe RAM detection (works on Ubuntu, Debian & Alpine BusyBox)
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
        SYS_RAM_GB=2
        SYS_RAM_STR="N/A"
    fi

    # POSIX-safe Free Disk (GB)
    local free_kb
    free_kb=$(df -k / 2>/dev/null | awk 'NR==2 {print $4}')
    [[ "$free_kb" =~ ^[0-9]+$ ]] && SYS_DISK_FREE_GB=$((free_kb / 1048576)) || SYS_DISK_FREE_GB=0

    # CPU cores
    SYS_CPU_CORES=$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 1)
    [[ "$SYS_CPU_CORES" =~ ^[0-9]+$ ]] || SYS_CPU_CORES=1

    # KVM check
    if [[ -e /dev/kvm ]]; then
        SYS_KVM=1
    else
        SYS_KVM=0
    fi

    # Public/Local IP (works on Alpine & Ubuntu/Debian)
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        if [[ -z "$SYS_IP" ]] && command -v ip >/dev/null 2>&1; then
            SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -i 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi
}

# Returns: 0 = Ready (OK), 1 = Runnable w/o KVM (Slow), 2 = Insufficient RAM/Disk
version_compat_code() {
    local min_ram="$1" min_disk="$2"
    if ((SYS_RAM_GB < min_ram || SYS_DISK_FREE_GB < min_disk)); then
        return 2
    elif ((SYS_KVM == 0)); then
        return 1
    else
        return 0
    fi
}

version_compat_badge() {
    local min_ram="$1" min_disk="$2"
    local rc=0
    version_compat_code "$min_ram" "$min_disk" || rc=$?
    case "$rc" in
        0) printf '%s' "${G}● OK${N}" ;;
        1) printf '%s' "${Y}▲ NO-KVM${N}" ;;
        *) printf '%s' "${R}✕ LOW${N}" ;;
    esac
}

rdp_exists() {
    command -v docker >/dev/null 2>&1 && docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
}

rdp_running() {
    command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$CONTAINER_NAME"
}

docker_daemon_running() {
    command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1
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

install_docker_for_os() {
    if ! command -v docker >/dev/null 2>&1; then
        if [[ "$SYS_OS_ID" == "alpine" ]] || command -v apk >/dev/null 2>&1; then
            apk update && apk add --no-cache docker curl iproute2 || return 1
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

    # Start Docker daemon (systemd on Ubuntu/Debian, OpenRC on Alpine)
    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        systemctl enable --now docker >/dev/null 2>&1 || true
    elif command -v rc-service >/dev/null 2>&1; then
        rc-update add docker default >/dev/null 2>&1 || true
        rc-service docker start >/dev/null 2>&1 || true
    elif command -v service >/dev/null 2>&1; then
        service docker start >/dev/null 2>&1 || true
    fi

    # Ensure TUN module if available
    modprobe tun 2>/dev/null || true

    # Wait briefly for Docker socket
    local tries=0
    while ! docker info >/dev/null 2>&1 && ((tries < 10)); do
        sleep 1
        ((tries++))
    done
    docker info >/dev/null 2>&1
}

# ==========================================================
# HEADER & MAIN MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local rdp_stat kvm_stat
    if rdp_running; then
        rdp_stat="${G}● RUNNING${N}"
    elif rdp_exists; then
        rdp_stat="${Y}● STOPPED${N}"
    else
        rdp_stat="${R}○ OFF${N}"
    fi

    if ((SYS_KVM == 1)); then
        kvm_stat="${G}KVM:ON${N}"
    else
        kvm_stat="${Y}KVM:OFF${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 46)); then
        box_center "$M" "${C}${BOLD}█   █ ▀█▀ █▄ █ █▀▄ █▀█ █   █ █▀▀   █▀█ █▀▄ █▀█${N}"
        box_center "$M" "${V}${BOLD}█ █ █  █  █ ▀█ █ █ █ █ █ █ █ ▀▀█   █▀▄ █ █ █▀▀${N}"
        box_center "$M" "${B}${BOLD}▀▄▀▄▀ ▀▀▀ ▀  ▀ ▀▀  ▀▀▀ ▀▄▀▄▀ ▀▀▀   ▀ ▀ ▀▀  ▀  ${N}"
    else
        box_center "$M" "${C}${BOLD}WINDOWS RDP${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 62)); then
        box_center "$M" "${rdp_stat} ${D}│${N} ${W}${SYS_OS_NAME}${N} ${D}│${N} ${kvm_stat} ${D}│${N} ${C}${SYS_RAM_STR}${N} ${D}│${N} ${Y}${SYS_DISK_FREE_GB}G Free${N}"
    else
        box_split "$M" "${rdp_stat} ${D}│${N} ${kvm_stat}" "${W}${SYS_OS_NAME}${N}"
        box_split "$M" "${D}RAM:${N} ${C}${SYS_RAM_STR}${N}" "${D}Disk:${N} ${Y}${SYS_DISK_FREE_GB}G Free${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}WINDOWS RDP CONTROL${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install Windows RDP${N}" "${D}Win 7/8.1/10/11 & Server${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Check Available Versions${N}" "${D}OS, KVM, RAM & Disk Scan${N}"
    box_split "$C" " ${G}${BOLD}[3]${N} ${G}▸${N} ${W}Start Windows RDP${N}" "${D}docker start ${CONTAINER_NAME}${N}"
    box_split "$C" " ${Y}${BOLD}[4]${N} ${Y}▸${N} ${W}Stop Windows RDP${N}" "${D}docker stop ${CONTAINER_NAME}${N}"
    box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Restart Windows RDP${N}" "${D}docker restart ${CONTAINER_NAME}${N}"
    box_split "$C" " ${V}${BOLD}[6]${N} ${V}▸${N} ${W}Connection Info & Logs${N}" "${D}RDP/VNC Login + Live Logs${N}"
    box_split "$C" " ${R}${BOLD}[7]${N} ${R}▸${N} ${W}Uninstall Windows RDP${N}" "${D}Remove Container & Disk${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Panel${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# SYSTEM & AVAILABLE VERSIONS SCANNER
# ==========================================================
show_compatibility_report() {
    show_header
    local os_badge kvm_badge ready_cnt=0 slow_cnt=0 low_cnt=0

    if ((SYS_OS_SUPPORTED == 1)); then
        os_badge="${G}● SUPPORTED (${SYS_OS_NAME})${N}"
    else
        os_badge="${Y}▲ UNTESTED (${SYS_OS_NAME})${N}"
    fi

    if ((SYS_KVM == 1)); then
        kvm_badge="${G}● ENABLED (/dev/kvm)${N}"
    else
        kvm_badge="${Y}▲ DISABLED (Software Emulation)${N}"
    fi

    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}SYSTEM & VERSION AVAILABILITY${N}" "${D}Ubuntu/Debian/Alpine${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_row "$V" " ${D}Host OS   :${N} ${os_badge}"
    box_row "$V" " ${D}KVM Accel :${N} ${kvm_badge}"
    box_row "$V" " ${D}Hardware  :${N} ${C}${SYS_CPU_CORES} vCPU${N} ${D}│${N} ${C}${SYS_RAM_GB} GB RAM${N} ${D}│${N} ${Y}${SYS_DISK_FREE_GB} GB Free Disk${N}"
    echo -e " ${V}╠${HR}╣${N}"

    local i line v_name v_tag v_ram v_disk v_cat badge rc
    for i in "${!WIN_VERSIONS[@]}"; do
        line="${WIN_VERSIONS[$i]}"
        IFS='|' read -r v_name v_tag v_ram v_disk v_cat <<< "$line"
        rc=0
        version_compat_code "$v_ram" "$v_disk" || rc=$?
        case "$rc" in
            0) ((ready_cnt++)) ;;
            1) ((slow_cnt++)) ;;
            *) ((low_cnt++)) ;;
        esac
        badge=$(version_compat_badge "$v_ram" "$v_disk")
        box_split "$V" " ${C}$(printf '%02d' $((i + 1)))${N} ${W}${v_name}${N}" "${D}${v_ram}G/${v_disk}G${N} ${badge}"
    done

    echo -e " ${V}╠${HR}╣${N}"
    box_center "$V" "${G}● Ready: ${ready_cnt}${N}  ${D}│${N}  ${Y}▲ No-KVM: ${slow_cnt}${N}  ${D}│${N}  ${R}✕ Low Spec: ${low_cnt}${N}"
    echo -e " ${V}╚${HR}╝${N}\n"
}

# ==========================================================
# INSTALL WINDOWS RDP (MULTI-VERSION SELECTOR)
# ==========================================================
install_windows_rdp() {
    show_header
    local total=${#WIN_VERSIONS[@]}

    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT WINDOWS VERSION${N}" "${D}OS: ${SYS_OS_NAME}${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"

    local i line v_name v_tag v_ram v_disk v_cat badge num
    for i in "${!WIN_VERSIONS[@]}"; do
        line="${WIN_VERSIONS[$i]}"
        IFS='|' read -r v_name v_tag v_ram v_disk v_cat <<< "$line"
        num=$(printf '%02d' $((i + 1)))
        badge=$(version_compat_badge "$v_ram" "$v_disk")
        if ((INNER_W >= 54)); then
            box_split "$C" " ${G}${BOLD}[${num}]${N} ${W}${v_name}${N}" "${D}Min ${v_ram}G/${v_disk}G${N}  ${badge}"
        else
            box_split "$C" " ${G}${BOLD}[${num}]${N} ${W}${v_name}${N}" "${badge}"
        fi
    done

    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${G}●${D}=OK ${Y}▲${D}=NoKVM ${R}✕${D}=Low${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -e " ${C}╔═[${M}${BOLD}SELECT OS${N}${C}]═[${D}0-${total}${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r v_opt
    printf "${N}"

    [[ "$v_opt" == "0" || -z "$v_opt" ]] && return 0
    if [[ ! "$v_opt" =~ ^[0-9]+$ ]] || ((10#$v_opt < 1 || 10#$v_opt > total)); then
        echo -e "\n ${R}✕ Invalid version selection!${N}"
        return 1
    fi

    local idx=$((10#$v_opt - 1))
    IFS='|' read -r v_name v_tag v_ram v_disk v_cat <<< "${WIN_VERSIONS[$idx]}"

    local rc=0
    version_compat_code "$v_ram" "$v_disk" || rc=$?
    if ((rc == 2)); then
        echo -e "\n ${R}▸ WARNING:${N} ${W}${v_name} recommends at least ${Y}${v_ram}G RAM${W} & ${Y}${v_disk}G Free Disk${W}.${N}"
        echo -e " ${D}  Your VPS currently has ${SYS_RAM_GB}G RAM and ${SYS_DISK_FREE_GB}G Free Disk.${N}"
        echo -ne " ${Y}▸ ${W}Continue anyway? ${D}(y/N)${W}: ${R}"
        read -r force_low
        printf "${N}"
        [[ ! "$force_low" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
    elif ((rc == 1)); then
        echo -e "\n ${Y}▸ NOTE:${N} ${W}/dev/kvm not detected. Running in software emulation mode (slower).${N}"
    fi

    # Smart Defaults based on Host Resources
    local def_ram=$((SYS_RAM_GB / 2))
    ((def_ram < v_ram)) && def_ram=$v_ram
    ((def_ram >= SYS_RAM_GB && SYS_RAM_GB > 1)) && def_ram=$((SYS_RAM_GB - 1))
    ((def_ram < 1)) && def_ram=1

    local def_cpu=$((SYS_CPU_CORES))
    ((def_cpu > 4)) && def_cpu=4
    ((def_cpu < 1)) && def_cpu=1

    local def_disk="$v_disk"
    local max_safe_disk=$((SYS_DISK_FREE_GB - 4))
    ((max_safe_disk >= 20 && def_disk > max_safe_disk)) && def_disk=$max_safe_disk

    echo -e "\n ${M}━━━ Configuring ${W}${BOLD}${v_name}${N} ${D}(Tag: ${v_tag})${M} ━━━${N}\n"

    echo -ne " ${C}▸ ${W}RAM Size in GB ${D}[Default: ${def_ram}]${W}: ${C}"
    read -r inp_ram
    printf "${N}"
    inp_ram=$(ascii_clean "${inp_ram:-$def_ram}")
    inp_ram="${inp_ram//[^0-9]/}"
    [[ -z "$inp_ram" || "$inp_ram" -lt 1 ]] && inp_ram="$def_ram"

    echo -ne " ${C}▸ ${W}CPU Cores ${D}[Default: ${def_cpu}]${W}: ${C}"
    read -r inp_cpu
    printf "${N}"
    inp_cpu=$(ascii_clean "${inp_cpu:-$def_cpu}")
    inp_cpu="${inp_cpu//[^0-9]/}"
    [[ -z "$inp_cpu" || "$inp_cpu" -lt 1 ]] && inp_cpu="$def_cpu"

    echo -ne " ${C}▸ ${W}Disk Size in GB ${D}[Default: ${def_disk}]${W}: ${C}"
    read -r inp_disk
    printf "${N}"
    inp_disk=$(ascii_clean "${inp_disk:-$def_disk}")
    inp_disk="${inp_disk//[^0-9]/}"
    [[ -z "$inp_disk" || "$inp_disk" -lt 16 ]] && inp_disk="$def_disk"

    echo -ne " ${C}▸ ${W}RDP Username ${D}[Default: Admin]${W}: ${C}"
    read -r inp_user
    printf "${N}"
    inp_user=$(ascii_clean "${inp_user:-Admin}")
    [[ -z "$inp_user" || "${inp_user,,}" == "administrator" ]] && inp_user="Admin"

    echo -ne " ${C}▸ ${W}RDP Password ${D}[Default: Skanet@123]${W}: ${C}"
    read -r inp_pass
    printf "${N}"
    inp_pass=$(ascii_clean "${inp_pass:-Skanet@123}")
    [[ -z "$inp_pass" ]] && inp_pass="Skanet@123"

    echo -ne " ${C}▸ ${W}RDP Port ${D}[Default: 3389]${W}: ${C}"
    read -r rdp_port
    printf "${N}"
    rdp_port=$(ascii_clean "${rdp_port:-3389}")
    [[ ! "$rdp_port" =~ ^[0-9]+$ || "$rdp_port" -lt 1 || "$rdp_port" -gt 65535 ]] && rdp_port="3389"

    echo -ne " ${C}▸ ${W}Web VNC Port ${D}[Default: 8006]${W}: ${C}"
    read -r web_port
    printf "${N}"
    web_port=$(ascii_clean "${web_port:-8006}")
    [[ ! "$web_port" =~ ^[0-9]+$ || "$web_port" -lt 1 || "$web_port" -gt 65535 ]] && web_port="8006"

    if rdp_exists; then
        echo -ne "\n ${Y}▸ ${W}Existing '${CONTAINER_NAME}' container found. Replace it? ${D}(y/N)${W}: ${G}"
        read -r reconf
        printf "${N}"
        [[ ! "$reconf" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    fi

    if port_in_use "$rdp_port"; then
        echo -e "\n ${R}✕ RDP Port ${rdp_port} is already in use! Choose another port.${N}"
        return 1
    fi
    if port_in_use "$web_port"; then
        echo -e "\n ${R}✕ Web VNC Port ${web_port} is already in use! Choose another port.${N}"
        return 1
    fi

    echo ""
    run_step 1 3 "Setting up Docker (${SYS_OS_NAME})" install_docker_for_os || return 1
    run_step 2 3 "Pulling Windows RDP image" docker pull "$IMAGE_NAME" || return 1

    # Build docker run command
    local docker_args=(
        run -d
        --name "$CONTAINER_NAME"
        --restart unless-stopped
        --stop-timeout 120
        --cap-add NET_ADMIN
        -p "${web_port}:8006"
        -p "${rdp_port}:3389/tcp"
        -p "${rdp_port}:3389/udp"
        -v "${VOLUME_NAME}:/storage"
        -e "VERSION=${v_tag}"
        -e "RAM_SIZE=${inp_ram}G"
        -e "CPU_CORES=${inp_cpu}"
        -e "DISK_SIZE=${inp_disk}G"
        -e "USERNAME=${inp_user}"
        -e "PASSWORD=${inp_pass}"
    )

    if ((SYS_KVM == 1)); then
        docker_args+=(--device /dev/kvm)
    else
        docker_args+=(-e "KVM=N")
    fi
    [[ -e /dev/net/tun ]] && docker_args+=(--device /dev/net/tun)
    docker_args+=("$IMAGE_NAME")

    run_step 3 3 "Launching ${v_name}" bash -c "
        docker volume create '${VOLUME_NAME}' >/dev/null 2>&1 || true
        docker $(printf '%q ' "${docker_args[@]}")
    " || return 1

    cat <<EOF > "$CONF_FILE"
WIN_NAME="${v_name}"
WIN_TAG="${v_tag}"
WIN_RAM="${inp_ram}G"
WIN_CPU="${inp_cpu}"
WIN_DISK="${inp_disk}G"
WIN_USER="${inp_user}"
WIN_PASS="${inp_pass}"
RDP_PORT="${rdp_port}"
WEB_PORT="${web_port}"
EOF
    chmod 600 "$CONF_FILE"

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ WINDOWS RDP DEPLOYED${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}OS Version :${N} ${W}${BOLD}${v_name}${N} ${D}(${inp_ram}G RAM / ${inp_cpu} CPU / ${inp_disk}G Disk)${N}"
    box_row "$G" " ${C}▸${N} ${D}Web Viewer :${N} ${C}${BOLD}http://${SYS_IP}:${web_port}${N}"
    box_row "$G" " ${C}▸${N} ${D}RDP Client :${N} ${W}${BOLD}${SYS_IP}:${rdp_port}${N}"
    box_row "$G" " ${C}▸${N} ${D}Username   :${N} ${G}${inp_user}${N}   ${D}Password:${N} ${Y}${inp_pass}${N}"
    box_divider "$G"
    box_row "$G" " ${Y}▸${N} ${D}First boot downloads & installs Windows automatically (watch Web Viewer).${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

start_rdp() {
    echo ""
    if ! rdp_exists; then
        echo -e " ${R}✕ Windows RDP is not installed! Choose [1] first.${N}"
        return 1
    fi
    run_step 1 1 "Starting Windows RDP" docker start "$CONTAINER_NAME"
}

stop_rdp() {
    echo ""
    if ! rdp_exists; then
        echo -e " ${R}✕ Windows RDP is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Stopping Windows RDP" docker stop -t 60 "$CONTAINER_NAME"
}

restart_rdp() {
    echo ""
    if ! rdp_exists; then
        echo -e " ${R}✕ Windows RDP is not installed!${N}"
        return 1
    fi
    run_step 1 1 "Restarting Windows RDP" docker restart -t 60 "$CONTAINER_NAME"
}

show_info_and_logs() {
    show_header
    if [[ -f "$CONF_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$CONF_FILE"
        echo -e " ${C}╔${HR}╗${N}"
        box_center "$C" "${W}${BOLD}WINDOWS RDP CONNECTION DETAILS${N}"
        echo -e " ${C}╠${HR}╣${N}"
        box_row "$C" " ${D}OS Version :${N} ${W}${WIN_NAME:-Unknown}${N} ${D}(${WIN_RAM:-?}, ${WIN_CPU:-?} CPU, ${WIN_DISK:-?})${N}"
        box_row "$C" " ${D}Web Viewer :${N} ${C}http://${SYS_IP}:${WEB_PORT:-8006}${N}"
        box_row "$C" " ${D}RDP Host   :${N} ${W}${SYS_IP}:${RDP_PORT:-3389}${N}"
        box_row "$C" " ${D}Login      :${N} ${G}${WIN_USER:-Admin}${N} ${D}/${N} ${Y}${WIN_PASS:-N/A}${N}"
        echo -e " ${C}╚${HR}╝${N}\n"
    else
        echo -e " ${Y}▸ No saved RDP config found yet.${N}\n"
    fi

    if ! rdp_exists; then
        echo -e " ${R}✕ Container '${CONTAINER_NAME}' not found.${N}"
        return 1
    fi

    echo -e " ${C}▸${N} ${W}Streaming live container logs ${D}(Press Ctrl+C to return to menu)...${N}\n"
    trap 'echo ""' INT
    docker logs --tail 60 -f "$CONTAINER_NAME" || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

uninstall_rdp() {
    echo ""
    if ! rdp_exists && [[ ! -f "$CONF_FILE" ]]; then
        echo -e " ${Y}▸ Windows RDP does not appear to be installed.${N}"
        return 0
    fi

    echo -ne " ${R}▸ ${W}Remove Windows RDP container? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    echo -ne " ${Y}▸ ${W}Also wipe Windows virtual disk volume '${VOLUME_NAME}'? ${D}(y/N)${W}: ${R}"
    read -r del_vol
    printf "${N}\n"

    run_step 1 1 "Removing Windows RDP" bash -c "
        docker rm -f '${CONTAINER_NAME}' >/dev/null 2>&1 || true
        rm -f '${CONF_FILE}'
        if [[ '${del_vol,,}' == 'y' ]]; then
            docker volume rm '${VOLUME_NAME}' >/dev/null 2>&1 || true
        fi
    " || return 1

    echo -e "\n ${G}✓ Windows RDP uninstalled successfully.${N}"
}

# ==========================================================
# INITIALIZE & MAIN LOOP
# ==========================================================
check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}WIN RDP${N}${C}]═[${D}SELECT 0-7${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            install_windows_rdp
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            show_compatibility_report
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            start_rdp
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            stop_rdp
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            restart_rdp
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            show_info_and_logs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        7)
            uninstall_rdp
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}WINDOWS RDP PANEL ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-7.${N}"
            sleep 0.9
            ;;
    esac
done
