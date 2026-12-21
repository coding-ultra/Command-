#!/usr/bin/env bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_rdp_only_$$.log"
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
HR=$(printf '═%.0s' {1..75})
THIN=$(printf '─%.0s' {1..71})
LINE=$(printf '─%.0s' {1..75})

# Global OS & Network Variables
OS_ID=""
OS_VER=""
OS_PRETTY=""
SYS_OS_SHORT=""
SERVER_IP=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo -e "\n ${R}✕ Please run this script as root! Use 'sudo -i' or 'sudo bash $0'.${N}\n"
        exit 1
    fi
}

# Automatic Ubuntu / Debian Detection
detect_os() {
    if [[ ! -f /etc/os-release ]]; then
        echo -e "\n ${R}✕ OS detection failed (/etc/os-release missing).${N}\n"
        exit 1
    fi

    # shellcheck disable=SC1091
    . /etc/os-release
    OS_ID="${ID,,}"
    OS_VER="${VERSION_ID:-Unknown}"
    OS_PRETTY="${PRETTY_NAME:-$ID $VERSION_ID}"

    case "$OS_ID" in
        ubuntu)
            SYS_OS_SHORT="Ubuntu ${OS_VER}"
            ;;
        debian)
            SYS_OS_SHORT="Debian ${OS_VER}"
            ;;
        *)
            if [[ "${ID_LIKE,,}" == *"ubuntu"* ]]; then
                OS_ID="ubuntu"
                SYS_OS_SHORT="Ubuntu-like"
            elif [[ "${ID_LIKE,,}" == *"debian"* ]]; then
                OS_ID="debian"
                SYS_OS_SHORT="Debian-like"
            else
                echo -e "\n ${R}✕ Unsupported OS: ${W}${OS_PRETTY}${N}"
                echo -e " ${D}  This RDP Installer supports Ubuntu & Debian (11/12/13) only.${N}\n"
                exit 1
            fi
            ;;
    esac
}

detect_server_ip() {
    SERVER_IP=$(curl -fsS --max-time 3 https://ifconfig.me 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}')
    [[ -z "$SERVER_IP" ]] && SERVER_IP="127.0.0.1"
}

# Live System & xRDP Telemetry
get_sys_info() {
    [[ -z "$SERVER_IP" ]] && detect_server_ip
    if systemctl is-active --quiet xrdp 2>/dev/null; then
        SYS_XRDP_TXT="ONLINE"
        SYS_XRDP_COL="$G"
    else
        SYS_XRDP_TXT="STOPPED"
        SYS_XRDP_COL="$R"
    fi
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
        printf "\r ${M}${frames[$idx]} ${C}%-50s${N}" "$label..."
        sleep 0.045
    done
    printf "\r ${G}✓ ${W}${BOLD}%-50s${N}\n" "$label — Ready"
    sleep 0.18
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
    local fbar=""
    local ebar=""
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
        tail -n 8 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        return "$rc"
    fi
}

# Section Title
print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

# Startup Splash Animation (RDP MANAGER)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║          ${M}${BOLD}█▀█╗ █▀▄╗ █▀█╗${N}   ${W}${BOLD}█▄ ▄█╗ ▄▀█╗ █▄ █╗ ▄▀█╗ █▀▀▀╗ █▀▀╗ █▀█╗${N}          ${C}║${N}"
        " ${C}║          ${V}${BOLD}█▀▄╝ █ █║ █▀▀╝${N}   ${C}${BOLD}█ ▀ █║ █▀█║ █ ▀█║ █▀█║ █ ▀█║ █▀▀╗ █▀▄╝${N}          ${C}║${N}"
        " ${C}║          ${B}${BOLD}▀ ▀╝ ▀▀╝  ▀╝  ${N}   ${D}${BOLD}▀   ▀╝ ▀ ▀╝ ▀  ▀╝ ▀ ▀╝ ▀▀▀▀╝ ▀▀▀╝ ▀ ▀╝${N}          ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║     ${M}✦${W}${BOLD}  UBUNTU & DEBIAN RDP  ${C}|${W}  AUTO OS DETECT  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}     ${C}║${N}"
        " ${C}╚${HR}╝${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.05
    done

    echo ""
    local width=42
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar=""
        local ebar=""
        for ((i=0; i<filled; i++)); do fbar+="█"; done
        for ((i=0; i<empty; i++)); do ebar+="░"; done
        local sidx=$(( (p / 5) % ${#spin[@]} ))
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Detected: %-18s${N}" "$p" "$SYS_OS_SHORT"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!     ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live OS & xRDP Telemetry
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║          ${C}${BOLD}█▀█╗ █▀▄╗ █▀█╗${N}   ${W}${BOLD}█▄ ▄█╗ ▄▀█╗ █▄ █╗ ▄▀█╗ █▀▀▀╗ █▀▀╗ █▀█╗${N}          ${M}║${N}"
    echo -e " ${M}║          ${V}${BOLD}█▀▄╝ █ █║ █▀▀╝${N}   ${C}${BOLD}█ ▀ █║ █▀█║ █ ▀█║ █▀█║ █ ▀█║ █▀▀╗ █▀▄╝${N}          ${M}║${N}"
    echo -e " ${M}║          ${B}${BOLD}▀ ▀╝ ▀▀╝  ▀╝  ${N}   ${D}${BOLD}▀   ▀╝ ▀ ▀╝ ▀  ▀╝ ▀ ▀╝ ▀▀▀▀╝ ▀▀▀╝ ▀ ▀╝${N}          ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_XRDP_COL}● %-7.7s${N} ${D}│${N} ${D}OS: ${C}%-18.18s${N} ${D}│${N} ${D}RDP: ${W}%-29.29s${N}  ${M}║${N}\n" "$SYS_XRDP_TXT" "$SYS_OS_SHORT" "${SERVER_IP}:3389"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    local mode_desc="Auto Mode (${SYS_OS_SHORT})"
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "UBUNTU & DEBIAN RDP INSTALLER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Full RDP (xRDP + XFCE)" "${mode_desc}"
    printf " ${C}║${N}  ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Web Browsers Installer" "Chrome / Firefox / Brave"
    printf " ${C}║${N}  ${V}${BOLD}[3]${N}  ${V}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Tailscale (VPN)" "Private Mesh & RDP Tunnel"
    printf " ${C}║${N}  ${Y}${BOLD}[4]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "xRDP Service Controls" "Start / Stop / Logs / Port"
    printf " ${C}║${N}  ${B}${BOLD}[5]${N}  ${B}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "System Full Update & Cleanup" "APT Upgrade & Autoremove"
    printf " ${C}║${N}  ${R}${BOLD}[6]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Uninstall RDP & XFCE" "Purge xRDP & Desktop Stack"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit RDP Manager" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}RDP MANAGER${N}  ${D}»${N}  ${W}${BOLD}%-53.53s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# UBUNTU-SPECIFIC RDP INSTALLATION HELPERS
# ==========================================================
ubuntu_install_packages() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq xfce4 xfce4-goodies xrdp || return 1
}

ubuntu_configure_xrdp() {
    systemctl enable --now xrdp || return 1
    echo "xfce4-session" > /root/.xsession
    echo "xfce4-session" > /etc/skel/.xsession
    cat << 'EOF' > /root/.xsessionrc
unset DBUS_SESSION_BUS_ADDRESS
exec startxfce4
EOF
    chmod +x /root/.xsession /root/.xsessionrc
    adduser xrdp ssl-cert >/dev/null 2>&1 || true
}

ubuntu_firewall_restart() {
    if command -v ufw >/dev/null 2>&1; then
        ufw allow 3389/tcp >/dev/null 2>&1 || true
    fi
    systemctl restart xrdp
}

# ==========================================================
# DEBIAN-SPECIFIC RDP INSTALLATION HELPERS (11 / 12 / 13)
# ==========================================================
debian_prepare_debconf() {
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq || return 1
    apt-get install -y -qq debconf-utils || return 1
    echo "keyboard-configuration keyboard-configuration/layout select English (US)" | debconf-set-selections
    echo "keyboard-configuration keyboard-configuration/layoutcode string us" | debconf-set-selections
    echo "keyboard-configuration keyboard-configuration/modelcode string pc105" | debconf-set-selections
}

debian_install_packages() {
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
        -o Dpkg::Options::="--force-confdef" \
        -o Dpkg::Options::="--force-confold" \
        xfce4 xfce4-goodies xrdp
}

debian_configure_xrdp() {
    systemctl enable --now xrdp || return 1
    echo "xfce4-session" > /root/.xsession
    echo "xfce4-session" > /etc/skel/.xsession
    chmod +x /root/.xsession
    adduser xrdp ssl-cert >/dev/null 2>&1 || true

    # Xwrapper fix for non-console RDP sessions on Debian
    if [[ -f /etc/X11/Xwrapper.config ]]; then
        if grep -q '^allowed_users=' /etc/X11/Xwrapper.config; then
            sed -i 's/^allowed_users=.*/allowed_users=anybody/' /etc/X11/Xwrapper.config
        else
            echo "allowed_users=anybody" >> /etc/X11/Xwrapper.config
        fi
    else
        mkdir -p /etc/X11
        echo "allowed_users=anybody" > /etc/X11/Xwrapper.config
    fi

    # Polkit Colord fix (prevents authentication popup loop on Debian XFCE)
    mkdir -p /etc/polkit-1/localauthority/50-network-manager.d
    cat << 'EOF' > /etc/polkit-1/localauthority/50-network-manager.d/45-allow-colord.pkla
[Allow Colord]
Identity=unix-user:*
Action=org.freedesktop.color-manager.create-device;org.freedesktop.color-manager.create-profile;org.freedesktop.color-manager.delete-device;org.freedesktop.color-manager.delete-profile;org.freedesktop.color-manager.modify-device;org.freedesktop.color-manager.modify-profile
ResultAny=no
ResultInactive=no
ResultActive=yes
EOF
}

debian_firewall_restart() {
    if command -v ufw >/dev/null 2>&1; then
        ufw allow 3389/tcp >/dev/null 2>&1 || true
    fi
    systemctl restart xrdp
}

# ==========================================================
# OPTION [1]: AUTO-DETECT FULL RDP SETUP (UBUNTU / DEBIAN)
# ==========================================================
install_rdp_full() {
    show_sub_header "INSTALL FULL RDP (${SYS_OS_SHORT^^})" "$G"

    echo -e " ${V}${BOLD}◈ DETECTED ENVIRONMENT${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${C}▸${N} ${D}Detected OS :${N} ${W}${OS_PRETTY}${N}"
    if [[ "$OS_ID" == "ubuntu" ]]; then
        echo -e " ${C}▸${N} ${D}Installer   :${N} ${G}Ubuntu Profile (Strict APT + .xsessionrc + UFW)${N}"
    else
        echo -e " ${C}▸${N} ${D}Installer   :${N} ${C}Debian Profile (Debconf + Xwrapper + Polkit Fix)${N}"
    fi
    echo -e " ${C}▸${N} ${D}RDP Port    :${N} ${W}3389/tcp${N}"
    echo -e " ${D}${LINE}${N}\n"

    # Prompt for root password (essential for Debian & fresh VPS RDP login)
    echo -ne " ${Y}▸ ${W}Set / update 'root' password for RDP login now? ${D}(Y/n)${W}: ${G}"
    read -r set_pw
    printf "${N}"
    set_pw=${set_pw:-y}
    if [[ "$set_pw" =~ ^[Yy]$ ]]; then
        echo ""
        passwd root || echo -e " ${Y}⚠ Password unchanged, continuing setup...${N}"
    fi

    if [[ "$OS_ID" == "ubuntu" ]]; then
        print_section "01" "UBUNTU FULL RDP SETUP (XFCE4 + xRDP)"
        run_step 1 3 "Installing XFCE4, Goodies & xRDP" ubuntu_install_packages || return 1
        run_step 2 3 "Configuring xRDP, .xsessionrc & SSL" ubuntu_configure_xrdp || return 1
        run_step 3 3 "Allowing port 3389 & restarting xRDP" ubuntu_firewall_restart || return 1
    else
        print_section "01" "DEBIAN ${OS_VER} FULL RDP SETUP (XFCE4 + xRDP)"
        run_step 1 4 "Pre-seeding keyboard debconf config" debian_prepare_debconf || return 1
        run_step 2 4 "Installing XFCE4, Goodies & xRDP" debian_install_packages || return 1
        run_step 3 4 "Applying Xwrapper & Polkit fixes" debian_configure_xrdp || return 1
        run_step 4 4 "Restarting xRDP daemon (Port 3389)" debian_firewall_restart || return 1
    fi

    detect_server_ip
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "RDP & XFCE SETUP COMPLETE" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}${BOLD}%-54.54s${N}  ${G}║${N}\n" "OS Profile" "${OS_PRETTY}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${G}${BOLD}%-54.54s${N}  ${G}║${N}\n" "RDP Address" "${SERVER_IP}:3389"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "Login User" "root (or any created Linux user)"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# BROWSER INSTALLER HELPERS (OS-AWARE)
# ==========================================================
install_chrome() {
    local arch
    arch=$(dpkg --print-architecture 2>/dev/null || echo "amd64")
    if [[ "$arch" != "amd64" ]]; then
        echo "Google Chrome official .deb requires amd64 (detected: $arch)"
        return 1
    fi
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq wget || return 1
    wget -q -O /tmp/google-chrome.deb "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq /tmp/google-chrome.deb || DEBIAN_FRONTEND=noninteractive apt-get -f install -y -qq
    rm -f /tmp/google-chrome.deb
    if [[ -f /usr/share/applications/google-chrome.desktop ]]; then
        sed -i 's|^Exec=.*google-chrome-stable.*|Exec=/usr/bin/google-chrome-stable --no-sandbox --disable-dev-shm-usage|g' /usr/share/applications/google-chrome.desktop
    fi
}

install_firefox() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    if [[ "$OS_ID" == "debian" ]]; then
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq firefox-esr
    else
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq firefox || {
            command -v snap >/dev/null 2>&1 && snap install firefox
        }
    fi
}

install_brave() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl gpg || return 1
    mkdir -p --mode=0755 /usr/share/keyrings
    curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
        https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg || return 1
    echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" \
        > /etc/apt/sources.list.d/brave-browser-release.list
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq brave-browser || return 1
    if [[ -f /usr/share/applications/brave-browser.desktop ]]; then
        sed -i 's|^Exec=.*brave-browser.*|Exec=/usr/bin/brave-browser-stable --no-sandbox --disable-dev-shm-usage|g' /usr/share/applications/brave-browser.desktop
    fi
}

# ==========================================================
# OPTION [2]: WEB BROWSERS MENU
# ==========================================================
browsers_menu() {
    local ff_label="Firefox (APT / Snap)"
    [[ "$OS_ID" == "debian" ]] && ff_label="Firefox ESR (Debian APT)"

    while true; do
        show_sub_header "WEB BROWSERS INSTALLER (${SYS_OS_SHORT^^})" "$C"

        echo -e " ${C}╔${HR}╗${N}"
        printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "SELECT WEB BROWSER" "[ SPARK TECH | SKA ]"
        echo -e " ${C}╠${HR}╣${N}"
        box_empty "$C"
        printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Google Chrome" "Direct .deb + no-sandbox"
        printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "${ff_label}" "Native Package"
        printf " ${C}║${N}  ${V}${BOLD}[3]${N}  ${V}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Brave Browser" "Official Repo + no-sandbox"
        box_empty "$C"
        echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
        printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Back to Main Menu" "Return"
        echo -e " ${C}╚${HR}╝${N}\n"

        echo -ne " ${C}▸ ${W}Select browser ${D}[0-3]${W}: ${C}"
        read -r b_opt
        printf "${N}"

        case "$b_opt" in
            1)
                echo ""
                run_step 1 1 "Installing Google Chrome" install_chrome && echo -e "\n ${G}✓ Google Chrome installed!${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            2)
                echo ""
                run_step 1 1 "Installing ${ff_label}" install_firefox && echo -e "\n ${G}✓ ${ff_label} installed!${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            3)
                echo ""
                run_step 1 1 "Installing Brave Browser" install_brave && echo -e "\n ${G}✓ Brave Browser installed!${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            0|q|Q)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid selection.${N}"
                sleep 0.7
                ;;
        esac
    done
}

# ==========================================================
# OPTION [3]: INSTALL TAILSCALE VPN
# ==========================================================
install_tailscale_vpn() {
    show_sub_header "INSTALL TAILSCALE VPN" "$V"

    run_step 1 2 "Downloading & installing Tailscale" bash -o pipefail -c 'apt-get update -qq && curl -fsSL https://tailscale.com/install.sh | sh' || return 1
    run_step 2 2 "Enabling tailscaled daemon" bash -c 'systemctl enable --now tailscaled >/dev/null 2>&1 || true'

    echo -e "\n ${C}▸ ${W}Connecting to Tailscale (authenticate in browser when link appears)...${N}\n"
    if ! tailscale up; then
        echo -e "\n ${Y}⚠ Standard TUN failed — applying userspace-networking fix & retrying...${N}\n"
        touch /etc/default/tailscaled
        chmod +w /etc/default/tailscaled
        if grep -qE '^[[:space:]]*#?[[:space:]]*FLAGS=' /etc/default/tailscaled; then
            sed -i -E 's|^[[:space:]]*#?[[:space:]]*FLAGS=.*|FLAGS="--tun=userspace-networking"|' /etc/default/tailscaled
        else
            echo 'FLAGS="--tun=userspace-networking"' >> /etc/default/tailscaled
        fi
        systemctl restart tailscaled
        sleep 2
        tailscale up
    fi

    local ts_ip
    ts_ip=$(tailscale ip -4 2>/dev/null | head -n 1)
    if [[ -n "$ts_ip" ]]; then
        echo -e "\n ${G}✓ Tailscale Connected! Private RDP IP: ${W}${BOLD}${ts_ip}:3389${N}"
    fi
}

# ==========================================================
# OPTION [4]: xRDP SERVICE CONTROLS
# ==========================================================
manage_xrdp_service() {
    while true; do
        show_sub_header "xRDP SERVICE CONTROLS" "$Y"
        get_sys_info

        echo -e " ${C}▸${N} ${D}xRDP Status :${N} ${SYS_XRDP_COL}● ${SYS_XRDP_TXT}${N}   ${D}│   OS:${N} ${C}${SYS_OS_SHORT}${N}   ${D}│   RDP:${N} ${W}${SERVER_IP}:3389${N}"
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Start xRDP${N}                ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Stop xRDP${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Restart xRDP${N}              ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Live Logs (Ctrl+C exits)${N}"
        echo -e "  ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Status & Port 3389 Check${N}  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose action ${D}[0-5]${W}: ${C}"
        read -r act
        printf "${N}"

        case "$act" in
            1)
                systemctl start xrdp && echo -e "\n ${G}✓ xRDP started.${N}" || echo -e "\n ${R}✕ Failed to start xRDP.${N}"
                sleep 1
                ;;
            2)
                systemctl stop xrdp && echo -e "\n ${Y}✓ xRDP stopped.${N}" || echo -e "\n ${R}✕ Failed to stop xRDP.${N}"
                sleep 1
                ;;
            3)
                systemctl restart xrdp && echo -e "\n ${G}✓ xRDP restarted.${N}" || echo -e "\n ${R}✕ Failed to restart xRDP.${N}"
                sleep 1
                ;;
            4)
                echo -e "\n ${D}Showing live xRDP logs — press Ctrl+C to return...${N}\n"
                ( trap 'exit 0' INT; journalctl -u xrdp -n 50 -f )
                ;;
            5)
                echo ""
                systemctl status xrdp --no-pager || true
                echo -e "\n ${C}▸ Port 3389 Listener:${N}"
                ss -tulpn 2>/dev/null | grep ":3389" | sed "s/^/   /" || echo -e "   ${R}Port 3389 not listening${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            0|q|Q)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid choice.${N}"
                sleep 0.7
                ;;
        esac
    done
}

# ==========================================================
# OPTION [5]: SYSTEM FULL UPDATE & CLEANUP
# ==========================================================
system_update_clean() {
    show_sub_header "SYSTEM UPDATE & CLEANUP" "$B"

    run_step 1 3 "Updating APT package lists" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get update -qq' || return 1
    run_step 2 3 "Upgrading installed packages" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq' || return 1
    run_step 3 3 "Running autoremove & apt clean" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get autoremove -y -qq && apt-get clean' || return 1

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ SYSTEM CLEAN & UP TO DATE${N} ${D}│${N} ${W}${SYS_OS_SHORT}${N}"
}

# ==========================================================
# OPTION [6]: UNINSTALL RDP & XFCE
# ==========================================================
uninstall_rdp() {
    show_sub_header "UNINSTALL RDP & XFCE DESKTOP" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — DESTRUCTIVE ACTION${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & disables xRDP service${N}"
    echo -e " ${W}▸ Purges xRDP, XFCE4 desktop & goodies${N}"
    echo -e " ${W}▸ Cleans .xsession, .xsessionrc & Debian polkit rule${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 3 "Stopping & disabling xRDP" bash -c 'systemctl stop xrdp 2>/dev/null || true; systemctl disable xrdp 2>/dev/null || true'
    run_step 2 3 "Purging xRDP & XFCE4 packages" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get purge -y -qq xrdp "xfce4*" 2>/dev/null || true; DEBIAN_FRONTEND=noninteractive apt-get autoremove -y -qq >/dev/null 2>&1 || true'
    run_step 3 3 "Removing session & config files" rm -rf /etc/xrdp /root/.xsession /root/.xsessionrc /etc/skel/.xsession /etc/polkit-1/localauthority/50-network-manager.d/45-allow-colord.pkla

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ RDP UNINSTALLED${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║            ${C}Thank you for using ${W}${BOLD}RDP MANAGER ${M}|${W} SPARK TECH | SKA${N}             ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down RDP Manager safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Initialize
check_root
detect_os
detect_server_ip
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}RDP MANAGER${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Opening Auto RDP Installer (${SYS_OS_SHORT})"
            install_rdp_full
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
            transition_anim "Opening Web Browsers Menu"
            browsers_menu
            ;;
        3)
            transition_anim "Opening Tailscale VPN Installer"
            install_tailscale_vpn
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        4)
            transition_anim "Opening xRDP Service Controls"
            manage_xrdp_service
            ;;
        5)
            transition_anim "Starting System Update & Cleanup"
            system_update_clean
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        6)
            transition_anim "Opening RDP Uninstaller"
            uninstall_rdp
            echo ""
            read -rp " Press Enter to continue..."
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
