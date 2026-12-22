#!/usr/bin/env bash
# ==============================================================================
#  IDX & QEMU MULTI-VM CONTROL CENTER (KVM • Pure QEMU No-KVM • noVNC Daemon)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

export PATH="$HOME/.local/bin:$PATH"

VM_DIR="${VM_DIR:-$HOME/vms}"
TMP_LOG="/tmp/.spark_vmhub_$$.log"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG" "$VM_DIR/.user-data.$$" "$VM_DIR/.meta-data.$$"
}

handle_interrupt() {
    cleanup
    echo ""
    echo -e " \e[96m▸\e[0m \e[92mSession closed — background VMs & noVNC services keep running.\e[0m\n"
    exit 0
}
trap 'handle_interrupt' INT TERM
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

# System Info Cache
SYS_OS="Linux"
SYS_IP=""
SYS_RAM_STR="N/A"
SYS_CPUS=1
KVM_AVAILABLE=0
BOX_W=68
INNER_W=66
HR=""
THIN=""

# Ordered OS List (Display Name -> OS_TYPE|CODENAME|URL|DEF_HOST|DEF_USER|DEF_PASS)
OS_KEYS=(
    "Ubuntu 24.04 LTS"
    "Ubuntu 22.04 LTS"
    "Ubuntu 20.04 LTS"
    "Ubuntu 18.04 LTS"
    "Debian 13 (Trixie)"
    "Debian 12 (Bookworm)"
    "Debian 11 (Bullseye)"
    "Debian 10 (Buster)"
    "Fedora 40"
    "Fedora 39"
    "CentOS Stream 9"
    "AlmaLinux 9"
    "Rocky Linux 9"
    "Proxmox VE 8 (ISO)"
)

declare -A OS_OPTIONS=(
    ["Ubuntu 24.04 LTS"]="ubuntu|noble|https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img|ubuntu24|ubuntu|ubuntu"
    ["Ubuntu 22.04 LTS"]="ubuntu|jammy|https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img|ubuntu22|ubuntu|ubuntu"
    ["Ubuntu 20.04 LTS"]="ubuntu|focal|https://cloud-images.ubuntu.com/focal/current/focal-server-cloudimg-amd64.img|ubuntu20|ubuntu|ubuntu"
    ["Ubuntu 18.04 LTS"]="ubuntu|bionic|https://cloud-images.ubuntu.com/bionic/current/bionic-server-cloudimg-amd64.img|ubuntu18|ubuntu|ubuntu"
    ["Debian 13 (Trixie)"]="debian|trixie|https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2|debian13|debian|debian"
    ["Debian 12 (Bookworm)"]="debian|bookworm|https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-generic-amd64.qcow2|debian12|debian|debian"
    ["Debian 11 (Bullseye)"]="debian|bullseye|https://cloud.debian.org/images/cloud/bullseye/latest/debian-11-generic-amd64.qcow2|debian11|debian|debian"
    ["Debian 10 (Buster)"]="debian|buster|https://cloud.debian.org/images/cloud/buster/latest/debian-10-generic-amd64.qcow2|debian10|debian|debian"
    ["Fedora 40"]="fedora|40|https://download.fedoraproject.org/pub/fedora/linux/releases/40/Cloud/x86_64/images/Fedora-Cloud-Base-40-1.14.x86_64.qcow2|fedora40|fedora|fedora"
    ["Fedora 39"]="fedora|39|https://download.fedoraproject.org/pub/fedora/linux/releases/39/Cloud/x86_64/images/Fedora-Cloud-Base-39-1.5.x86_64.qcow2|fedora39|fedora|fedora"
    ["CentOS Stream 9"]="centos|stream9|https://cloud.centos.org/centos/9-stream/x86_64/images/CentOS-Stream-GenericCloud-9-latest.x86_64.qcow2|centos9|centos|centos"
    ["AlmaLinux 9"]="almalinux|9|https://repo.almalinux.org/almalinux/9/cloud/x86_64/images/AlmaLinux-9-GenericCloud-latest.x86_64.qcow2|almalinux9|alma|alma"
    ["Rocky Linux 9"]="rockylinux|9|https://download.rockylinux.org/pub/rocky/9/images/x86_64/Rocky-9-GenericCloud.latest.x86_64.qcow2|rocky9|rocky|rocky"
    ["Proxmox VE 8 (ISO)"]="proxmox|8|https://enterprise.proxmox.com/iso/proxmox-ve_8.4-1.iso|proxmox8|root|proxmox"
)

# Ordered CPU Models
CPU_KEYS=(
    "Host CPU (Passthrough)"
    "QEMU Default (qemu64)"
    "AMD Ryzen 9 7950X3D"
    "AMD Ryzen 9 7950X"
    "AMD Ryzen 9 5950X"
    "AMD Ryzen 7 7800X3D"
    "AMD Ryzen 5 7600X"
    "AMD Threadripper PRO 5995WX"
    "AMD EPYC 9654"
    "AMD EPYC 9554"
    "AMD EPYC 7763"
    "Intel Core i9-14900K"
    "Intel Core i9-13900K"
    "Intel Core i7-14700K"
    "Intel Xeon Platinum 8480+"
    "Intel Xeon Gold 6348"
    "Intel Xeon E5-2690 v4"
    "Custom CPU Model"
)

declare -A CPU_MODELS=(
    ["Host CPU (Passthrough)"]="host"
    ["QEMU Default (qemu64)"]="qemu64"
    ["AMD Ryzen 9 7950X3D"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 7950X3D 16-Core Processor"
    ["AMD Ryzen 9 7950X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 7950X 16-Core Processor"
    ["AMD Ryzen 9 5950X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 5950X 16-Core Processor"
    ["AMD Ryzen 7 7800X3D"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 7 7800X3D 8-Core Processor"
    ["AMD Ryzen 5 7600X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 5 7600X 6-Core Processor"
    ["AMD Threadripper PRO 5995WX"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen Threadripper PRO 5995WX 64-Cores"
    ["AMD EPYC 9654"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 9654 96-Core Processor"
    ["AMD EPYC 9554"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 9554 64-Core Processor"
    ["AMD EPYC 7763"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 7763 64-Core Processor"
    ["Intel Core i9-14900K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i9-14900K"
    ["Intel Core i9-13900K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i9-13900K"
    ["Intel Core i7-14700K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i7-14700K"
    ["Intel Xeon Platinum 8480+"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon Platinum 8480+"
    ["Intel Xeon Gold 6348"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon Gold 6348"
    ["Intel Xeon E5-2690 v4"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon E5-2690 v4"
    ["Custom CPU Model"]="custom"
)

# ==========================================================
# UI & HELPER FUNCTIONS (SPARK TECH | SKA)
# ==========================================================
run_priv() {
    if [[ "$EUID" -eq 0 ]]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        "$@"
    fi
}

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

sed_escape() {
    printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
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
    local esc=$'\033' plain len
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

run_step() {
    local current=$1 total=$2 label=$3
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
            tail -n 8 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

# ==========================================================
# SYSTEM & DEPENDENCY CHECKS
# ==========================================================
check_kvm_support() {
    if [[ -e /dev/kvm && -r /dev/kvm && -w /dev/kvm ]]; then
        if grep -qE 'vmx|svm' /proc/cpuinfo 2>/dev/null || [[ -c /dev/kvm ]]; then
            KVM_AVAILABLE=1
            return 0
        fi
    fi
    KVM_AVAILABLE=0
    return 1
}

get_sys_info() {
    check_kvm_support || true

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
        local tot avail used_t tot_g
        tot=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
        avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
        [[ -z "$avail" ]] && avail=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
        tot_g=$(( (tot + 524288) / 1048576 ))
        ((tot_g < 1)) && tot_g=1
        used_t=$(( (tot - avail) * 10 / 1048576 ))
        SYS_RAM_STR="$((used_t / 10)).$((used_t % 10))G/${tot_g}G"
    fi

    SYS_CPUS=$(nproc 2>/dev/null || echo 1)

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
}

check_port_available() {
    local port="$1"
    if command -v ss >/dev/null 2>&1; then
        ss -tuln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)" && return 1
    elif command -v netstat >/dev/null 2>&1; then
        netstat -tuln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)" && return 1
    fi
    return 0
}

find_available_port() {
    local p="$1" max="$2"
    while ((p <= max)); do
        check_port_available "$p" && { printf '%s' "$p"; return 0; }
        ((p++))
    done
    printf '%s' "$1"
}

normalize_disk_size() {
    local s="$1"
    [[ "$s" =~ ^[0-9]+$ ]] && printf '%sG' "$s" || printf '%s' "${s^^}"
}

validate_input() {
    local type="$1" val="$2"
    case "$type" in
        number) [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] ;;
        size)   [[ "$val" =~ ^[0-9]+[GMTgmt]$ ]] ;;
        port)   [[ "$val" =~ ^[0-9]+$ && "$val" -ge 1024 && "$val" -le 65535 ]] ;;
        name)   [[ "$val" =~ ^[a-zA-Z0-9_-]+$ ]] ;;
        user)   [[ "$val" =~ ^[a-z_][a-z0-9_-]*$ ]] ;;
        *)      return 0 ;;
    esac
}

check_and_install_deps() {
    local deps=("qemu-system-x86_64" "qemu-img" "wget" "cloud-localds" "openssl")
    local missing=() d
    for d in "${deps[@]}"; do
        command -v "$d" >/dev/null 2>&1 || missing+=("$d")
    done
    ((${#missing[@]} == 0)) && return 0

    echo -e "\n ${Y}▸ Missing QEMU tools: ${W}${missing[*]}${N}"
    echo -ne " ${C}▸ Auto-install required packages now? ${D}(Y/n)${W}: ${G}"
    read -r inst_dep
    printf "${N}\n"
    if [[ "$inst_dep" =~ ^[Nn]$ ]]; then
        echo -e " ${D}  Tip: On Google IDX, run option [8] IDX Tool Setup and rebuild workspace.${N}"
        return 1
    fi

    if command -v apt-get >/dev/null 2>&1; then
        run_step 1 1 "Installing QEMU & cloud-utils (APT)" bash -c "
            $( [[ $EUID -eq 0 ]] && echo "" || echo "sudo" ) env DEBIAN_FRONTEND=noninteractive apt-get update -qq &&
            $( [[ $EUID -eq 0 ]] && echo "" || echo "sudo" ) env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq qemu-system-x86 qemu-utils cloud-image-utils wget openssl lsof curl
        "
    elif command -v dnf >/dev/null 2>&1; then
        run_step 1 1 "Installing QEMU & cloud-utils (DNF)" run_priv dnf install -y -q qemu-system-x86 qemu-img cloud-utils wget openssl lsof curl
    elif command -v pacman >/dev/null 2>&1; then
        run_step 1 1 "Installing QEMU & cloud-utils (Pacman)" run_priv pacman -Sy --noconfirm qemu-full cloud-image-utils wget openssl lsof curl
    else
        echo -e " ${R}✕ Unsupported package manager. Install: qemu-system-x86_64, qemu-img, cloud-localds, wget, openssl${N}"
        return 1
    fi
}

# ==========================================================
# VM CONFIG & PROCESS HELPERS
# ==========================================================
get_vm_list() {
    [[ -d "$VM_DIR" ]] || return 0
    find "$VM_DIR" -maxdepth 1 -name "*.conf" -type f -exec basename {} .conf \; 2>/dev/null | sort
}

load_vm_config() {
    local vm_name="$1"
    local cf="$VM_DIR/$vm_name.conf"
    [[ -f "$cf" ]] || { echo -e " ${R}✕ Config not found for '$vm_name'.${N}"; return 1; }

    unset VM_NAME OS_TYPE CODENAME IMG_URL HOSTNAME USERNAME PASSWORD
    unset DISK_SIZE MEMORY CPUS SSH_PORT GUI_MODE PORT_FORWARDS IMG_FILE SEED_FILE CREATED
    unset CPU_MODEL CUSTOM_CPU_STRING VNC_PORT NOVNC_PORT VNC_USERNAME VNC_PASSWORD
    unset SMBIOS_MANUFACTURER SMBIOS_PRODUCT SMBIOS_VERSION AUTOSTART ENGINE_MODE RUN_MODE

    # shellcheck disable=SC1090
    source "$cf" 2>/dev/null || return 1
    CPU_MODEL="${CPU_MODEL:-Host CPU (Passthrough)}"
    ENGINE_MODE="${ENGINE_MODE:-auto}"
    RUN_MODE="${RUN_MODE:-daemon}"
    SMBIOS_MANUFACTURER="${SMBIOS_MANUFACTURER:-SPARK-VM}"
    SMBIOS_PRODUCT="${SMBIOS_PRODUCT:-QEMU-VPS}"
    SMBIOS_VERSION="${SMBIOS_VERSION:-1.0}"
    AUTOSTART="${AUTOSTART:-false}"
    return 0
}

save_vm_config() {
    mkdir -p "$VM_DIR"
    local cf="$VM_DIR/$VM_NAME.conf"
    local cpu_str="${CPU_MODELS[$CPU_MODEL]:-$CUSTOM_CPU_STRING}"
    [[ -z "$cpu_str" ]] && cpu_str="host"

    cat <<EOF > "$cf"
VM_NAME="${VM_NAME}"
OS_TYPE="${OS_TYPE}"
CODENAME="${CODENAME}"
IMG_URL="${IMG_URL}"
HOSTNAME="${HOSTNAME}"
USERNAME="${USERNAME}"
PASSWORD="${PASSWORD}"
DISK_SIZE="${DISK_SIZE}"
MEMORY="${MEMORY}"
CPUS="${CPUS}"
SSH_PORT="${SSH_PORT}"
GUI_MODE="${GUI_MODE:-false}"
VNC_PORT="${VNC_PORT:-}"
NOVNC_PORT="${NOVNC_PORT:-}"
VNC_USERNAME="${VNC_USERNAME:-}"
VNC_PASSWORD="${VNC_PASSWORD:-}"
PORT_FORWARDS="${PORT_FORWARDS:-}"
IMG_FILE="${IMG_FILE}"
SEED_FILE="${SEED_FILE}"
CREATED="${CREATED}"
CPU_MODEL="${CPU_MODEL}"
CUSTOM_CPU_STRING="${cpu_str}"
SMBIOS_MANUFACTURER="${SMBIOS_MANUFACTURER:-SPARK-VM}"
SMBIOS_PRODUCT="${SMBIOS_PRODUCT:-QEMU-VPS}"
SMBIOS_VERSION="${SMBIOS_VERSION:-1.0}"
ENGINE_MODE="${ENGINE_MODE:-auto}"
RUN_MODE="${RUN_MODE:-daemon}"
AUTOSTART="${AUTOSTART:-false}"
EOF
    chmod 600 "$cf"
}

is_vm_running() {
    local vm_name="$1"
    local pid_file="$VM_DIR/pids/$vm_name.pid"
    if [[ -f "$pid_file" ]]; then
        local pid
        pid=$(cat "$pid_file" 2>/dev/null)
        [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null && return 0
    fi
    pgrep -f "process=vm-${vm_name}" >/dev/null 2>&1 && return 0
    pgrep -f "qemu-system-x86_64.*${VM_DIR}/${vm_name}\.img" >/dev/null 2>&1 && return 0
    pgrep -f "qemu-system-x86_64.*${VM_DIR}/${vm_name}-disk\.qcow2" >/dev/null 2>&1 && return 0
    return 1
}

count_running_vms() {
    local count=0 vm
    while IFS= read -r vm; do
        [[ -n "$vm" ]] && is_vm_running "$vm" && ((count++))
    done < <(get_vm_list)
    printf '%s' "$count"
}

pick_vm() {
    local prompt_title="$1"
    local vms=() vm
    while IFS= read -r vm; do
        [[ -n "$vm" ]] && vms+=("$vm")
    done < <(get_vm_list)

    if ((${#vms[@]} == 0)); then
        echo -e "\n ${Y}▸ No VMs created yet. Use [1] Create New VM first.${N}"
        return 1
    fi

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}${prompt_title}${N}" "${D}Total: ${#vms[@]}${N}"
    echo -e " ${C}╠${HR}╣${N}"
    local i st
    for i in "${!vms[@]}"; do
        if is_vm_running "${vms[$i]}"; then
            st="${G}● RUNNING${N}"
        else
            st="${D}○ STOPPED${N}"
        fi
        box_split "$C" " ${G}${BOLD}[$((i + 1))]${N} ${W}${vms[$i]}${N}" "${st}"
    done
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Cancel${N}" "${D}Back to Menu${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select VM ${D}(0-${#vms[@]})${W}: ${C}"
    read -r vm_idx
    printf "${N}"

    [[ "$vm_idx" == "0" || -z "$vm_idx" ]] && return 1
    if [[ ! "$vm_idx" =~ ^[0-9]+$ ]] || ((vm_idx < 1 || vm_idx > ${#vms[@]})); then
        echo -e "\n ${R}✕ Invalid VM number!${N}"
        return 1
    fi
    PICKED_VM="${vms[$((vm_idx - 1))]}"
    return 0
}

# ==========================================================
# HEADER & MAIN MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local kvm_stat run_cnt tot_cnt
    ((KVM_AVAILABLE == 1)) && kvm_stat="${G}● KVM:ON${N}" || kvm_stat="${Y}▲ KVM:OFF (TCG)${N}"
    run_cnt=$(count_running_vms)
    tot_cnt=$(get_vm_list | grep -c '[^[:space:]]' || true)

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 46)); then
        box_center "$M" "${C}${BOLD}█▀█ █▀▀ █▄ ▄█ █ █   █▄ ▄█ █ █ █   ▀█▀ ▀█▀   █ █ █▄ ▄█${N}"
        box_center "$M" "${V}${BOLD}█▄█ █▀▀ █ ▀ █ █ █   █ ▀ █ █ █ █    █   █    ▀▄▀ █ ▀ █${N}"
        box_center "$M" "${B}${BOLD}  ▀ ▀▀▀ ▀   ▀ ▀▀▀   ▀   ▀ ▀▀▀ ▀▀▀  ▀  ▀▀▀    ▀  ▀   ▀${N}"
    else
        box_center "$M" "${C}${BOLD}QEMU MULTI-VM${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 62)); then
        box_center "$M" "${kvm_stat} ${D}│${N} ${G}${run_cnt}${N}${D}/${C}${tot_cnt} VMs${N} ${D}│${N} ${W}${SYS_OS}${N} ${D}│${N} ${C}${SYS_RAM_STR}${N} ${D}│${N} ${C}${SYS_CPUS}c${N}"
    else
        box_split "$M" "${kvm_stat}" "${G}${run_cnt}${N}${D}/${C}${tot_cnt} VMs${N}"
        box_split "$M" "${W}${SYS_OS}${N} ${D}│${N} ${C}${SYS_RAM_STR}${N}" "${D}IP:${N} ${C}${SYS_IP}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}IDX & QEMU VM CONTROL CENTER${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Create New VM${N}" "${D}14 OS + Proxmox • ISO Cache${N}"
    box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start VM (KVM / No-KVM / Daemon)${N}" "${D}VM1 KVM • VM2 TCG • VM3 noVNC${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop VM${N}" "${D}Stop QEMU & noVNC Cleanly${N}"
    box_split "$C" " ${C}${BOLD}[4]${N} ${C}▸${N} ${W}VM Info, Console & Performance${N}" "${D}SSH, noVNC URL, Logs & CPU/RAM${N}"
    box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Edit, Resize & Clone VM${N}" "${D}CPU Model, VNC Auth, Disk, Clone${N}"
    box_split "$C" " ${V}${BOLD}[6]${N} ${V}▸${N} ${W}Fix VM Issues & Detach ISO${N}" "${D}Locks, Seed ISO, Kill Stuck${N}"
    box_split "$C" " ${M}${BOLD}[7]${N} ${M}▸${N} ${W}Autostart, noVNC & ISO Cache${N}" "${D}Systemd Services & Cache Mgmt${N}"
    box_split "$C" " ${Y}${BOLD}[8]${N} ${Y}▸${N} ${W}IDX Tool Setup (.idx/dev.nix)${N}" "${D}Google IDX QEMU/KVM Dev Env${N}"
    box_split "$C" " ${R}${BOLD}[9]${N} ${R}▸${N} ${W}Delete VM${N}" "${D}Remove Disk, Seed, Logs & Svc${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Center${N}" "${G}Background VMs Stay Running${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# [8] IDX TOOL SETUP (.idx/dev.nix)
# ==========================================================
setup_idx_tool() {
    show_header
    echo -e " ${Y}╔${HR}╗${N}"
    box_split "$Y" "${M}◈${N} ${W}${BOLD}GOOGLE IDX / RDX TOOL SETUP${N}" "${D}.idx/dev.nix${N}"
    echo -e " ${Y}╠${HR}╣${N}"
    box_row "$Y" " ${D}Generates Nix config with qemu_kvm, qemu, cloud-utils, cdrkit,${N}"
    box_row "$Y" " ${D}openssh, git, unzip, lsof, openssl, wget & sudo.${N}"
    echo -e " ${Y}╚${HR}╝${N}\n"

    local target_dir="$HOME/vm"
    echo -ne " ${C}▸ ${W}Workspace Directory ${D}[Default: ${target_dir}]${W}: ${C}"
    read -r inp_dir
    printf "${N}"
    [[ -n "$inp_dir" ]] && target_dir="$inp_dir"

    if [[ -d "$HOME/myapp" || -d "$HOME/flutter" ]]; then
        echo -ne " ${Y}▸ ${W}Clean old ~/myapp and ~/flutter directories? ${D}(y/N)${W}: ${R}"
        read -r clean_old
        printf "${N}"
        if [[ "$clean_old" =~ ^[Yy]$ ]]; then
            rm -rf "$HOME/myapp" "$HOME/flutter"
            echo -e " ${G}✓ Cleaned old directories.${N}"
        fi
    fi

    local idx_dir="${target_dir}/.idx"
    if [[ -f "${idx_dir}/dev.nix" ]]; then
        echo -ne " ${Y}▸ ${W}${idx_dir}/dev.nix already exists. Overwrite? ${D}(y/N)${W}: ${G}"
        read -r ovw
        printf "${N}"
        [[ ! "$ovw" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Skipped.${N}"; return 0; }
    fi

    mkdir -p "$idx_dir"
    cat << 'EOF' > "${idx_dir}/dev.nix"
{ pkgs, ... }: {
  channel = "stable-24.05";

  packages = with pkgs; [
    unzip
    openssh
    git
    qemu_kvm
    qemu
    sudo
    cdrkit
    cloud-utils
    wget
    openssl
    lsof
    python3
  ];

  env = {
    EDITOR = "nano";
  };

  idx = {
    extensions = [
      "Dart-Code.flutter"
      "Dart-Code.dart-code"
    ];

    workspace = {
      onCreate = { };
      onStart = { };
    };

    previews = {
      enable = false;
    };
  };
}
EOF

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ IDX TOOL SETUP COMPLETE${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Config File :${N} ${W}${idx_dir}/dev.nix${N}"
    box_row "$G" " ${C}▸${N} ${D}Next Step   :${N} ${Y}Rebuild IDX environment to activate QEMU/KVM packages.${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# CPU MODEL SELECTOR
# ==========================================================
select_cpu_model() {
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT CPU MODEL (KVM MODE)${N}" "${D}1-${#CPU_KEYS[@]}${N}"
    echo -e " ${C}╠${HR}╣${N}"
    local i
    for i in "${!CPU_KEYS[@]}"; do
        box_row "$C" " ${G}${BOLD}[$(printf '%2d' $((i + 1)))]${N} ${W}${CPU_KEYS[$i]}${N}"
    done
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select CPU Model ${D}[Default: 1 = Host Passthrough]${W}: ${C}"
    read -r cpu_ch
    printf "${N}"
    cpu_ch="${cpu_ch:-1}"

    if [[ ! "$cpu_ch" =~ ^[0-9]+$ ]] || ((cpu_ch < 1 || cpu_ch > ${#CPU_KEYS[@]})); then
        cpu_ch=1
    fi

    CPU_MODEL="${CPU_KEYS[$((cpu_ch - 1))]}"
    if [[ "$CPU_MODEL" == "Custom CPU Model" ]]; then
        echo -ne " ${C}▸ ${W}Enter custom QEMU -cpu string ${D}(e.g. EPYC,vendor=AuthenticAMD)${W}: ${C}"
        read -r custom_str
        printf "${N}"
        CUSTOM_CPU_STRING="${custom_str:-host}"
        CPU_MODEL="Custom (${CUSTOM_CPU_STRING:0:20})"
    else
        CUSTOM_CPU_STRING="${CPU_MODELS[$CPU_MODEL]}"
    fi
    echo -e " ${G}✓ CPU Model:${N} ${W}${CPU_MODEL}${N}"
}

# ==========================================================
# IMAGE & CLOUD-INIT SETUP (WITH ISO CACHE)
# ==========================================================
build_cloud_init_seed() {
    local ud="$VM_DIR/.user-data.$$"
    local md="$VM_DIR/.meta-data.$$"
    local hashed_pw
    hashed_pw=$(openssl passwd -6 "$PASSWORD" 2>/dev/null | tr -d '\n')

    cat <<EOF > "$ud"
#cloud-config
hostname: ${HOSTNAME}
ssh_pwauth: true
disable_root: false
chpasswd:
  expire: false
  list: |
    root:${PASSWORD}
    ${USERNAME}:${PASSWORD}
runcmd:
  - sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
  - sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
  - systemctl restart sshd || systemctl restart ssh || true
users:
  - name: root
    lock_passwd: false
    hashed_passwd: ${hashed_pw}
  - name: ${USERNAME}
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    lock_passwd: false
    hashed_passwd: ${hashed_pw}
    groups: sudo,adm,dialout,cdrom,floppy,audio,dip,video,plugdev,netdev
EOF

    cat <<EOF > "$md"
instance-id: iid-${VM_NAME}
local-hostname: ${HOSTNAME}
EOF

    cloud-localds "$SEED_FILE" "$ud" "$md"
    local rc=$?
    rm -f "$ud" "$md"
    return "$rc"
}

setup_vm_storage() {
    mkdir -p "$VM_DIR/.iso_cache" "$VM_DIR/pids" "$VM_DIR/logs" "$VM_DIR/monitors"

    if [[ "$OS_TYPE" == "proxmox" ]]; then
        local cache_file="$VM_DIR/.iso_cache/proxmox-ve-8.iso"
        if [[ ! -f "$cache_file" ]]; then
            echo -e "\n ${C}▸ Downloading Proxmox VE 8 ISO (cached for future VMs)...${N}"
            wget --progress=bar:force "$IMG_URL" -O "${cache_file}.tmp" || { rm -f "${cache_file}.tmp"; return 1; }
            mv "${cache_file}.tmp" "$cache_file"
        else
            echo -e " ${G}✓ Using cached Proxmox VE 8 ISO.${N}"
        fi
        [[ -f "$IMG_FILE" ]] || cp "$cache_file" "$IMG_FILE"
        local pve_disk="$VM_DIR/$VM_NAME-disk.qcow2"
        [[ -f "$pve_disk" ]] || run_step 1 1 "Creating Proxmox disk (${DISK_SIZE})" qemu-img create -f qcow2 "$pve_disk" "$DISK_SIZE"
        SEED_FILE=""
        return 0
    fi

    local cache_file="$VM_DIR/.iso_cache/${OS_TYPE}-${CODENAME}.img"
    if [[ ! -f "$cache_file" ]]; then
        echo -e "\n ${C}▸ Downloading ${OS_TYPE} ${CODENAME} cloud image (cached for future VMs)...${N}"
        wget --progress=bar:force "$IMG_URL" -O "${cache_file}.tmp" || { rm -f "${cache_file}.tmp"; return 1; }
        mv "${cache_file}.tmp" "$cache_file"
    else
        echo -e " ${G}✓ Using cached image: ${W}${OS_TYPE}-${CODENAME}.img${N}"
    fi

    if [[ ! -f "$IMG_FILE" ]]; then
        run_step 1 3 "Copying cached OS image" cp "$cache_file" "$IMG_FILE" || return 1
    fi
    run_step 2 3 "Resizing disk to ${DISK_SIZE}" qemu-img resize "$IMG_FILE" "$DISK_SIZE" || true
    run_step 3 3 "Generating cloud-init seed ISO" build_cloud_init_seed || return 1
    return 0
}

# ==========================================================
# [1] CREATE NEW VM
# ==========================================================
create_new_vm() {
    show_header
    check_and_install_deps || return 1

    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT OPERATING SYSTEM${N}" "${D}1-${#OS_KEYS[@]}${N}"
    echo -e " ${C}╠${HR}╣${N}"
    local i
    for i in "${!OS_KEYS[@]}"; do
        box_row "$C" " ${G}${BOLD}[$(printf '%2d' $((i + 1)))]${N} ${W}${OS_KEYS[$i]}${N}"
    done
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Cancel${N}" "${D}Back to Main Menu${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select OS ${D}(0-${#OS_KEYS[@]})${W}: ${C}"
    read -r os_ch
    printf "${N}"

    [[ "$os_ch" == "0" || -z "$os_ch" ]] && return 0
    if [[ ! "$os_ch" =~ ^[0-9]+$ ]] || ((os_ch < 1 || os_ch > ${#OS_KEYS[@]})); then
        echo -e "\n ${R}✕ Invalid OS selection!${N}"
        return 1
    fi

    local chosen_os="${OS_KEYS[$((os_ch - 1))]}"
    IFS='|' read -r OS_TYPE CODENAME IMG_URL DEF_HOST DEF_USER DEF_PASS <<< "${OS_OPTIONS[$chosen_os]}"
    echo -e "\n ${M}━━━ Configuring ${W}${BOLD}${chosen_os}${N} ${M}━━━${N}\n"

    # VM Name
    while true; do
        echo -ne " ${C}▸ ${W}VM Name ${D}[Default: ${DEF_HOST}]${W}: ${C}"
        read -r VM_NAME
        printf "${N}"
        VM_NAME="${VM_NAME:-$DEF_HOST}"
        if ! validate_input name "$VM_NAME"; then
            echo -e " ${R}✕ Use letters, numbers, hyphens, underscores only.${N}"
        elif [[ -f "$VM_DIR/$VM_NAME.conf" ]]; then
            echo -e " ${R}✕ VM '${VM_NAME}' already exists.${N}"
        else
            break
        fi
    done

    if [[ "$OS_TYPE" == "proxmox" ]]; then
        HOSTNAME="$VM_NAME"
        USERNAME="root"
        PASSWORD="proxmox"
    else
        echo -ne " ${C}▸ ${W}Hostname ${D}[Default: ${VM_NAME}]${W}: ${C}"
        read -r HOSTNAME
        printf "${N}"
        HOSTNAME="${HOSTNAME:-$VM_NAME}"

        echo -ne " ${C}▸ ${W}Username ${D}[Default: ${DEF_USER}]${W}: ${C}"
        read -r USERNAME
        printf "${N}"
        USERNAME="${USERNAME:-$DEF_USER}"
        validate_input user "$USERNAME" || USERNAME="$DEF_USER"

        echo -ne " ${C}▸ ${W}Password ${D}[Default: ${DEF_PASS}]${W}: ${C}"
        read -r PASSWORD
        printf "${N}"
        PASSWORD="${PASSWORD:-$DEF_PASS}"
    fi

    local def_disk="20G" def_ram="2048" def_cpu="2"
    [[ "$OS_TYPE" == "proxmox" ]] && { def_disk="32G"; def_ram="4096"; def_cpu="4"; }

    echo -ne " ${C}▸ ${W}Disk Size ${D}[Default: ${def_disk}]${W}: ${C}"
    read -r DISK_SIZE
    printf "${N}"
    DISK_SIZE=$(normalize_disk_size "${DISK_SIZE:-$def_disk}")
    validate_input size "$DISK_SIZE" || DISK_SIZE="$def_disk"

    echo -ne " ${C}▸ ${W}RAM in MB ${D}[Default: ${def_ram}]${W}: ${C}"
    read -r MEMORY
    printf "${N}"
    MEMORY="${MEMORY:-$def_ram}"
    validate_input number "$MEMORY" || MEMORY="$def_ram"

    echo -ne " ${C}▸ ${W}CPU Cores ${D}[Default: ${def_cpu}]${W}: ${C}"
    read -r CPUS
    printf "${N}"
    CPUS="${CPUS:-$def_cpu}"
    validate_input number "$CPUS" || CPUS="$def_cpu"

    # Engine Mode (Auto / KVM / No-KVM TCG)
    echo -ne " ${C}▸ ${W}Engine Mode ${D}[1=Auto, 2=Force KVM (VM1), 3=No-KVM TCG (VM2) │ Default: 1]${W}: ${C}"
    read -r eng_ch
    printf "${N}"
    case "${eng_ch:-1}" in
        2) ENGINE_MODE="kvm" ;;
        3) ENGINE_MODE="tcg" ;;
        *) ENGINE_MODE="auto" ;;
    esac

    # Run Style (Daemon vs Interactive Console)
    echo -ne " ${C}▸ ${W}Run Style ${D}[1=Background Daemon + noVNC (VM3), 2=Interactive Console (VM1/2) │ Default: 1]${W}: ${C}"
    read -r run_ch
    printf "${N}"
    [[ "$run_ch" == "2" ]] && RUN_MODE="console" || RUN_MODE="daemon"

    # CPU Model
    select_cpu_model

    # SSH Port
    local def_ssh
    def_ssh=$(find_available_port 2222 2999)
    while true; do
        echo -ne " ${C}▸ ${W}SSH Port ${D}[Default: ${def_ssh}]${W}: ${C}"
        read -r SSH_PORT
        printf "${N}"
        SSH_PORT="${SSH_PORT:-$def_ssh}"
        if ! validate_input port "$SSH_PORT"; then
            echo -e " ${R}✕ Enter port 1024-65535.${N}"
        elif ! check_port_available "$SSH_PORT"; then
            echo -e " ${R}✕ Port ${SSH_PORT} is already in use!${N}"
        else
            break
        fi
    done

    # VNC / noVNC Setup
    VNC_PORT=""; NOVNC_PORT=""; VNC_USERNAME=""; VNC_PASSWORD=""; GUI_MODE="false"
    local want_vnc="n"
    if [[ "$OS_TYPE" == "proxmox" ]]; then
        want_vnc="y"
    else
        echo -ne " ${C}▸ ${W}Enable VNC + noVNC Web Console? ${D}(y/N)${W}: ${C}"
        read -r want_vnc
        printf "${N}"
    fi

    if [[ "$want_vnc" =~ ^[Yy]$ ]]; then
        GUI_MODE="true"
        local def_vnc def_novnc
        def_vnc=$(find_available_port 5900 5999)
        def_novnc=$(find_available_port 6080 6199)

        echo -ne " ${C}▸ ${W}VNC Port (5900+) ${D}[Default: ${def_vnc}]${W}: ${C}"
        read -r VNC_PORT
        printf "${N}"
        VNC_PORT="${VNC_PORT:-$def_vnc}"
        ((VNC_PORT < 5900)) && VNC_PORT="$def_vnc"

        echo -ne " ${C}▸ ${W}noVNC Web Port ${D}[Default: ${def_novnc}]${W}: ${C}"
        read -r NOVNC_PORT
        printf "${N}"
        NOVNC_PORT="${NOVNC_PORT:-$def_novnc}"

        echo -ne " ${C}▸ ${W}Enable noVNC Login Password? ${D}(Y/n)${W}: ${C}"
        read -r vnc_auth
        printf "${N}"
        if [[ ! "$vnc_auth" =~ ^[Nn]$ ]]; then
            echo -ne " ${C}▸ ${W}noVNC Username ${D}[Default: admin]${W}: ${C}"
            read -r VNC_USERNAME
            printf "${N}"
            VNC_USERNAME="${VNC_USERNAME:-admin}"

            echo -ne " ${C}▸ ${W}noVNC Password ${D}[Default: admin123]${W}: ${C}"
            read -r VNC_PASSWORD
            printf "${N}"
            VNC_PASSWORD="${VNC_PASSWORD:-admin123}"
        fi
    fi

    # Extra Port Forwards
    local def_pf=""
    [[ "$OS_TYPE" == "proxmox" ]] && def_pf="8006:8006"
    echo -ne " ${C}▸ ${W}Extra Port Forwards ${D}(e.g. 8080:80,3000:3000 │ Default: ${def_pf:-none})${W}: ${C}"
    read -r PORT_FORWARDS
    printf "${N}"
    PORT_FORWARDS="${PORT_FORWARDS:-$def_pf}"

    # SMBIOS
    echo -ne " ${C}▸ ${W}SMBIOS Brand ${D}[Default: SPARK-VM]${W}: ${C}"
    read -r SMBIOS_MANUFACTURER
    printf "${N}"
    SMBIOS_MANUFACTURER="${SMBIOS_MANUFACTURER:-SPARK-VM}"
    SMBIOS_PRODUCT="${SMBIOS_MANUFACTURER}-VPS"
    SMBIOS_VERSION="1.0"

    IMG_FILE="$VM_DIR/$VM_NAME.img"
    SEED_FILE="$VM_DIR/$VM_NAME-seed.iso"
    CREATED="$(date '+%Y-%m-%d %H:%M:%S')"
    AUTOSTART="false"

    setup_vm_storage || return 1
    save_vm_config

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ VM '${VM_NAME}' CREATED SUCCESSFULLY${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}OS / Specs :${N} ${W}${chosen_os}${N} ${D}(${MEMORY}MB • ${CPUS} CPU • ${DISK_SIZE})${N}"
    box_row "$G" " ${C}▸${N} ${D}SSH Login  :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@${SYS_IP}${N}  ${D}Pass:${N} ${Y}${PASSWORD}${N}"
    [[ -n "$NOVNC_PORT" ]] && box_row "$G" " ${C}▸${N} ${D}noVNC Web  :${N} ${C}http://${SYS_IP}:${NOVNC_PORT}/${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# NOVNC WEB PANEL & PROXY
# ==========================================================
install_novnc() {
    local novnc_dir="$VM_DIR/novnc"
    local ws_bin=""

    if ! command -v websockify >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/websockify" ]]; then
        run_step 1 2 "Installing websockify" bash -c '
            if command -v pip3 >/dev/null 2>&1; then
                pip3 install --user --break-system-packages websockify 2>/dev/null || pip3 install --user websockify
            elif command -v apt-get >/dev/null 2>&1; then
                '"$( [[ $EUID -eq 0 ]] && echo "" || echo "sudo" )"' env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq websockify
            else
                exit 1
            fi
        ' || return 1
    else
        echo -e " ${G}✓ websockify already installed.${N}"
    fi

    if [[ ! -f "$novnc_dir/vnc.html" ]]; then
        mkdir -p "$novnc_dir"
        run_step 2 2 "Downloading noVNC client" bash -c "
            if command -v git >/dev/null 2>&1; then
                rm -rf '$novnc_dir' && git clone --depth 1 https://github.com/novnc/noVNC.git '$novnc_dir'
            else
                curl -fsSL https://github.com/novnc/noVNC/archive/refs/tags/v1.4.0.tar.gz -o /tmp/novnc_$$.tgz &&
                tar -xzf /tmp/novnc_$$.tgz -C /tmp &&
                cp -r /tmp/noVNC-1.4.0/* '$novnc_dir/' &&
                rm -rf /tmp/novnc_$$.tgz /tmp/noVNC-1.4.0
            fi
        " || return 1
    else
        echo -e " ${G}✓ noVNC already installed at ${W}${novnc_dir}${N}"
    fi
    return 0
}

create_vnc_web_portal() {
    local vm_name="$1"
    local web_dir="$VM_DIR/web/$vm_name"
    mkdir -p "$web_dir"

    local src="" d
    for d in "$VM_DIR/novnc" "$HOME/.novnc" "/usr/share/novnc"; do
        [[ -f "$d/vnc.html" ]] && { src="$d"; break; }
    done
    [[ -z "$src" ]] && return 1

    local item base
    for item in "$src"/*; do
        base=$(basename "$item")
        if [[ "$base" == "vnc.html" ]]; then
            cp "$item" "$web_dir/vnc_real.html" 2>/dev/null || true
        elif [[ ! -e "$web_dir/$base" ]]; then
            ln -sf "$item" "$web_dir/$base" 2>/dev/null || cp -r "$item" "$web_dir/$base" 2>/dev/null || true
        fi
    done

    local auth_enabled="false"
    [[ -n "$VNC_USERNAME" && -n "$VNC_PASSWORD" ]] && auth_enabled="true"

    cat << 'EOF' > "$web_dir/auth.js"
const AUTH_ENABLED = '__AUTH_ENABLED__';
const VNC_USER = '__VNC_USER__';
const VNC_PASS = '__VNC_PASS__';
function isAuthed() {
    if (AUTH_ENABLED !== 'true') return true;
    const raw = sessionStorage.getItem('spark_vnc_auth');
    if (!raw) return false;
    try {
        const [u, p] = atob(raw).split(':');
        return u === VNC_USER && p === VNC_PASS;
    } catch { return false; }
}
function doLogin(u, p) {
    if (AUTH_ENABLED !== 'true' || (u === VNC_USER && p === VNC_PASS)) {
        sessionStorage.setItem('spark_vnc_auth', btoa(u + ':' + p));
        return true;
    }
    return false;
}
function doLogout() { sessionStorage.clear(); window.location.replace('/login.html'); }
EOF

    cat << 'EOF' > "$web_dir/login.html"
<!DOCTYPE html>
<html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>VNC Login — __VM_NAME__</title><script src="/auth.js"></script>
<style>
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#0b1020;color:#e5e7eb;font-family:system-ui,sans-serif}
.card{background:rgba(17,24,39,.85);border:1px solid rgba(56,189,248,.35);box-shadow:0 0 30px rgba(139,92,246,.25);border-radius:16px;padding:32px;width:90%;max-width:360px}
h2{margin:0 0 4px;text-align:center;color:#38bdf8} .sub{text-align:center;color:#a78bfa;margin-bottom:20px;font-size:14px}
input{width:100%;box-sizing:border-box;padding:12px;margin:8px 0 14px;border-radius:8px;border:1px solid #334155;background:#0f172a;color:#fff}
button{width:100%;padding:12px;border:0;border-radius:8px;background:linear-gradient(135deg,#06b6d4,#8b5cf6);color:#fff;font-weight:700;cursor:pointer}
.err{display:none;background:#450a0a;color:#fca5a5;padding:10px;border-radius:8px;text-align:center;margin-bottom:12px}
.ft{margin-top:18px;text-align:center;font-size:12px;color:#64748b}
</style></head><body><div class="card">
<h2>VNC Console</h2><div class="sub">__VM_NAME__</div>
<div class="err" id="err">Invalid credentials</div>
<form onsubmit="return go(event)">
<label>Username</label><input id="u" required autofocus>
<label>Password</label><input id="p" type="password" required>
<button type="submit">Connect</button></form>
<div class="ft">copyright ©️ SKA</div></div>
<script>
if(isAuthed()) window.location.replace('/vnc.html');
function go(e){e.preventDefault();if(doLogin(u.value,p.value)){window.location.replace('/vnc.html');}else{err.style.display='block';p.value='';}return false;}
</script></body></html>
EOF

    cat << 'EOF' > "$web_dir/vnc.html"
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>__VM_NAME__ — VNC</title><script src="/auth.js"></script>
<script>if(!isAuthed()) window.location.replace('/login.html');</script></head>
<body style="margin:0;background:#0b1020;overflow:hidden">
<iframe id="f" style="width:100%;height:100vh;border:0"></iframe>
<script>if(isAuthed()) f.src='/vnc_real.html?autoconnect=true&resize=scale';</script>
</body></html>
EOF

    cp "$web_dir/vnc.html" "$web_dir/index.html"

    local e_vm e_en e_u e_p f
    e_vm=$(sed_escape "$vm_name")
    e_en=$(sed_escape "$auth_enabled")
    e_u=$(sed_escape "$VNC_USERNAME")
    e_p=$(sed_escape "$VNC_PASSWORD")

    for f in "$web_dir/auth.js" "$web_dir/login.html" "$web_dir/vnc.html" "$web_dir/index.html"; do
        sed -i "s|__VM_NAME__|${e_vm}|g; s|__AUTH_ENABLED__|${e_en}|g; s|__VNC_USER__|${e_u}|g; s|__VNC_PASS__|${e_p}|g" "$f"
    done
}

start_novnc_proxy() {
    local vm_name="$1" vnc_port="$2" novnc_port="$3"
    local pid_file="$VM_DIR/pids/$vm_name-novnc.pid"

    if [[ -f "$pid_file" ]]; then
        local old_pid
        old_pid=$(cat "$pid_file" 2>/dev/null)
        [[ -n "$old_pid" ]] && kill -0 "$old_pid" 2>/dev/null && return 0
        rm -f "$pid_file"
    fi

    install_novnc || return 1
    create_vnc_web_portal "$vm_name" || return 1

    local ws_cmd=""
    if command -v websockify >/dev/null 2>&1; then
        ws_cmd=$(command -v websockify)
    elif [[ -x "$HOME/.local/bin/websockify" ]]; then
        ws_cmd="$HOME/.local/bin/websockify"
    else
        echo -e " ${R}✕ websockify binary not found.${N}"
        return 1
    fi

    mkdir -p "$VM_DIR/logs" "$VM_DIR/pids"
    nohup "$ws_cmd" --web="$VM_DIR/web/$vm_name" "0.0.0.0:$novnc_port" "127.0.0.1:$vnc_port" \
        >> "$VM_DIR/logs/$vm_name-novnc.log" 2>&1 &
    echo "$!" > "$pid_file"
    sleep 1
    kill -0 "$(cat "$pid_file")" 2>/dev/null
}

stop_novnc_proxy() {
    local vm_name="$1"
    local pid_file="$VM_DIR/pids/$vm_name-novnc.pid"
    if [[ -f "$pid_file" ]]; then
        local pid
        pid=$(cat "$pid_file" 2>/dev/null)
        [[ -n "$pid" ]] && kill "$pid" 2>/dev/null || true
        rm -f "$pid_file"
    fi
}

# ==========================================================
# [2] START VM (SUPPORTS KVM / NO-KVM / DAEMON / CONSOLE)
# ==========================================================
build_qemu_cmd() {
    local use_kvm="$1" run_mode="$2"
    QEMU_CMD=(qemu-system-x86_64)

    local machine_type="pc"
    local avail_m
    avail_m=$(qemu-system-x86_64 -machine help 2>/dev/null | grep -E "^pc-i440fx" | head -n 1 | awk '{print $1}')
    [[ -n "$avail_m" ]] && machine_type="$avail_m"

    if ((use_kvm == 1)); then
        QEMU_CMD+=(-machine "$machine_type" -enable-kvm)
        local cpu_str="${CUSTOM_CPU_STRING:-${CPU_MODELS[$CPU_MODEL]:-host}}"
        QEMU_CMD+=(-cpu "$cpu_str")
    else
        QEMU_CMD+=(-machine "type=pc,accel=tcg" -cpu qemu64 -no-hpet -rtc base=utc,clock=host)
    fi

    QEMU_CMD+=(-name "VM-${VM_NAME},process=vm-${VM_NAME}" -m "$MEMORY" -smp "$CPUS")

    # Storage & Boot (Proxmox ISO vs Cloud-Init)
    local boot_marker="$VM_DIR/.${VM_NAME}.installed"
    local reboot_marker="$VM_DIR/.${VM_NAME}.rebooted"

    if [[ "$OS_TYPE" == "proxmox" ]]; then
        local pve_disk="$VM_DIR/$VM_NAME-disk.qcow2"
        [[ -f "$pve_disk" ]] || qemu-img create -f qcow2 "$pve_disk" "$DISK_SIZE" >/dev/null 2>&1
        if [[ -f "$reboot_marker" ]]; then
            QEMU_CMD+=(-drive "file=${pve_disk},format=qcow2,if=virtio,cache=writeback" -boot order=c,menu=on)
        else
            QEMU_CMD+=(
                -drive "file=${IMG_FILE},media=cdrom,readonly=on,index=0"
                -drive "file=${pve_disk},format=qcow2,if=virtio,cache=writeback,index=1"
                -boot order=d,menu=on
            )
        fi
    else
        QEMU_CMD+=(
            -drive "file=${IMG_FILE},format=qcow2,if=virtio,cache=writeback"
            -drive "file=${SEED_FILE},format=raw,if=virtio"
            -boot order=c,menu=on
        )
        touch "$boot_marker"
    fi

    # Single-NIC multi-port-forward networking
    local net_cfg="user,id=n0,hostfwd=tcp::${SSH_PORT}-:22"
    if [[ -n "$PORT_FORWARDS" ]]; then
        local forwards f hp gp
        IFS=',' read -ra forwards <<< "$PORT_FORWARDS"
        for f in "${forwards[@]}"; do
            f=$(echo "$f" | xargs)
            if [[ "$f" =~ ^([0-9]+):([0-9]+)$ ]]; then
                hp="${BASH_REMATCH[1]}"; gp="${BASH_REMATCH[2]}"
                check_port_available "$hp" && net_cfg+=",hostfwd=tcp::${hp}-:${gp}"
            fi
        done
    fi
    QEMU_CMD+=(-device virtio-net-pci,netdev=n0 -netdev "$net_cfg")

    # SMBIOS Branding
    local vm_uuid
    vm_uuid=$(uuidgen 2>/dev/null || printf '00000000-0000-0000-0000-%012d' "$$")
    QEMU_CMD+=(
        -smbios "type=0,vendor=${SMBIOS_MANUFACTURER},version=${SMBIOS_VERSION},date=$(date +%m/%d/%Y)"
        -smbios "type=1,manufacturer=${SMBIOS_MANUFACTURER},product=${SMBIOS_PRODUCT},version=${SMBIOS_VERSION},serial=${VM_NAME}-$(date +%s),uuid=${vm_uuid}"
        -smbios "type=2,manufacturer=${SMBIOS_MANUFACTURER},product=${SMBIOS_PRODUCT} Board,version=${SMBIOS_VERSION}"
    )

    # Virtio & USB enhancements
    QEMU_CMD+=(
        -device virtio-balloon-pci
        -object rng-random,filename=/dev/urandom,id=rng0
        -device virtio-rng-pci,rng=rng0
        -device qemu-xhci,id=xhci
        -device usb-tablet
    )

    mkdir -p "$VM_DIR/pids" "$VM_DIR/logs" "$VM_DIR/monitors"
    QEMU_CMD+=(-monitor "unix:$VM_DIR/monitors/${VM_NAME}.sock,server,nowait")

    if [[ "$run_mode" == "daemon" ]]; then
        if [[ -n "$VNC_PORT" && "$VNC_PORT" -ge 5900 ]]; then
            QEMU_CMD+=(-vnc "0.0.0.0:$((VNC_PORT - 5900))")
        else
            QEMU_CMD+=(-display none)
        fi
        QEMU_CMD+=(-daemonize -pidfile "$VM_DIR/pids/${VM_NAME}.pid" -serial "file:$VM_DIR/logs/${VM_NAME}.log")
    else
        QEMU_CMD+=(-nographic -serial mon:stdio)
    fi
}

start_vm_menu() {
    show_header
    check_and_install_deps || return 1
    pick_vm "START VIRTUAL MACHINE" || return 0
    local vm_name="$PICKED_VM"
    load_vm_config "$vm_name" || return 1

    if is_vm_running "$vm_name"; then
        echo -ne "\n ${Y}▸ VM '${vm_name}' is already running. Restart it? ${D}(y/N)${W}: ${G}"
        read -r rst
        printf "${N}"
        [[ ! "$rst" =~ ^[Yy]$ ]] && return 0
        stop_vm_by_name "$vm_name"
        sleep 1
    fi

    if [[ ! -f "$IMG_FILE" ]]; then
        echo -e "\n ${R}✕ Disk image not found: ${IMG_FILE}${N}"
        return 1
    fi
    if [[ "$OS_TYPE" != "proxmox" && ! -f "$SEED_FILE" ]]; then
        run_step 1 1 "Recreating missing cloud-init seed" build_cloud_init_seed || return 1
    fi

    if ! check_port_available "$SSH_PORT"; then
        echo -e "\n ${R}✕ SSH port ${SSH_PORT} is in use! Edit VM port first.${N}"
        return 1
    fi

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}LAUNCH MODE FOR ${vm_name}${N}" "${D}Select Mode${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${W}Daemon Background + noVNC (VM3 Mode)${N}" "${D}Auto KVM/TCG${N}"
    box_split "$C" " ${Y}${BOLD}[2]${N} ${W}Interactive Console — KVM (VM1 Mode)${N}" "${D}Foreground Ctrl+A X${N}"
    box_split "$C" " ${B}${BOLD}[3]${N} ${W}Interactive Console — No-KVM (VM2 Mode)${N}" "${D}Pure QEMU TCG${N}"
    box_split "$C" " ${V}${BOLD}[4]${N} ${W}Daemon Background — Pure No-KVM (TCG)${N}" "${D}Background TCG${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    local def_m=1
    [[ "$RUN_MODE" == "console" && "$ENGINE_MODE" == "tcg" ]] && def_m=3
    [[ "$RUN_MODE" == "console" && "$ENGINE_MODE" != "tcg" ]] && def_m=2
    [[ "$RUN_MODE" == "daemon" && "$ENGINE_MODE" == "tcg" ]] && def_m=4

    echo -ne " ${C}▸ ${W}Launch Mode ${D}[Default: ${def_m}]${W}: ${C}"
    read -r lmode
    printf "${N}"
    lmode="${lmode:-$def_m}"

    local use_kvm=$KVM_AVAILABLE
    local rmode="daemon"
    case "$lmode" in
        1) use_kvm=$KVM_AVAILABLE; rmode="daemon" ;;
        2)
            if ((KVM_AVAILABLE == 0)); then
                echo -e "\n ${R}✕ /dev/kvm not available! Switching to No-KVM TCG mode.${N}"
                use_kvm=0
            else
                use_kvm=1
            fi
            rmode="console"
            ;;
        3) use_kvm=0; rmode="console" ;;
        4) use_kvm=0; rmode="daemon" ;;
        *) echo -e "\n ${R}✕ Invalid mode.${N}"; return 1 ;;
    esac

    rm -f "${IMG_FILE}.lock" 2>/dev/null || true
    build_qemu_cmd "$use_kvm" "$rmode"

    if [[ "$rmode" == "console" ]]; then
        echo -e "\n ${G}▸ Launching '${vm_name}' in interactive console...${N}"
        echo -e " ${Y}▸ Exit QEMU Console: Press ${BOLD}Ctrl+A${N}${Y} then ${BOLD}X${N}"
        echo -e " ${C}▸ SSH: ${W}ssh -p ${SSH_PORT} ${USERNAME}@${SYS_IP}${N}  ${D}Pass: ${PASSWORD}${N}\n"
        "${QEMU_CMD[@]}"
        echo -e "\n ${Y}▸ VM '${vm_name}' console exited.${N}"
        return 0
    fi

    echo ""
    run_step 1 2 "Starting QEMU daemon (${vm_name})" bash -c '"$@" >> "'"$VM_DIR/logs/$VM_NAME.log"'" 2>&1' _ "${QEMU_CMD[@]}" || return 1
    sleep 1

    if [[ -n "$VNC_PORT" && -n "$NOVNC_PORT" ]]; then
        run_step 2 2 "Starting noVNC web console (:${NOVNC_PORT})" start_novnc_proxy "$vm_name" "$VNC_PORT" "$NOVNC_PORT" || true
    else
        echo -e " ${G}✓${N} ${D}VM running in headless background mode (no VNC configured).${N}"
    fi

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ VM '${vm_name}' IS RUNNING${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Engine     :${N} ${W}$( ((use_kvm == 1)) && echo "KVM (${CPU_MODEL})" || echo "Pure QEMU TCG (No-KVM)" )${N}"
    box_row "$G" " ${C}▸${N} ${D}SSH User   :${N} ${C}${BOLD}ssh -p ${SSH_PORT} ${USERNAME}@${SYS_IP}${N}"
    box_row "$G" " ${C}▸${N} ${D}SSH Root   :${N} ${W}ssh -p ${SSH_PORT} root@${SYS_IP}${N}  ${D}Pass:${N} ${Y}${PASSWORD}${N}"
    if [[ -n "$NOVNC_PORT" ]]; then
        box_row "$G" " ${C}▸${N} ${D}noVNC URL  :${N} ${G}${BOLD}http://${SYS_IP}:${NOVNC_PORT}/${N}"
        box_row "$G" " ${C}▸${N} ${D}VNC Direct :${N} ${W}${SYS_IP}:${VNC_PORT}${N}  ${D}Auth:${N} ${Y}${VNC_USERNAME:-None}${N}"
    fi
    [[ "$OS_TYPE" == "proxmox" ]] && box_row "$G" " ${C}▸${N} ${D}Proxmox UI :${N} ${C}https://${SYS_IP}:8006${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# [3] STOP VM
# ==========================================================
stop_vm_by_name() {
    local vm_name="$1"
    load_vm_config "$vm_name" 2>/dev/null || true

    stop_novnc_proxy "$vm_name"
    if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "vm-${vm_name}-novnc.service" 2>/dev/null; then
        run_priv systemctl stop "vm-${vm_name}-novnc.service" 2>/dev/null || true
    fi

    local pids=() p
    local pid_file="$VM_DIR/pids/$vm_name.pid"
    if [[ -f "$pid_file" ]]; then
        p=$(cat "$pid_file" 2>/dev/null)
        [[ -n "$p" ]] && kill -0 "$p" 2>/dev/null && pids+=("$p")
    fi
    while IFS= read -r p; do
        [[ -n "$p" ]] && pids+=("$p")
    done < <(pgrep -f "process=vm-${vm_name}" 2>/dev/null || true)
    while IFS= read -r p; do
        [[ -n "$p" ]] && pids+=("$p")
    done < <(pgrep -f "qemu-system-x86_64.*${VM_DIR}/${vm_name}\.img" 2>/dev/null || true)

    if ((${#pids[@]} > 0)); then
        for p in "${pids[@]}"; do kill -TERM "$p" 2>/dev/null || true; done
        sleep 2
        for p in "${pids[@]}"; do kill -0 "$p" 2>/dev/null && kill -9 "$p" 2>/dev/null || true; done
    fi
    rm -f "$pid_file" "${IMG_FILE:-/nonexistent}.lock" 2>/dev/null || true
}

stop_vm_menu() {
    show_header
    pick_vm "STOP VIRTUAL MACHINE" || return 0
    local vm_name="$PICKED_VM"
    echo ""
    run_step 1 1 "Stopping VM & noVNC (${vm_name})" stop_vm_by_name "$vm_name"
    echo -e "\n ${G}✓ VM '${vm_name}' stopped.${N}"
}

# ==========================================================
# [4] VM INFO, CONSOLE, LOGS & PERFORMANCE
# ==========================================================
vm_info_console_menu() {
    show_header
    pick_vm "VM INFO, CONSOLE & PERFORMANCE" || return 0
    local vm_name="$PICKED_VM"
    load_vm_config "$vm_name" || return 1

    local st pid="" stats=""
    if is_vm_running "$vm_name"; then
        st="${G}● RUNNING${N}"
        pid=$(cat "$VM_DIR/pids/$vm_name.pid" 2>/dev/null || pgrep -f "process=vm-${vm_name}" | head -n 1)
        [[ -n "$pid" ]] && stats=$(ps -p "$pid" -o %cpu,%mem,rss --no-headers 2>/dev/null | awk '{printf "CPU: %s%% │ MEM: %s%% │ RSS: %dMB", $1, $2, $3/1024}')
    else
        st="${D}○ STOPPED${N}"
    fi

    local disk_used="N/A"
    [[ -f "$IMG_FILE" ]] && disk_used=$(du -h "$IMG_FILE" 2>/dev/null | awk '{print $1}')

    show_header
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}VM DETAILS: ${vm_name}${N}" "${st}"
    echo -e " ${V}╠${HR}╣${N}"
    box_row "$V" " ${D}OS / Mode  :${N} ${W}${OS_TYPE} ${CODENAME}${N} ${D}(${ENGINE_MODE} / ${RUN_MODE})${N}"
    box_row "$V" " ${D}Specs      :${N} ${C}${MEMORY}MB RAM${N} ${D}│${N} ${C}${CPUS} CPU${N} ${D}│${N} ${Y}${DISK_SIZE} (${disk_used} used)${N}"
    box_row "$V" " ${D}CPU Model  :${N} ${W}${CPU_MODEL}${N}"
    box_row "$V" " ${D}SMBIOS     :${N} ${D}${SMBIOS_MANUFACTURER} / ${SMBIOS_PRODUCT}${N}"
    [[ -n "$stats" ]] && box_row "$V" " ${D}Live Usage :${N} ${G}${stats}${N} ${D}(PID ${pid})${N}"
    box_divider "$V"
    box_row "$V" " ${D}SSH User   :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@${SYS_IP}${N}  ${D}Pass:${N} ${Y}${PASSWORD}${N}"
    box_row "$V" " ${D}SSH Root   :${N} ${W}ssh -p ${SSH_PORT} root@${SYS_IP}${N}"
    [[ -n "$PORT_FORWARDS" ]] && box_row "$V" " ${D}Forwards   :${N} ${W}${PORT_FORWARDS}${N}"
    if [[ -n "$NOVNC_PORT" ]]; then
        box_row "$V" " ${D}noVNC Web  :${N} ${G}http://${SYS_IP}:${NOVNC_PORT}/${N}  ${D}(VNC :${VNC_PORT})${N}"
        box_row "$V" " ${D}noVNC Auth :${N} ${Y}${VNC_USERNAME:-Disabled}${N}"
    fi
    echo -e " ${V}╚${HR}╝${N}\n"

    echo -e " ${C}  [1]${N} Connect via SSH    ${C}[2]${N} Stream Serial Log    ${C}[3]${N} QEMU Monitor    ${D}[0] Back${N}"
    echo -ne "\n ${C}▸ ${W}Action ${D}[0-3]${W}: ${C}"
    read -r act
    printf "${N}"

    case "$act" in
        1) ssh -p "$SSH_PORT" "${USERNAME}@127.0.0.1" || true ;;
        2)
            local lf="$VM_DIR/logs/$vm_name.log"
            if [[ -f "$lf" ]]; then
                echo -e "\n ${C}▸ Streaming ${lf} (Ctrl+C to return)...${N}\n"
                trap 'echo ""' INT
                tail -n 60 -f "$lf" || true
                trap 'handle_interrupt' INT TERM
            else
                echo -e "\n ${Y}▸ No log file yet.${N}"
            fi
            ;;
        3)
            local sock="$VM_DIR/monitors/$vm_name.sock"
            if [[ -S "$sock" ]] && command -v socat >/dev/null 2>&1; then
                socat - "UNIX-CONNECT:${sock}" || true
            else
                echo -e "\n ${Y}▸ Monitor socket unavailable or 'socat' not installed.${N}"
            fi
            ;;
    esac
}

# ==========================================================
# [5] EDIT, RESIZE & CLONE VM
# ==========================================================
edit_resize_clone_menu() {
    show_header
    pick_vm "EDIT, RESIZE OR CLONE VM" || return 0
    local vm_name="$PICKED_VM"
    load_vm_config "$vm_name" || return 1

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}MODIFY VM: ${vm_name}${N}" "${D}Config & Disk${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${W}RAM / CPU Cores / CPU Model${N}" "${D}${MEMORY}MB / ${CPUS}c${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${W}SSH Port & Port Forwards${N}" "${D}SSH ${SSH_PORT}${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${W}Credentials (Host / User / Pass)${N}" "${D}Updates Cloud-Init${N}"
    box_split "$C" " ${V}${BOLD}[4]${N} ${W}VNC / noVNC Ports & Auth${N}" "${D}noVNC ${NOVNC_PORT:-Off}${N}"
    box_split "$C" " ${B}${BOLD}[5]${N} ${W}Resize Disk Image${N}" "${D}Current: ${DISK_SIZE}${N}"
    box_split "$C" " ${M}${BOLD}[6]${N} ${W}Clone VM to New Instance${N}" "${D}Duplicate Disk & Config${N}"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select Action ${D}(0-6)${W}: ${C}"
    read -r ech
    printf "${N}"

    case "$ech" in
        1)
            echo -ne "\n ${C}▸ ${W}RAM MB ${D}[${MEMORY}]${W}: ${C}"; read -r v; printf "${N}"
            [[ -n "$v" ]] && validate_input number "$v" && MEMORY="$v"
            echo -ne " ${C}▸ ${W}CPUs ${D}[${CPUS}]${W}: ${C}"; read -r v; printf "${N}"
            [[ -n "$v" ]] && validate_input number "$v" && CPUS="$v"
            echo -ne " ${C}▸ ${W}Change CPU Model? ${D}(y/N)${W}: ${C}"; read -r v; printf "${N}"
            [[ "$v" =~ ^[Yy]$ ]] && select_cpu_model
            save_vm_config
            echo -e "\n ${G}✓ Specs updated. Restart VM to apply.${N}"
            ;;
        2)
            echo -ne "\n ${C}▸ ${W}SSH Port ${D}[${SSH_PORT}]${W}: ${C}"; read -r v; printf "${N}"
            [[ -n "$v" ]] && validate_input port "$v" && SSH_PORT="$v"
            echo -ne " ${C}▸ ${W}Port Forwards ${D}[${PORT_FORWARDS:-none}]${W}: ${C}"; read -r v; printf "${N}"
            [[ -n "$v" ]] && PORT_FORWARDS="$v"
            save_vm_config
            echo -e "\n ${G}✓ Networking updated.${N}"
            ;;
        3)
            echo -ne "\n ${C}▸ ${W}Hostname ${D}[${HOSTNAME}]${W}: ${C}"; read -r v; printf "${N}"
            [[ -n "$v" ]] && HOSTNAME="$v"
            echo -ne " ${C}▸ ${W}Username ${D}[${USERNAME}]${W}: ${C}"; read -r v; printf "${N}"
            [[ -n "$v" ]] && USERNAME="$v"
            echo -ne " ${C}▸ ${W}Password ${D}[Enter=keep]${W}: ${C}"; read -r v; printf "${N}"
            [[ -n "$v" ]] && PASSWORD="$v"
            save_vm_config
            [[ "$OS_TYPE" != "proxmox" ]] && run_step 1 1 "Rebuilding cloud-init seed" build_cloud_init_seed
            echo -e "\n ${G}✓ Credentials updated.${N}"
            ;;
        4)
            echo -ne "\n ${C}▸ ${W}VNC Port (5900+, blank=disable) ${D}[${VNC_PORT:-none}]${W}: ${C}"; read -r VNC_PORT; printf "${N}"
            if [[ -n "$VNC_PORT" ]]; then
                echo -ne " ${C}▸ ${W}noVNC Port ${D}[${NOVNC_PORT:-6080}]${W}: ${C}"; read -r v; printf "${N}"
                NOVNC_PORT="${v:-${NOVNC_PORT:-6080}}"
                echo -ne " ${C}▸ ${W}noVNC User (blank=no auth) ${D}[${VNC_USERNAME:-none}]${W}: ${C}"; read -r VNC_USERNAME; printf "${N}"
                if [[ -n "$VNC_USERNAME" ]]; then
                    echo -ne " ${C}▸ ${W}noVNC Password ${D}[Default: admin123]${W}: ${C}"; read -r v; printf "${N}"
                    VNC_PASSWORD="${v:-admin123}"
                else
                    VNC_PASSWORD=""
                fi
            else
                NOVNC_PORT=""; VNC_USERNAME=""; VNC_PASSWORD=""
            fi
            save_vm_config
            echo -e "\n ${G}✓ VNC/noVNC config updated. Restart VM to apply.${N}"
            ;;
        5)
            if is_vm_running "$vm_name"; then
                echo -e "\n ${R}✕ Stop VM '${vm_name}' before resizing disk!${N}"
                return 1
            fi
            local target_disk="$IMG_FILE"
            [[ "$OS_TYPE" == "proxmox" ]] && target_disk="$VM_DIR/$VM_NAME-disk.qcow2"
            echo -ne "\n ${C}▸ ${W}New Disk Size (e.g. 50G) ${D}[Current: ${DISK_SIZE}]${W}: ${C}"
            read -r ns; printf "${N}"
            ns=$(normalize_disk_size "$ns")
            validate_input size "$ns" || { echo -e "\n ${R}✕ Invalid size.${N}"; return 1; }
            echo ""
            run_step 1 1 "Resizing ${target_disk} to ${ns}" qemu-img resize "$target_disk" "$ns" || return 1
            DISK_SIZE="$ns"
            save_vm_config
            ;;
        6)
            echo -ne "\n ${C}▸ ${W}New Cloned VM Name: ${C}"; read -r new_name; printf "${N}"
            validate_input name "$new_name" || { echo -e "\n ${R}✕ Invalid name.${N}"; return 1; }
            [[ -f "$VM_DIR/$new_name.conf" ]] && { echo -e "\n ${R}✕ VM already exists.${N}"; return 1; }
            local new_ssh
            new_ssh=$(find_available_port $((SSH_PORT + 1)) 2999)
            echo ""
            run_step 1 1 "Cloning disk image to ${new_name}" cp "$IMG_FILE" "$VM_DIR/$new_name.img" || return 1
            [[ -f "$SEED_FILE" ]] && cp "$SEED_FILE" "$VM_DIR/$new_name-seed.iso"
            VM_NAME="$new_name"; HOSTNAME="$new_name"; SSH_PORT="$new_ssh"
            IMG_FILE="$VM_DIR/$new_name.img"; SEED_FILE="$VM_DIR/$new_name-seed.iso"
            CREATED="$(date '+%Y-%m-%d %H:%M:%S')"
            save_vm_config
            echo -e "\n ${G}✓ Cloned as '${new_name}' (SSH Port: ${new_ssh}).${N}"
            ;;
    esac
}

# ==========================================================
# [6] FIX VM ISSUES & DETACH ISO
# ==========================================================
fix_vm_menu() {
    show_header
    pick_vm "FIX VM ISSUES & ISO CONTROL" || return 0
    local vm_name="$PICKED_VM"
    load_vm_config "$vm_name" || return 1

    echo ""
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}REPAIR & BOOT TOOLS: ${vm_name}${N}" "${D}Diagnostics${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_split "$V" " ${G}${BOLD}[1]${N} ${W}Remove Stale Lock & PID Files${N}" "${D}Unlocks Stuck Images${N}"
    box_split "$V" " ${C}${BOLD}[2]${N} ${W}Recreate Cloud-Init Seed ISO${N}" "${D}Refresh SSH/Password${N}"
    box_split "$V" " ${R}${BOLD}[3]${N} ${W}Force-Kill Stuck QEMU Processes${N}" "${D}SIGKILL Cleanup${N}"
    box_split "$V" " ${Y}${BOLD}[4]${N} ${W}Toggle ISO Boot / Detach ISO${N}" "${D}For Proxmox/ISO VMs${N}"
    box_divider "$V"
    box_split "$V" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${V}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select Tool ${D}(0-4)${W}: ${C}"
    read -r fch; printf "${N}"

    case "$fch" in
        1)
            rm -f "${IMG_FILE}.lock" "${IMG_FILE}"*.lock "$VM_DIR/pids/${vm_name}.pid" "$VM_DIR/pids/${vm_name}-novnc.pid" 2>/dev/null || true
            echo -e "\n ${G}✓ Lock and stale PID files removed.${N}"
            ;;
        2)
            [[ "$OS_TYPE" == "proxmox" ]] && { echo -e "\n ${Y}▸ Proxmox ISO VMs do not use cloud-init.${N}"; return 0; }
            echo ""
            run_step 1 1 "Recreating cloud-init seed" build_cloud_init_seed
            ;;
        3)
            echo ""
            run_step 1 1 "Force-killing QEMU for ${vm_name}" stop_vm_by_name "$vm_name"
            ;;
        4)
            local rm_mark="$VM_DIR/.${vm_name}.rebooted"
            if [[ -f "$rm_mark" ]]; then
                rm -f "$rm_mark" "$VM_DIR/.${vm_name}.installed"
                echo -e "\n ${Y}▸ Reset to ISO Installer Boot on next start.${N}"
            else
                touch "$rm_mark" "$VM_DIR/.${vm_name}.installed"
                echo -e "\n ${G}✓ Marked as installed — ISO will detach on next start.${N}"
            fi
            ;;
    esac
}

# ==========================================================
# [7] AUTOSTART (SYSTEMD), NOVNC & ISO CACHE
# ==========================================================
toggle_vm_autostart() {
    pick_vm "TOGGLE SYSTEMD AUTOSTART" || return 0
    local vm_name="$PICKED_VM"
    load_vm_config "$vm_name" || return 1

    if ! command -v systemctl >/dev/null 2>&1 || [[ ! -d /run/systemd/system ]]; then
        echo -e "\n ${R}✕ systemd is not active in this environment (e.g. IDX/container).${N}"
        return 1
    fi

    local svc="vm-${vm_name}.service"
    local svc_file="/etc/systemd/system/${svc}"

    if [[ -f "$svc_file" ]]; then
        run_step 1 1 "Disabling ${svc}" bash -c "
            $( [[ $EUID -eq 0 ]] && echo "" || echo "sudo" ) systemctl disable --now '${svc}' 2>/dev/null || true
            $( [[ $EUID -eq 0 ]] && echo "" || echo "sudo" ) rm -f '${svc_file}'
            $( [[ $EUID -eq 0 ]] && echo "" || echo "sudo" ) systemctl daemon-reload
        "
        AUTOSTART="false"; save_vm_config
        echo -e "\n ${G}✓ Autostart disabled for '${vm_name}'.${N}"
        return 0
    fi

    local use_kvm=$KVM_AVAILABLE
    [[ "$ENGINE_MODE" == "tcg" ]] && use_kvm=0
    build_qemu_cmd "$use_kvm" "daemon"

    cat <<EOF > "$VM_DIR/start-${vm_name}.sh"
#!/usr/bin/env bash
exec $(printf '%q ' "${QEMU_CMD[@]}")
EOF
    chmod +x "$VM_DIR/start-${vm_name}.sh"

    run_priv tee "$svc_file" >/dev/null <<EOF
[Unit]
Description=SPARK QEMU VM - ${vm_name}
After=network.target

[Service]
Type=forking
PIDFile=${VM_DIR}/pids/${vm_name}.pid
ExecStart=${VM_DIR}/start-${vm_name}.sh
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

    run_priv systemctl daemon-reload
    run_priv systemctl enable "$svc" >/dev/null 2>&1 || true
    AUTOSTART="true"; save_vm_config
    echo -e "\n ${G}✓ Autostart enabled: ${W}${svc}${N}"
}

manage_iso_cache() {
    local cache_dir="$VM_DIR/.iso_cache"
    show_header
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}SHARED ISO / CLOUD IMAGE CACHE${N}" "${D}${cache_dir}${N}"
    echo -e " ${C}╠${HR}╣${N}"

    if [[ ! -d "$cache_dir" ]] || [[ -z "$(ls -A "$cache_dir" 2>/dev/null)" ]]; then
        box_row "$C" " ${D}(Cache is empty)${N}"
        echo -e " ${C}╚${HR}╝${N}"
        return 0
    fi

    local f sz
    for f in "$cache_dir"/*; do
        [[ -f "$f" ]] || continue
        sz=$(du -h "$f" 2>/dev/null | awk '{print $1}')
        box_split "$C" " ${W}$(basename "$f")${N}" "${Y}${sz}${N}"
    done
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${R}▸ ${W}Clear entire ISO cache to free disk space? ${D}(y/N)${W}: ${R}"
    read -r cl; printf "${N}"
    if [[ "$cl" =~ ^[Yy]$ ]]; then
        rm -rf "${cache_dir:?}/"*
        echo -e "\n ${G}✓ ISO cache cleared.${N}"
    fi
}

tools_submenu() {
    show_header
    echo -e " ${M}╔${HR}╗${N}"
    box_split "$M" "${M}◈${N} ${W}${BOLD}AUTOSTART, NOVNC & CACHE TOOLS${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_split "$M" " ${G}${BOLD}[1]${N} ${W}Manage VM Systemd Autostart${N}" "${D}Enable / Disable Boot Services${N}"
    box_split "$M" " ${C}${BOLD}[2]${N} ${W}Install / Verify noVNC & websockify${N}" "${D}Web Console Engine${N}"
    box_split "$M" " ${Y}${BOLD}[3]${N} ${W}Manage Shared ISO Cache${N}" "${D}View / Clear Cached Images${N}"
    box_divider "$M"
    box_split "$M" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${M}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select Tool ${D}(0-3)${W}: ${C}"
    read -r tch; printf "${N}"

    case "$tch" in
        1) toggle_vm_autostart ;;
        2) echo ""; install_novnc ;;
        3) manage_iso_cache ;;
    esac
}

# ==========================================================
# [9] DELETE VM
# ==========================================================
delete_vm_menu() {
    show_header
    pick_vm "DELETE VIRTUAL MACHINE" || return 0
    local vm_name="$PICKED_VM"
    load_vm_config "$vm_name" || return 1

    echo -ne "\n ${R}▸ ${W}Permanently delete '${vm_name}' and all its disks? Type '${BOLD}yes${N}${W}': ${R}"
    read -r conf; printf "${N}"
    [[ "$conf" != "yes" ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    echo ""
    run_step 1 1 "Deleting VM (${vm_name})" bash -c "
        $(declare -f stop_novnc_proxy stop_vm_by_name load_vm_config run_priv)
        VM_DIR='${VM_DIR}'
        stop_vm_by_name '${vm_name}' 2>/dev/null || true
        if [[ -f '/etc/systemd/system/vm-${vm_name}.service' ]]; then
            run_priv systemctl disable --now 'vm-${vm_name}.service' 2>/dev/null || true
            run_priv rm -f '/etc/systemd/system/vm-${vm_name}.service'
            run_priv systemctl daemon-reload 2>/dev/null || true
        fi
        rm -rf \
            '${VM_DIR}/${vm_name}.img' \
            '${VM_DIR}/${vm_name}-disk.qcow2' \
            '${VM_DIR}/${vm_name}-seed.iso' \
            '${VM_DIR}/${vm_name}.conf' \
            '${VM_DIR}/start-${vm_name}.sh' \
            '${VM_DIR}/logs/${vm_name}.log' \
            '${VM_DIR}/logs/${vm_name}-novnc.log' \
            '${VM_DIR}/pids/${vm_name}.pid' \
            '${VM_DIR}/pids/${vm_name}-novnc.pid' \
            '${VM_DIR}/monitors/${vm_name}.sock' \
            '${VM_DIR}/web/${vm_name}' \
            '${VM_DIR}/.${vm_name}.installed' \
            '${VM_DIR}/.${vm_name}.rebooted'
    "
    echo -e "\n ${G}✓ VM '${vm_name}' deleted completely.${N}"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
mkdir -p "$VM_DIR"

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}QEMU MULTI-VM${N}${C}]═[${D}SELECT 0-9${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1) create_new_vm; echo ""; read -rp " Press Enter to return to menu..." ;;
        2) start_vm_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        3) stop_vm_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        4) vm_info_console_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        5) edit_resize_clone_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        6) fix_vm_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        7) tools_submenu; echo ""; read -rp " Press Enter to return to menu..." ;;
        8) setup_idx_tool; echo ""; read -rp " Press Enter to return to menu..." ;;
        9) delete_vm_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}QEMU MULTI-VM HUB ${M}|${Y} SPARK TECH | SKA${N}"
            echo -e " ${G}▸ Background VMs & noVNC services continue running safely.${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-9.${N}"
            sleep 0.9
            ;;
    esac
done
