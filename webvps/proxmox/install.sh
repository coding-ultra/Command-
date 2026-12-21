#!/usr/bin/env bash
# ==============================================================================
#  PROXMOX VE & CONVOY NODE MANAGER — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_proxmox_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Neon Cyber Color Palette (SPARK TECH | SKA)
M="\e[95m"          # Neon Magenta
C="\e[96m"          # Electric Cyan
B="\e[94m"          # Neon Blue
G="\e[92m"          # Neon Green
Y="\e[93m"          # Bright Yellow
R="\e[91m"          # Bright Red
W="\e[97m"          # Pure White
D="\e[90m"          # Dim Gray
V="\e[38;5;141m"    # Neon Violet
BOLD="\e[1m"
N="\e[0m"

# Exact 75-char Inner Box Width
BOX_W=75
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
THIN=$(printf '─%.0s' $(seq 1 71))
LINE=$(printf '─%.0s' $(seq 1 "$BOX_W"))

# Global Configuration
TOKEN_FILE="/root/proxmox_convoy_token.txt"
OS_ID=""
OS_VER=""
OS_CODENAME=""
SYS_OS=""
SYS_RAM=""
SYS_IP=""
SYS_NODE=""

# Template Scanner Arrays
TPL_IDS=()
TPL_NAMES=()

# Cloud-Init Image URLs
IMG_UBU22="https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img"
IMG_UBU24="https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
IMG_DEB12="https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-generic-amd64.qcow2"
IMG_DEB13="https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2"

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Exact UTF-8 visual width box row (zero border drift)
box_row() {
    local col="$1"
    local content="$2"
    local plain len pad
    plain=$(printf '%b' "$content" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
    len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m)
    len=${len// /}
    pad=$((BOX_W - 2 - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_row "$R" "${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}Please run as root: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

# Live System Telemetry
get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-127.0.0.1}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    SYS_NODE=$(ascii_clean "$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo 'pve')")

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        OS_ID="${ID,,}"
        OS_VER="${VERSION_ID:-}"
        OS_CODENAME="${VERSION_CODENAME:-}"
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

# Typing Effect
type_text() {
    local text="$1"
    local delay="${2:-0.015}"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

# Animated Module Transition
transition_anim() {
    local label="$1"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    printf "\e[?25l"
    echo ""
    for ((k=0; k<10; k++)); do
        local idx=$((k % ${#frames[@]}))
        printf "\r ${M}${frames[$idx]} ${C}%-52s${N}" "$label..."
        sleep 0.045
    done
    printf "\r ${G}✓ ${W}${BOLD}%-52s${N}\n" "$label - Ready"
    sleep 0.2
    printf "\e[?25h"
}

# Live Spinner + Progress Bar Runner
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
        echo -e "\n ${R}▸ Error Details:${N}"
        if [[ -s "$TMP_LOG" ]]; then
            tail -n 15 "$TMP_LOG" | sed "s/^/   /"
        else
            echo "   Command exited with status ${rc}."
        fi
        echo ""
        return "$rc"
    fi
}

print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

# Startup Splash Animation (PROXMOX VE Logo — Exact 75-char inner box)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_empty "$C"
    box_row "$C" "            ${M}${BOLD}█▀█╗ █▀█╗ █▀█╗ █ █╗ █▄ ▄█╗ █▀█╗ █ █╗${N}   ${W}${BOLD}█ █╗ █▀▀╗${N}"
    box_row "$C" "            ${V}${BOLD}█▀▀╝ █▀▄╝ █ █║ ▄▀▄║ █ ▀ █║ █ █║ ▄▀▄║${N}   ${C}${BOLD}█ █║ █▀▀╝${N}"
    box_row "$C" "            ${B}${BOLD}▀╝   ▀ ▀╝ ▀▀▀╝ ▀ ▀╝ ▀   ▀╝ ▀▀▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀▄▀╝ ▀▀▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "     ${M}✦${N}  ${W}${BOLD}PROXMOX VE MANAGER${N}  ${C}|${N}  ${W}CONVOY READY${N}  ${C}|${N}  ${Y}${BOLD}SPARK TECH | SKA${N}  ${M}✦${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    local width=42
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar="" ebar=""
        for ((i=0; i<filled; i++)); do fbar+="█"; done
        for ((i=0; i<empty; i++)); do ebar+="░"; done
        local sidx=$(( (p / 5) % ${#spin[@]} ))
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Proxmox VE Manager...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!            ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live Telemetry
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_row "$M" "            ${C}${BOLD}█▀█╗ █▀█╗ █▀█╗ █ █╗ █▄ ▄█╗ █▀█╗ █ █╗${N}   ${W}${BOLD}█ █╗ █▀▀╗${N}"
    box_row "$M" "            ${V}${BOLD}█▀▀╝ █▀▄╝ █ █║ ▄▀▄║ █ ▀ █║ █ █║ ▄▀▄║${N}   ${C}${BOLD}█ █║ █▀▀╝${N}"
    box_row "$M" "            ${B}${BOLD}▀╝   ▀ ▀╝ ▀▀▀╝ ▀ ▀╝ ▀   ▀╝ ▀▀▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀▄▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${G}● ONLINE${N} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'PROXMOX VE & CONVOY NODE MANAGER')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install Proxmox VE')${N}${D}$(printf '%26.26s' 'Debian 12/13 (amd64)')${N}"
    box_row "$C" " ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Post-Install Fix')${N}${D}$(printf '%26.26s' 'No-Sub Repo & Remove Nag')${N}"
    box_row "$C" " ${C}${BOLD}[3]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'Create Convoy API Token')${N}${D}$(printf '%26.26s' 'Auto root@pam!convoy')${N}"
    box_row "$C" " ${V}${BOLD}[4]${N}  ${V}▸${N} ${W}$(printf '%-34.34s' 'Build Cloud-Init OS Templates')${N}${D}$(printf '%26.26s' 'Ubuntu 22/24 & Debian 12/13')${N}"
    box_row "$C" " ${B}${BOLD}[5]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Node, Storage & VM Info')${N}${D}$(printf '%26.26s' 'pvesm, Bridges & qm list')${N}"
    box_row "$C" " ${R}${BOLD}[6]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall Menu')${N}${D}$(printf '%26.26s' 'Proxmox / Templates / All')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit Proxmox Manager')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title
    title=$(ascii_clean "$1")
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    box_row "$border_col" "${M}✦${N} ${C}${BOLD}PROXMOX VE${N}  ${D}»${N}  ${W}${BOLD}${title:0:52}${N}"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# OPTION [1]: INSTALL PROXMOX VE (ON DEBIAN 12 / 13)
# ==========================================================
configure_pve_hosts() {
    local fqdn="$1"
    local short_name="${fqdn%%.*}"
    local ip_addr="$2"

    hostnamectl set-hostname "$short_name" 2>/dev/null || echo "$short_name" > /etc/hostname
    cp -f /etc/hosts /etc/hosts.bak 2>/dev/null || true

    sed -i '/^127\.0\.1\.1/d' /etc/hosts
    sed -i "/[[:space:]]${short_name}\([[:space:]]\|$\)/d" /etc/hosts
    echo "${ip_addr} ${fqdn} ${short_name}" >> /etc/hosts
}

setup_pve_repo() {
    local code="${OS_CODENAME}"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y || return 1
    apt-get install -y curl gnupg ca-certificates debconf-utils || return 1

    mkdir -p /usr/share/keyrings
    curl -fsSL "https://enterprise.proxmox.com/debian/proxmox-release-${code}.gpg" -o "/usr/share/keyrings/proxmox-release-${code}.gpg" || return 1
    chmod 644 "/usr/share/keyrings/proxmox-release-${code}.gpg"

    cat <<EOF > /etc/apt/sources.list.d/pve-install-repo.list
deb [signed-by=/usr/share/keyrings/proxmox-release-${code}.gpg] http://download.proxmox.com/debian/pve ${code} pve-no-subscription
EOF

    apt-get update -y && apt-get full-upgrade -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold"
}

install_pve_packages() {
    export DEBIAN_FRONTEND=noninteractive
    echo "postfix postfix/main_mailer_type string 'Local only'" | debconf-set-selections
    echo "postfix postfix/mailname string $(hostname -f 2>/dev/null || hostname)" | debconf-set-selections

    apt-get install -y proxmox-default-kernel || return 1
    apt-get install -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
        proxmox-ve postfix open-iscsi chrony || return 1

    rm -f /etc/apt/sources.list.d/pve-enterprise.list /etc/apt/sources.list.d/pve-enterprise.sources
    apt-get remove -y os-prober >/dev/null 2>&1 || true
    update-grub >/dev/null 2>&1 || true
}

install_proxmox_ve() {
    show_sub_header "INSTALL PROXMOX VE (DEBIAN 12 / 13)" "$G"

    get_sys_info
    local arch
    arch=$(dpkg --print-architecture 2>/dev/null || uname -m)

    if [[ "$arch" != "amd64" && "$arch" != "x86_64" ]]; then
        echo -e " ${R}✕ Unsupported CPU architecture: ${W}${arch}${N}"
        echo -e " ${D}  Official Proxmox VE requires 64-bit x86_64 (amd64).${N}"
        return 1
    fi

    if [[ "$OS_ID" != "debian" || ( "$OS_CODENAME" != "bookworm" && "$OS_CODENAME" != "trixie" ) ]]; then
        echo -e " ${R}✕ Official Proxmox VE installer requires Debian 12 (bookworm) or Debian 13 (trixie).${N}"
        echo -e " ${D}  Detected: ${W}${OS_ID} ${OS_VER} (${OS_CODENAME})${N}"
        return 1
    fi

    if command -v pveversion >/dev/null 2>&1; then
        echo -e " ${Y}▸ Proxmox VE is already installed: ${W}$(pveversion)${N}"
        echo -ne " ${Y}▸ ${W}Continue anyway? ${D}(y/N)${W}: ${G}"
        read -r cont
        printf "${N}"
        [[ ! "$cont" =~ ^[Yy]$ ]] && return 0
    fi

    echo -e " ${C}▸${N} ${D}Detected OS :${N} ${G}${BOLD}Debian ${OS_VER} (${OS_CODENAME})${N}"
    echo -e " ${C}▸${N} ${D}Server IPv4 :${N} ${W}${SYS_IP}${N}"
    echo -e " ${D}${LINE}${N}\n"

    echo -ne " ${C}▸ ${W}Node FQDN / Hostname ${D}[Default: pve.local]${W}: ${C}"
    read -r pve_fqdn
    printf "${N}"
    pve_fqdn=$(ascii_clean "${pve_fqdn:-pve.local}")

    echo -ne " ${C}▸ ${W}Server Static IPv4 ${D}[Default: ${SYS_IP}]${W}: ${C}"
    read -r pve_ip
    printf "${N}"
    pve_ip=$(ascii_clean "${pve_ip:-$SYS_IP}")

    echo -ne "\n ${Y}▸ ${W}Proceed with Proxmox VE installation on ${C}${pve_fqdn} (${pve_ip})${W}? ${D}(y/n)${W}: ${G}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    print_section "01" "CONFIGURING HOSTS & REPOSITORIES"
    run_step 1 3 "Configuring /etc/hosts & hostname" configure_pve_hosts "$pve_fqdn" "$pve_ip" || return 1
    run_step 2 3 "Adding Proxmox VE repo & upgrading OS" setup_pve_repo || return 1

    print_section "02" "INSTALLING PROXMOX VE & KERNEL"
    run_step 3 3 "Installing Proxmox VE (may take 5-10m)" install_pve_packages || return 1

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ PROXMOX VE INSTALLED${N}                           ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    box_row "$G" "${C}▸${N} ${D}Web Panel   :${N} ${W}${BOLD}https://${pve_ip}:8006${N}"
    box_row "$G" "${C}▸${N} ${D}Login User  :${N} ${C}root (Realm: Linux PAM)${N}"
    box_row "$G" "${Y}▸${N} ${D}Next Step   :${N} ${Y}REBOOT server to boot into Proxmox Kernel!${N}"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}\n"

    echo -ne " ${Y}▸ ${W}Reboot server now? ${D}(y/N)${W}: ${G}"
    read -r do_reboot
    printf "${N}"
    [[ "$do_reboot" =~ ^[Yy]$ ]] && reboot
}

# ==========================================================
# OPTION [2]: POST-INSTALL FIX (NO-SUB REPO & REMOVE NAG)
# ==========================================================
apply_pve_post_fix() {
    local code="${OS_CODENAME:-bookworm}"

    local f
    for f in /etc/apt/sources.list.d/pve-enterprise.list /etc/apt/sources.list.d/ceph.list; do
        [[ -f "$f" ]] && sed -i 's/^\([^#]\)/# \1/' "$f"
    done
    for f in /etc/apt/sources.list.d/pve-enterprise.sources /etc/apt/sources.list.d/ceph.sources; do
        [[ -f "$f" ]] && mv -f "$f" "${f}.disabled"
    done

    if [[ -f "/usr/share/keyrings/proxmox-release-${code}.gpg" ]]; then
        echo "deb [signed-by=/usr/share/keyrings/proxmox-release-${code}.gpg] http://download.proxmox.com/debian/pve ${code} pve-no-subscription" > /etc/apt/sources.list.d/pve-no-subscription.list
    elif [[ -f "/etc/apt/trusted.gpg.d/proxmox-release-${code}.gpg" ]]; then
        echo "deb http://download.proxmox.com/debian/pve ${code} pve-no-subscription" > /etc/apt/sources.list.d/pve-no-subscription.list
    else
        mkdir -p /usr/share/keyrings
        curl -fsSL "https://enterprise.proxmox.com/debian/proxmox-release-${code}.gpg" -o "/usr/share/keyrings/proxmox-release-${code}.gpg" || return 1
        echo "deb [signed-by=/usr/share/keyrings/proxmox-release-${code}.gpg] http://download.proxmox.com/debian/pve ${code} pve-no-subscription" > /etc/apt/sources.list.d/pve-no-subscription.list
    fi

    local js_file="/usr/share/javascript/proxmox-widget-toolkit/proxmoxlib.js"
    if [[ -f "$js_file" ]]; then
        [[ ! -f "${js_file}.bak" ]] && cp -f "$js_file" "${js_file}.bak"
        sed -Ezi.tmp "s/(Ext\.Msg\.show\(\{\s+title: gettext\('No valid sub)/void\(\{ \/\/\1/g" "$js_file" 2>/dev/null || true
        rm -f "${js_file}.tmp"
        systemctl restart pveproxy >/dev/null 2>&1 || true
    fi

    DEBIAN_FRONTEND=noninteractive apt-get update -y
}

post_install_fix() {
    show_sub_header "POST-INSTALL FIX (NO-SUB REPO & NAG)" "$Y"
    get_sys_info

    if ! command -v pveversion >/dev/null 2>&1; then
        echo -e " ${R}✕ Proxmox VE not detected on this server.${N}"
        return 1
    fi

    run_step 1 1 "Applying No-Sub repo & removing UI nag" apply_pve_post_fix || return 1
    echo -e "\n ${G}${BOLD}✓ POST-INSTALL COMPLETE${N} ${D}│${N} ${W}Clear browser cache (Ctrl+Shift+R) on Proxmox UI.${N}"
}

# ==========================================================
# OPTION [3]: AUTO-GENERATE CONVOY API TOKEN
# ==========================================================
create_convoy_token() {
    show_sub_header "AUTO-CREATE CONVOY API TOKEN" "$C"
    get_sys_info

    if ! command -v pveum >/dev/null 2>&1; then
        echo -e " ${R}✕ pveum command not found! Run this on your Proxmox VE host.${N}"
        return 1
    fi

    echo -ne " ${C}▸ ${W}Enter Token Name ${D}[Default: convoy]${W}: ${C}"
    read -r tok_name
    printf "${N}"
    tok_name=$(ascii_clean "${tok_name:-convoy}" | tr -cd 'A-Za-z0-9_-')
    [[ -z "$tok_name" ]] && tok_name="convoy"

    if pveum user token list root@pam 2>/dev/null | grep -qw "$tok_name"; then
        echo -e "\n ${Y}▸ Token '${tok_name}' already exists for root@pam.${N}"
        echo -ne " ${Y}▸ ${W}Delete old token & generate a fresh secret? ${D}(y/N)${W}: ${G}"
        read -r regen
        printf "${N}"
        if [[ "$regen" =~ ^[Yy]$ ]]; then
            pveum user token remove root@pam "$tok_name" >/dev/null 2>&1 || true
        else
            echo -e "\n ${D}○ Cancelled.${N}"
            return 0
        fi
    fi

    local raw_out token_id token_val
    raw_out=$(pveum user token add root@pam "$tok_name" --privsep=0 2>&1)
    local rc=$?

    if [[ $rc -ne 0 ]]; then
        echo -e "\n ${R}✕ Failed to create API token:${N}"
        echo "$raw_out" | sed 's/^/   /'
        return 1
    fi

    token_id="root@pam!${tok_name}"
    token_val=$(awk -F'│' '/value/ {gsub(/^[ \t]+|[ \t]+$/, "", $3); print $3}' <<< "$raw_out")
    [[ -z "$token_val" ]] && token_val=$(awk -F'|' '/value/ {gsub(/^[ \t]+|[ \t]+$/, "", $3); print $3}' <<< "$raw_out")

    local storages bridges
    storages=$(pvesm status 2>/dev/null | awk 'NR>1 && $3=="active" {print $1}' | paste -sd ', ' -)
    bridges=$(ip -o link show type bridge 2>/dev/null | awk -F': ' '{print $2}' | paste -sd ', ' -)
    [[ -z "$storages" ]] && storages="local-lvm"
    [[ -z "$bridges" ]] && bridges="vmbr0"

    cat <<EOF > "$TOKEN_FILE"
========================================
 PROXMOX -> CONVOY PANEL NODE DETAILS
 Date: $(date)
========================================
Proxmox Host / IP : ${SYS_IP}
Proxmox Port      : 8006
Cluster Node Name : ${SYS_NODE}
Token ID          : ${token_id}
Token Secret      : ${token_val:-See raw output below}
Active Storages   : ${storages}
Network Bridges   : ${bridges}
========================================
${raw_out}
EOF
    chmod 600 "$TOKEN_FILE"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ CONVOY API TOKEN GENERATED${N}                     ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    box_row "$G" "${C}▸${N} ${D}Proxmox IP  :${N} ${W}${BOLD}${SYS_IP}${N} ${D}(Port: 8006)${N}"
    box_row "$G" "${C}▸${N} ${D}Node Name   :${N} ${W}${BOLD}${SYS_NODE}${N}"
    box_row "$G" "${C}▸${N} ${D}Token ID    :${N} ${Y}${BOLD}${token_id}${N}"
    if [[ -n "$token_val" ]]; then
        box_row "$G" "${C}▸${N} ${D}Token Secret:${N} ${G}${BOLD}${token_val}${N}"
    fi
    box_row "$G" "${C}▸${N} ${D}Storages    :${N} ${C}${storages:0:52}${N}"
    box_row "$G" "${C}▸${N} ${D}Bridges     :${N} ${C}${bridges:0:52}${N}"
    box_row "$G" "${C}▸${N} ${D}Saved File  :${N} ${W}${TOKEN_FILE}${N}"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"

    if [[ -z "$token_val" ]]; then
        echo -e "\n ${Y}▸ Raw Token Output:${N}"
        echo "$raw_out"
    fi
}

# ==========================================================
# OPTION [4]: CLOUD-INIT OS TEMPLATE BUILDER
# ==========================================================
create_single_template() {
    local vmid="$1"
    local name="$2"
    local url="$3"
    local storage="$4"
    local bridge="$5"
    local img_file="/tmp/pve_tpl_${vmid}_$$.img"

    rm -f "$img_file"
    curl -fsSL -o "$img_file" "$url" || { rm -f "$img_file"; return 1; }

    if qm status "$vmid" >/dev/null 2>&1; then
        qm destroy "$vmid" --purge >/dev/null 2>&1 || { rm -f "$img_file"; return 1; }
    fi

    qm create "$vmid" \
        --name "$name" \
        --memory 1024 \
        --cores 1 \
        --net0 "virtio,bridge=${bridge}" \
        --ostype l26 || { rm -f "$img_file"; return 1; }

    if ! qm set "$vmid" --scsihw virtio-scsi-pci --scsi0 "${storage}:0,import-from=${img_file}" >/dev/null 2>&1; then
        local imp_out vol_id
        imp_out=$(qm importdisk "$vmid" "$img_file" "$storage" 2>&1) || { echo "$imp_out"; rm -f "$img_file"; return 1; }
        vol_id=$(grep -oE "'[^']+'" <<< "$imp_out" | tail -n 1 | tr -d "'")
        [[ -z "$vol_id" ]] && vol_id="${storage}:vm-${vmid}-disk-0"
        qm set "$vmid" --scsihw virtio-scsi-pci --scsi0 "$vol_id" || { rm -f "$img_file"; return 1; }
    fi

    qm set "$vmid" \
        --ide2 "${storage}:cloudinit" \
        --boot order=scsi0 \
        --serial0 socket \
        --vga serial0 \
        --agent enabled=1 || { rm -f "$img_file"; return 1; }

    qm template "$vmid" || { rm -f "$img_file"; return 1; }
    rm -f "$img_file"
}

build_os_templates() {
    show_sub_header "CLOUD-INIT OS TEMPLATE BUILDER" "$V"

    if ! command -v qm >/dev/null 2>&1; then
        echo -e " ${R}✕ qm command not found! Run this on your Proxmox VE host.${N}"
        return 1
    fi

    echo -e " ${V}${BOLD}◈ AVAILABLE STORAGES${N}"
    echo -e " ${D}${LINE}${N}"
    pvesm status 2>/dev/null | sed 's/^/   /'
    echo -e " ${D}${LINE}${N}\n"

    local def_storage
    def_storage=$(pvesm status 2>/dev/null | awk 'NR>1 && $3=="active" && $1=="local-lvm" {print $1; exit}')
    [[ -z "$def_storage" ]] && def_storage=$(pvesm status 2>/dev/null | awk 'NR>1 && $3=="active" {print $1; exit}')
    [[ -z "$def_storage" ]] && def_storage="local-lvm"

    local def_bridge
    def_bridge=$(ip -o link show type bridge 2>/dev/null | awk -F': ' '{print $2; exit}')
    [[ -z "$def_bridge" ]] && def_bridge="vmbr0"

    echo -ne " ${C}▸ ${W}Target Storage ${D}[Default: ${def_storage}]${W}: ${C}"
    read -r tpl_storage
    printf "${N}"
    tpl_storage=$(ascii_clean "${tpl_storage:-$def_storage}")

    echo -ne " ${C}▸ ${W}Network Bridge ${D}[Default: ${def_bridge}]${W}: ${C}"
    read -r tpl_bridge
    printf "${N}"
    tpl_bridge=$(ascii_clean "${tpl_bridge:-$def_bridge}")

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'SELECT OS TEMPLATE TO BUILD')${N}${D}$(printf '%24.24s' '[ CLOUD-INIT READY ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Ubuntu 22.04 LTS (Jammy)')${N}${D}$(printf '%26.26s' 'VMID: 9000')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'Ubuntu 24.04 LTS (Noble)')${N}${D}$(printf '%26.26s' 'VMID: 9001')${N}"
    box_row "$C" " ${V}${BOLD}[3]${N}  ${V}▸${N} ${W}$(printf '%-34.34s' 'Debian 12 (Bookworm)')${N}${D}$(printf '%26.26s' 'VMID: 9002')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Debian 13 (Trixie)')${N}${D}$(printf '%26.26s' 'VMID: 9003')${N}"
    box_row "$C" " ${Y}${BOLD}[5]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Build ALL 4 OS Templates')${N}${D}$(printf '%26.26s' 'VMIDs: 9000 - 9003')${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Back to Main Menu')${N}${D}$(printf '%26.26s' 'Cancel')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Choose Template ${D}(0-5)${W}: ${G}"
    read -r t_opt
    printf "${N}\n"

    case "$t_opt" in
        1)
            run_step 1 1 "Building Ubuntu 22.04 (VMID 9000)" create_single_template 9000 "ubuntu-22.04-template" "$IMG_UBU22" "$tpl_storage" "$tpl_bridge" || return 1
            ;;
        2)
            run_step 1 1 "Building Ubuntu 24.04 (VMID 9001)" create_single_template 9001 "ubuntu-24.04-template" "$IMG_UBU24" "$tpl_storage" "$tpl_bridge" || return 1
            ;;
        3)
            run_step 1 1 "Building Debian 12 (VMID 9002)" create_single_template 9002 "debian-12-template" "$IMG_DEB12" "$tpl_storage" "$tpl_bridge" || return 1
            ;;
        4)
            run_step 1 1 "Building Debian 13 (VMID 9003)" create_single_template 9003 "debian-13-template" "$IMG_DEB13" "$tpl_storage" "$tpl_bridge" || return 1
            ;;
        5)
            run_step 1 4 "Building Ubuntu 22.04 (VMID 9000)" create_single_template 9000 "ubuntu-22.04-template" "$IMG_UBU22" "$tpl_storage" "$tpl_bridge" || return 1
            run_step 2 4 "Building Ubuntu 24.04 (VMID 9001)" create_single_template 9001 "ubuntu-24.04-template" "$IMG_UBU24" "$tpl_storage" "$tpl_bridge" || return 1
            run_step 3 4 "Building Debian 12 (VMID 9002)" create_single_template 9002 "debian-12-template" "$IMG_DEB12" "$tpl_storage" "$tpl_bridge" || return 1
            run_step 4 4 "Building Debian 13 (VMID 9003)" create_single_template 9003 "debian-13-template" "$IMG_DEB13" "$tpl_storage" "$tpl_bridge" || return 1
            ;;
        0|"")
            return 0
            ;;
        *)
            echo -e " ${R}✕ Invalid selection.${N}"
            return 1
            ;;
    esac

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ OS TEMPLATE(S) READY FOR CONVOY${N}                ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" "${C}▸${N} ${D}Storage / Bridge :${N} ${W}${tpl_storage} / ${tpl_bridge}${N}"
    box_row "$G" "${C}▸${N} ${D}Convoy Linking   :${N} ${C}Add VMID (9000-9003) in Convoy -> Templates${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [5]: NODE, STORAGE & VM DIAGNOSTICS
# ==========================================================
show_node_info() {
    show_sub_header "PROXMOX NODE, STORAGE & VM INFO" "$B"
    get_sys_info

    echo -e " ${C}▸${N} ${D}Node Name   :${N} ${W}${BOLD}${SYS_NODE}${N}"
    echo -e " ${C}▸${N} ${D}IPv4 Address:${N} ${W}${SYS_IP}${N} ${D}(Web UI: https://${SYS_IP}:8006)${N}"
    if command -v pveversion >/dev/null 2>&1; then
        echo -e " ${C}▸${N} ${D}PVE Version :${N} ${G}$(pveversion)${N}"
    else
        echo -e " ${Y}▸${N} ${D}PVE Version :${N} ${R}Not Installed${N}"
    fi

    echo -e "\n ${M}${BOLD}◈ NETWORK BRIDGES${N}"
    echo -e " ${D}${LINE}${N}"
    ip -br addr show type bridge 2>/dev/null | sed 's/^/   /' || echo "   No bridges found."

    if command -v pvesm >/dev/null 2>&1; then
        echo -e "\n ${M}${BOLD}◈ PROXMOX STORAGES (pvesm status)${N}"
        echo -e " ${D}${LINE}${N}"
        pvesm status 2>/dev/null | sed 's/^/   /'
    fi

    if command -v qm >/dev/null 2>&1; then
        echo -e "\n ${M}${BOLD}◈ VMs & TEMPLATES (qm list)${N}"
        echo -e " ${D}${LINE}${N}"
        qm list 2>/dev/null | sed 's/^/   /'
    fi
}

# ==========================================================
# OPTION [6]: UNINSTALL HELPERS & 3 SUB-OPTIONS
# ==========================================================
destroy_vm_safe() {
    local vmid="$1"
    qm stop "$vmid" --skiplock 1 >/dev/null 2>&1 || qm stop "$vmid" >/dev/null 2>&1 || true
    qm unlock "$vmid" >/dev/null 2>&1 || true
    qm destroy "$vmid" --purge --destroy-unreferenced-disks 1 >/dev/null 2>&1 || \
    qm destroy "$vmid" --purge >/dev/null 2>&1
}

scan_os_templates() {
    TPL_IDS=()
    TPL_NAMES=()
    command -v qm >/dev/null 2>&1 || return 1

    local vmid name cfg
    while read -r vmid name _; do
        [[ ! "$vmid" =~ ^[0-9]+$ ]] && continue
        cfg=$(qm config "$vmid" 2>/dev/null || true)
        if grep -qE '^template:[[:space:]]*1' <<< "$cfg"; then
            TPL_IDS+=("$vmid")
            TPL_NAMES+=("${name:-template-${vmid}}")
        fi
    done < <(qm list 2>/dev/null | awk 'NR>1 {print $1, $2}')
}

ensure_debian_kernel() {
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y || true
    apt-get install -y linux-image-amd64 || return 1
}

purge_all_vms_and_templates() {
    if command -v qm >/dev/null 2>&1; then
        local vmid
        while read -r vmid _; do
            [[ ! "$vmid" =~ ^[0-9]+$ ]] && continue
            destroy_vm_safe "$vmid" || true
        done < <(qm list 2>/dev/null | awk 'NR>1 {print $1}')
    fi

    if command -v pct >/dev/null 2>&1; then
        local ctid
        while read -r ctid _; do
            [[ ! "$ctid" =~ ^[0-9]+$ ]] && continue
            pct stop "$ctid" --skiplock 1 >/dev/null 2>&1 || pct stop "$ctid" >/dev/null 2>&1 || true
            pct unlock "$ctid" >/dev/null 2>&1 || true
            pct destroy "$ctid" --purge >/dev/null 2>&1 || true
        done < <(pct list 2>/dev/null | awk 'NR>1 {print $1}')
    fi

    rm -f /tmp/pve_tpl_*.img
}

purge_proxmox_only() {
    local wipe_vz="${1:-0}"
    export DEBIAN_FRONTEND=noninteractive
    touch /please-remove-proxmox-ve

    local svc
    for svc in pveproxy pvedaemon pvestatd pve-ha-lrm pve-ha-crm pve-firewall pvescheduler pve-cluster corosync; do
        systemctl stop "$svc" 2>/dev/null || true
        systemctl disable "$svc" 2>/dev/null || true
    done

    local pkgs=()
    mapfile -t pkgs < <(dpkg-query -W -f='${Package}\n' 'proxmox-*' 'pve-*' 'qemu-server' 'libpve-*' 'corosync' 'lxc-pve' 'novnc-pve' 'spiceterm' 'vncterm' 2>/dev/null | sort -u)
    if ((${#pkgs[@]} > 0)); then
        apt-get purge -y "${pkgs[@]}" || apt-get purge -y proxmox-ve pve-manager pve-cluster || {
            rm -f /please-remove-proxmox-ve
            return 1
        }
    fi

    rm -f /please-remove-proxmox-ve
    rm -f /etc/apt/sources.list.d/pve-install-repo.list \
          /etc/apt/sources.list.d/pve-no-subscription.list \
          /etc/apt/sources.list.d/pve-enterprise.list \
          /etc/apt/sources.list.d/pve-enterprise.sources \
          /etc/apt/sources.list.d/pve-enterprise.sources.disabled \
          /etc/apt/sources.list.d/ceph.list \
          /etc/apt/sources.list.d/ceph.sources \
          /etc/apt/sources.list.d/ceph.sources.disabled \
          /usr/share/keyrings/proxmox-release-*.gpg

    rm -rf /etc/pve /var/lib/pve-cluster /var/lib/pve-manager /var/log/pve /var/log/pveproxy /etc/corosync "$TOKEN_FILE"
    [[ "$wipe_vz" -eq 1 ]] && rm -rf /var/lib/vz

    apt-get autoremove -y --purge || true
    apt-get update -y || true
    update-grub >/dev/null 2>&1 || true
}

# --- SUB-OPTION [1]: UNINSTALL ONLY PROXMOX VE ---
uninstall_only_proxmox() {
    show_sub_header "UNINSTALL ONLY PROXMOX VE" "$Y"

    if ! command -v pveversion >/dev/null 2>&1 && ! dpkg -l proxmox-ve >/dev/null 2>&1; then
        echo -e " ${Y}▸ Proxmox VE does not appear to be installed on this server.${N}"
        return 0
    fi

    echo -e " ${Y}${BOLD}◈ UNINSTALL ONLY PROXMOX VE${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Installs standard Debian kernel (linux-image-amd64) safely first${N}"
    echo -e " ${W}▸ Removes Proxmox VE packages, services, repos & /etc/pve configs${N}"
    echo -e " ${W}▸ Does NOT destroy /var/lib/vz or raw VM/template disk volumes${N}\n"

    echo -ne " ${R}▸ ${W}Confirm uninstall ONLY Proxmox VE? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    echo ""
    run_step 1 2 "Ensuring standard Debian kernel" ensure_debian_kernel || return 1
    run_step 2 2 "Purging Proxmox VE & updating GRUB" purge_proxmox_only 0 || return 1

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ PROXMOX VE UNINSTALLED${N}                         ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" "${Y}▸${N} ${D}Next Step :${N} ${Y}Reboot now to switch back to standard Debian kernel.${N}"
    echo -e " ${G}╚${HR}╝${N}\n"

    echo -ne " ${Y}▸ ${W}Reboot server now? ${D}(y/N)${W}: ${G}"
    read -r do_reboot
    printf "${N}"
    [[ "$do_reboot" =~ ^[Yy]$ ]] && reboot
}

# --- SUB-OPTION [2]: UNINSTALL ONLY OS TEMPLATE(S) WITH SELECTOR ---
uninstall_only_templates() {
    show_sub_header "UNINSTALL ONLY OS TEMPLATE(S)" "$V"

    if ! command -v qm >/dev/null 2>&1; then
        echo -e " ${R}✕ qm command not found! Proxmox VE is required to manage OS templates.${N}"
        return 1
    fi

    scan_os_templates

    if ((${#TPL_IDS[@]} == 0)); then
        echo -e " ${Y}▸ No Cloud-Init / VM OS templates found on this node.${N}"
        echo -ne "\n ${C}▸ ${W}Enter a VMID manually to delete (or press Enter to go back): ${C}"
        read -r manual_id
        printf "${N}"
        [[ -z "$manual_id" ]] && return 0
        if [[ ! "$manual_id" =~ ^[0-9]+$ ]] || ! qm status "$manual_id" >/dev/null 2>&1; then
            echo -e " ${R}✕ VMID '${manual_id}' not found.${N}"
            return 1
        fi
        echo -ne " ${R}▸ ${W}Delete VMID ${Y}${manual_id}${W} permanently? ${D}(y/N)${W}: ${R}"
        read -r conf_m
        printf "${N}"
        [[ ! "$conf_m" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }
        echo ""
        run_step 1 1 "Deleting VMID ${manual_id}" destroy_vm_safe "$manual_id" || return 1
        return 0
    fi

    echo -e " ${V}╔${HR}╗${N}"
    box_row "$V" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'SELECT OS TEMPLATE(S) TO DELETE')${N}${D}$(printf '%24.24s' "[ FOUND: ${#TPL_IDS[@]} ]")${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_empty "$V"

    local i num
    for ((i=0; i<${#TPL_IDS[@]}; i++)); do
        num=$((i + 1))
        box_row "$V" " ${C}${BOLD}[${num}]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' "${TPL_NAMES[$i]}")${N}${D}$(printf '%26.26s' "VMID: ${TPL_IDS[$i]}")${N}"
    done

    box_empty "$V"
    echo -e " ${V}║  ${D}${THIN}${V}  ║${N}"
    box_row "$V" " ${R}${BOLD}[A]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Delete ALL OS Templates')${N}${D}$(printf '%26.26s' "Purge All ${#TPL_IDS[@]} Templates")${N}"
    box_row "$V" " ${Y}${BOLD}[M]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Enter Custom VMID Manually')${N}${D}$(printf '%26.26s' 'Specific VMID')${N}"
    box_row "$V" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Back to Uninstall Menu')${N}${D}$(printf '%26.26s' 'Cancel')${N}"
    echo -e " ${V}╚${HR}╝${N}\n"

    echo -e " ${D}  Tip: Enter single (e.g. 1), multiple (e.g. 1 3 or 1,2), A, M, or 0.${N}"
    echo -ne " ${C}▸ ${W}Select template(s) to uninstall : ${R}"
    read -r sel_raw
    printf "${N}"

    [[ -z "$sel_raw" || "$sel_raw" == "0" ]] && return 0

    local del_ids=()
    local del_names=()

    if [[ "${sel_raw,,}" == "a" ]]; then
        del_ids=("${TPL_IDS[@]}")
        del_names=("${TPL_NAMES[@]}")
    elif [[ "${sel_raw,,}" == "m" ]]; then
        echo -ne " ${C}▸ ${W}Enter exact VMID to delete : ${R}"
        read -r custom_id
        printf "${N}"
        if [[ ! "$custom_id" =~ ^[0-9]+$ ]] || ! qm status "$custom_id" >/dev/null 2>&1; then
            echo -e "\n ${R}✕ Invalid or non-existent VMID: ${custom_id}${N}"
            return 1
        fi
        del_ids=("$custom_id")
        del_names=("VMID-${custom_id}")
    else
        local normalized token idx
        normalized="${sel_raw//,/ }"
        for token in $normalized; do
            if [[ "$token" =~ ^[0-9]+$ ]] && ((token >= 1 && token <= ${#TPL_IDS[@]})); then
                idx=$((token - 1))
                del_ids+=("${TPL_IDS[$idx]}")
                del_names+=("${TPL_NAMES[$idx]}")
            else
                echo -e "\n ${R}✕ Invalid selection token: ${token}${N}"
                return 1
            fi
        done
    fi

    if ((${#del_ids[@]} == 0)); then
        echo -e "\n ${R}✕ No valid templates selected.${N}"
        return 1
    fi

    echo -e "\n ${Y}▸ Selected for permanent deletion:${N}"
    for ((i=0; i<${#del_ids[@]}; i++)); do
        echo -e "   ${R}✕${N} ${W}${del_names[$i]}${N} ${D}(VMID: ${del_ids[$i]})${N}"
    done

    echo -ne "\n ${R}▸ ${W}Confirm permanent delete of ${#del_ids[@]} template(s)? ${D}(y/N)${W}: ${R}"
    read -r conf_del
    printf "${N}"
    [[ ! "$conf_del" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    echo ""
    local total_del=${#del_ids[@]} step_n
    for ((i=0; i<total_del; i++)); do
        step_n=$((i + 1))
        run_step "$step_n" "$total_del" "Removing ${del_names[$i]} (${del_ids[$i]})" destroy_vm_safe "${del_ids[$i]}" || true
    done

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ TEMPLATE CLEANUP COMPLETE${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# --- SUB-OPTION [3]: UNINSTALL ALL (TEMPLATES + VMs + PROXMOX) ---
uninstall_all_proxmox() {
    show_sub_header "UNINSTALL ALL (PROXMOX + TEMPLATES + VMs)" "$R"

    echo -e " ${R}${BOLD}◈ CRITICAL WARNING — FULL WIPE${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Permanently destroys ALL OS Templates, VMs & LXC containers${N}"
    echo -e " ${W}▸ Removes Convoy API tokens & /root/proxmox_convoy_token.txt${N}"
    echo -e " ${W}▸ Installs standard Debian kernel & purges Proxmox VE + /var/lib/vz${N}\n"

    echo -ne " ${R}▸ ${W}Type ${R}${BOLD}DELETE ALL${N}${W} to confirm complete removal: ${R}"
    read -r confirm_phrase
    printf "${N}"
    if [[ "$confirm_phrase" != "DELETE ALL" ]]; then
        echo -e "\n ${D}○ Full uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 4 "Destroying all OS templates, VMs & LXC" purge_all_vms_and_templates || true
    run_step 2 4 "Removing Convoy API tokens" bash -c 'pveum user token remove root@pam convoy >/dev/null 2>&1 || true; rm -f /root/proxmox_convoy_token.txt'
    run_step 3 4 "Ensuring standard Debian kernel" ensure_debian_kernel || return 1
    run_step 4 4 "Purging Proxmox VE, configs & /var/lib/vz" purge_proxmox_only 1 || return 1

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ FULL UNINSTALL COMPLETE${N}                        ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" "${Y}▸${N} ${D}Next Step :${N} ${Y}Reboot now to boot cleanly into standard Debian.${N}"
    echo -e " ${G}╚${HR}╝${N}\n"

    echo -ne " ${Y}▸ ${W}Reboot server now? ${D}(y/N)${W}: ${G}"
    read -r do_reboot
    printf "${N}"
    [[ "$do_reboot" =~ ^[Yy]$ ]] && reboot
}

# --- MAIN UNINSTALL SUB-MENU ---
uninstall_menu() {
    while true; do
        show_sub_header "UNINSTALL MENU (PROXMOX / TEMPLATES / ALL)" "$R"

        echo -e " ${R}╔${HR}╗${N}"
        box_row "$R" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'SELECT WHAT TO UNINSTALL')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
        echo -e " ${R}╠${HR}╣${N}"
        box_empty "$R"
        box_row "$R" " ${Y}${BOLD}[1]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Only Proxmox VE')${N}${D}$(printf '%26.26s' 'Keep VM/Template Disks')${N}"
        box_row "$R" " ${V}${BOLD}[2]${N}  ${V}▸${N} ${W}$(printf '%-34.34s' 'Only OS Template(s)')${N}${D}$(printf '%26.26s' 'Select Template to Delete')${N}"
        box_row "$R" " ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall ALL')${N}${D}$(printf '%26.26s' 'Templates + VMs + Proxmox')${N}"
        box_empty "$R"
        echo -e " ${R}║  ${D}${THIN}${R}  ║${N}"
        box_row "$R" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Back to Main Menu')${N}${D}$(printf '%26.26s' 'Return')${N}"
        echo -e " ${R}╚${HR}╝${N}\n"

        echo -e " ${R}╔═[${M}${BOLD}UNINSTALL${N}${R}]═[${D}SELECT 0-3${R}]${N}"
        echo -ne " ${R}╚═${M}❯ ${W}"
        read -r u_opt
        printf "${N}"

        case "$u_opt" in
            1)
                transition_anim "Opening Proxmox VE Uninstaller"
                uninstall_only_proxmox
                echo ""
                read -rp " Press Enter to return to Uninstall Menu..."
                ;;
            2)
                transition_anim "Scanning OS Templates"
                uninstall_only_templates
                echo ""
                read -rp " Press Enter to return to Uninstall Menu..."
                ;;
            3)
                transition_anim "Opening Full Proxmox Wipe"
                uninstall_all_proxmox
                echo ""
                read -rp " Press Enter to return to Uninstall Menu..."
                ;;
            0|b|B)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid selection! Please choose 0-3.${N}"
                sleep 0.9
                ;;
        esac
    done
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_row "$M" "                           ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "         ${C}Thank you for using ${W}${BOLD}PROXMOX MANAGER ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Proxmox VE Manager safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# INITIALIZE & MAIN LOOP
# ==========================================================
check_root
startup_animation

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}PROXMOX VE${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Opening Proxmox VE Installer"
            install_proxmox_ve
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            transition_anim "Opening Post-Install Fix"
            post_install_fix
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            transition_anim "Opening Convoy API Token Generator"
            create_convoy_token
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            transition_anim "Opening Cloud-Init OS Template Builder"
            build_os_templates
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            transition_anim "Loading Proxmox Node Diagnostics"
            show_node_info
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            transition_anim "Opening Uninstall Menu"
            uninstall_menu
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
