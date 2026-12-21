#!/usr/bin/env bash
# ==============================================================================
#  PUFFERPANEL AUTO INSTALLER & MANAGER — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_pufferpanel_$$.log"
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

# Global Variables
OS_ID=""
OS_NAME="Linux"
OS_FAMILY=""
SYS_OS=""
SYS_RAM=""
SYS_IP=""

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
        OS_NAME="${PRETTY_NAME:-$ID}"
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

# Detect OS Family (DEB vs RPM)
detect_os_family() {
    if [[ ! -f /etc/os-release ]]; then
        echo -e "\n ${R}✕ Error: Cannot detect operating system (/etc/os-release missing).${N}"
        return 1
    fi

    local ID="" ID_LIKE="" PRETTY_NAME=""
    # shellcheck disable=SC1091
    . /etc/os-release
    OS_ID="${ID,,}"
    OS_NAME="${PRETTY_NAME:-$ID}"

    case "$OS_ID" in
        ubuntu|debian)
            OS_FAMILY="deb"
            return 0
            ;;
        fedora|rhel|centos|almalinux|rocky)
            OS_FAMILY="rpm"
            return 0
            ;;
        *)
            if [[ "${ID_LIKE,,}" == *"debian"* || "${ID_LIKE,,}" == *"ubuntu"* ]]; then
                OS_FAMILY="deb"
                return 0
            elif [[ "${ID_LIKE,,}" == *"rhel"* || "${ID_LIKE,,}" == *"fedora"* ]]; then
                OS_FAMILY="rpm"
                return 0
            fi
            echo -e "\n ${R}✕ Unsupported OS: ${W}${OS_NAME}${N}"
            echo -e " ${D}  Supported: Ubuntu, Debian, Fedora, RHEL, CentOS, AlmaLinux, Rocky.${N}"
            return 1
            ;;
    esac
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
        tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        return "$rc"
    fi
}

print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

# Startup Splash Animation (PUFFERPANEL Logo — Exact 75-char inner box)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_empty "$C"
    box_row "$C" "        ${M}${BOLD}█▀█╗ █ █╗ █▀▀╗ █▀▀╗ █▀▀╗ █▀█╗${N}   ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}"
    box_row "$C" "        ${V}${BOLD}█▀▀╝ █ █║ █▀▀╝ █▀▀╝ █▀▀╝ █▀▄╝${N}   ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╝ █║  ${N}"
    box_row "$C" "        ${B}${BOLD}▀╝   ▀▀▀╝ ▀╝   ▀╝   ▀▀▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "     ${M}✦${N}  ${W}${BOLD}PUFFERPANEL MANAGER${N}  ${C}|${N}  ${W}AUTO-DETECT OS${N}  ${C}|${N}  ${Y}${BOLD}SPARK TECH | SKA${N}  ${M}✦${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading PufferPanel Manager...${N}" "$p"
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
    box_row "$M" "        ${C}${BOLD}█▀█╗ █ █╗ █▀▀╗ █▀▀╗ █▀▀╗ █▀█╗${N}   ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}"
    box_row "$M" "        ${V}${BOLD}█▀▀╝ █ █║ █▀▀╝ █▀▀╝ █▀▀╝ █▀▄╝${N}   ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╝ █║  ${N}"
    box_row "$M" "        ${B}${BOLD}▀╝   ▀▀▀╝ ▀╝   ▀╝   ▀▀▀╝ ▀ ▀╝${N}   ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${G}● ONLINE${N} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'PUFFERPANEL MANAGER')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install PufferPanel')${N}${D}$(printf '%26.26s' 'Auto-Detect DEB / RPM')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'Create Admin User')${N}${D}$(printf '%26.26s' 'pufferpanel user add')${N}"
    box_row "$C" " ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Restart & Check Service')${N}${D}$(printf '%26.26s' 'systemctl status')${N}"
    box_row "$C" " ${R}${BOLD}[4]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall PufferPanel')${N}${D}$(printf '%26.26s' 'Remove Package & Data')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit PufferPanel Manager')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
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
    box_row "$border_col" "${M}✦${N} ${C}${BOLD}PUFFERPANEL${N}  ${D}»${N}  ${W}${BOLD}${title:0:52}${N}"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# INSTALLATION STEP HELPERS
# ==========================================================
update_and_base_pkgs() {
    if [[ "$OS_FAMILY" == "rpm" ]]; then
        dnf update -y && dnf install -y curl wget git ca-certificates || return 1
        dnf install -y fastfetch >/dev/null 2>&1 || true
    else
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -y || return 1
        apt-get upgrade -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" || return 1
        apt-get install -y curl wget git ca-certificates gnupg || return 1
    fi
}

add_pufferpanel_repo() {
    if [[ "$OS_FAMILY" == "rpm" ]]; then
        curl -fsSL "https://packagecloud.io/install/repositories/pufferpanel/pufferpanel/script.rpm.sh?any=true" | bash
    else
        curl -fsSL "https://packagecloud.io/install/repositories/pufferpanel/pufferpanel/script.deb.sh?any=true" | bash
    fi
}

install_pufferpanel_pkg() {
    if [[ "$OS_FAMILY" == "rpm" ]]; then
        dnf install -y pufferpanel
    else
        DEBIAN_FRONTEND=noninteractive apt-get update -y && DEBIAN_FRONTEND=noninteractive apt-get install -y pufferpanel
    fi
}

enable_pufferpanel_svc() {
    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable --now pufferpanel || return 1
    systemctl restart pufferpanel || return 1
}

# ==========================================================
# OPTION [1]: INSTALL PUFFERPANEL (AUTO-DETECT OS)
# ==========================================================
install_pufferpanel() {
    show_sub_header "INSTALL PUFFERPANEL (AUTO-DETECT OS)" "$G"

    detect_os_family || return 1

    echo -e " ${C}▸${N} ${D}Detected OS :${N} ${G}${BOLD}${OS_NAME}${N} ${D}(Mode: ${OS_FAMILY^^})${N}"
    echo -e " ${C}▸${N} ${D}Web Port    :${N} ${W}8080 (HTTP)${N}"
    echo -e " ${D}${LINE}${N}"

    echo -ne "\n ${Y}▸ ${W}Proceed with PufferPanel installation? ${D}(y/n)${W}: ${G}"
    read -r confirm
    printf "${N}"
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Installation cancelled.${N}"
        return 0
    fi

    print_section "01" "SYSTEM UPDATE & DEPENDENCIES"
    run_step 1 4 "Updating OS & installing tools" update_and_base_pkgs || return 1

    print_section "02" "PUFFERPANEL REPOSITORY & PACKAGE"
    run_step 2 4 "Adding PufferPanel repository" add_pufferpanel_repo || return 1
    run_step 3 4 "Installing PufferPanel package" install_pufferpanel_pkg || return 1

    print_section "03" "ENABLE SERVICE & CREATE ADMIN USER"
    run_step 4 4 "Enabling PufferPanel service" enable_pufferpanel_svc || return 1

    echo -e "\n ${C}▸${N} ${W}Create Admin User (${BOLD}pufferpanel user add${N}${W}):${N}"
    echo -e " ${D}${LINE}${N}\n"
    pufferpanel user add

    systemctl restart pufferpanel >/dev/null 2>&1 || true

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ PUFFERPANEL SETUP COMPLETE${N}                     ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    box_row "$G" "${C}▸${N} ${D}Panel URL  :${N} ${W}${BOLD}http://${SYS_IP}:8080${N}"
    box_row "$G" "${C}▸${N} ${D}Local URL  :${N} ${C}http://localhost:8080${N}"
    box_row "$G" "${C}▸${N} ${D}OS Mode    :${N} ${G}${OS_ID^^} (${OS_FAMILY^^})${N}"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: CREATE ADMIN USER
# ==========================================================
create_admin_user() {
    show_sub_header "CREATE PUFFERPANEL ADMIN USER" "$C"
    if ! command -v pufferpanel >/dev/null 2>&1; then
        echo -e " ${R}✕ PufferPanel is not installed yet! Run Option [1] first.${N}"
        return 1
    fi
    echo -e " ${C}▸${N} ${W}Running ${BOLD}pufferpanel user add${N}${W}...${N}\n"
    pufferpanel user add
}

# ==========================================================
# OPTION [3]: SERVICE STATUS & RESTART
# ==========================================================
check_service() {
    show_sub_header "PUFFERPANEL SERVICE STATUS" "$Y"
    if ! command -v pufferpanel >/dev/null 2>&1; then
        echo -e " ${R}✕ PufferPanel is not installed on this server.${N}"
        return 1
    fi
    systemctl enable --now pufferpanel >/dev/null 2>&1 || true
    systemctl restart pufferpanel >/dev/null 2>&1 || true
    systemctl --no-pager -l status pufferpanel | head -n 18
}

# ==========================================================
# OPTION [4]: UNINSTALL PUFFERPANEL
# ==========================================================
uninstall_pufferpanel() {
    show_sub_header "UNINSTALL PUFFERPANEL" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & disables the pufferpanel systemd service${N}"
    echo -e " ${W}▸ Removes pufferpanel package, configs (/etc/pufferpanel) & data (/var/lib/pufferpanel)${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to uninstall PufferPanel? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    detect_os_family >/dev/null 2>&1 || true

    echo ""
    run_step 1 3 "Stopping PufferPanel service" bash -c 'systemctl stop pufferpanel 2>/dev/null || true; systemctl disable pufferpanel 2>/dev/null || true'
    if [[ "$OS_FAMILY" == "rpm" ]]; then
        run_step 2 3 "Removing PufferPanel package" bash -c 'dnf remove -y pufferpanel 2>/dev/null || true'
    else
        run_step 2 3 "Removing PufferPanel package" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get purge -y pufferpanel 2>/dev/null || true; DEBIAN_FRONTEND=noninteractive apt-get autoremove -y 2>/dev/null || true'
    fi
    run_step 3 3 "Cleaning configs & data" rm -rf /etc/pufferpanel /var/lib/pufferpanel /var/log/pufferpanel /etc/apt/sources.list.d/pufferpanel_pufferpanel.list /etc/yum.repos.d/pufferpanel_pufferpanel.repo

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ UNINSTALL COMPLETE${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_row "$M" "                           ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "        ${C}Thank you for using ${W}${BOLD}PUFFERPANEL MANAGER ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down PufferPanel Manager safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}PUFFERPANEL${N}${C}]═[${D}SELECT 0-4${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Opening PufferPanel Installer"
            install_pufferpanel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            transition_anim "Opening Admin User Creator"
            create_admin_user
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            transition_anim "Checking PufferPanel Service"
            check_service
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            transition_anim "Opening PufferPanel Uninstaller"
            uninstall_pufferpanel
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-4.${N}"
            sleep 0.9
            ;;
    esac
done
