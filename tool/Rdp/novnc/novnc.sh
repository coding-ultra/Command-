#!/bin/bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_rdp_novnc_$$.log"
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

# Cached Server IP (avoids slow menu redraws)
SERVER_IP=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

detect_server_ip() {
    SERVER_IP=$(curl -fsS --max-time 3 https://ifconfig.me 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}')
    [[ -z "$SERVER_IP" ]] && SERVER_IP="127.0.0.1"
}

is_vnc_running() {
    pgrep -f "Xtigervnc :1" >/dev/null 2>&1 || ss -tln 2>/dev/null | grep -q ":5901[[:space:]]"
}

# Live System & Desktop Services Telemetry
get_sys_info() {
    [[ -z "$SERVER_IP" ]] && detect_server_ip

    if systemctl is-active --quiet xrdp 2>/dev/null; then
        SYS_XRDP_TXT="ONLINE"
        SYS_XRDP_COL="$G"
    else
        SYS_XRDP_TXT="STOPPED"
        SYS_XRDP_COL="$R"
    fi

    if systemctl is-active --quiet novnc 2>/dev/null; then
        SYS_NOVNC_TXT="ONLINE"
        SYS_NOVNC_COL="$G"
    else
        SYS_NOVNC_TXT="STOPPED"
        SYS_NOVNC_COL="$R"
    fi

    if is_vnc_running; then
        SYS_VNC_TXT="ONLINE"
        SYS_VNC_COL="$G"
    else
        SYS_VNC_TXT="STOPPED"
        SYS_VNC_COL="$R"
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

# Startup Splash Animation (RDP NOVNC)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                ${M}${BOLD}█▀█╗ █▀▄╗ █▀█╗${N}   ${W}${BOLD}█▄ █╗ █▀█╗ █ █╗ █▄ █╗ █▀▀╗${N}                ${C}║${N}"
        " ${C}║                ${V}${BOLD}█▀▄╝ █ █║ █▀▀╝${N}   ${C}${BOLD}█ ▀█║ █ █║ █ █║ █ ▀█║ █╔═╝${N}                ${C}║${N}"
        " ${C}║                ${B}${BOLD}▀ ▀╝ ▀▀╝  ▀╝  ${N}   ${D}${BOLD}▀  ▀╝ ▀▀▀╝ ▀▄▀╝ ▀  ▀╝ ▀▀▀╝${N}                ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║   ${M}✦${W}${BOLD}  RDP + noVNC CONTROL PANEL  ${C}|${W}  XFCE & xRDP  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}    ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading RDP + noVNC...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!    ${N}\n" "$(printf '█%.0s' {1..42})"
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
    echo -e " ${M}║                ${C}${BOLD}█▀█╗ █▀▄╗ █▀█╗${N}   ${W}${BOLD}█▄ █╗ █▀█╗ █ █╗ █▄ █╗ █▀▀╗${N}                ${M}║${N}"
    echo -e " ${M}║                ${V}${BOLD}█▀▄╝ █ █║ █▀▀╝${N}   ${C}${BOLD}█ ▀█║ █ █║ █ █║ █ ▀█║ █╔═╝${N}                ${M}║${N}"
    echo -e " ${M}║                ${B}${BOLD}▀ ▀╝ ▀▀╝  ▀╝  ${N}   ${D}${BOLD}▀  ▀╝ ▀▀▀╝ ▀▄▀╝ ▀  ▀╝ ▀▀▀╝${N}                ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_XRDP_COL}● xRDP: %-8.8s${N}    ${D}│${N}    ${SYS_NOVNC_COL}● noVNC: %-8.8s${N}    ${D}│${N}    ${SYS_VNC_COL}● VNC :1: %-8.8s${N}    ${M}║${N}\n" "$SYS_XRDP_TXT" "$SYS_NOVNC_TXT" "$SYS_VNC_TXT"
    printf " ${M}║${N}  ${D}RDP: ${W}%-20.20s${N} ${D}│${N} ${D}noVNC: ${C}%-36.36s${N}  ${M}║${N}\n" "${SERVER_IP}:3389" "http://${SERVER_IP}:6080/vnc.html"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "RDP + noVNC CONTROL PANEL v2.0" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Desktop + RDP + noVNC" "XFCE, xRDP, TigerVNC, noVNC"
    printf " ${C}║${N}  ${G}${BOLD}[2]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Start Services" "xRDP + VNC :1 + noVNC"
    printf " ${C}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Stop Services" "Stop xRDP, VNC & noVNC"
    printf " ${C}║${N}  ${C}${BOLD}[4]${N}  ${C}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Restart Services" "Reload All Desktop Services"
    printf " ${C}║${N}  ${B}${BOLD}[5]${N}  ${B}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Service Status & Live Logs" "States, Ports & Journal Logs"
    printf " ${C}║${N}  ${V}${BOLD}[6]${N}  ${V}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Change VNC Password" "Update TigerVNC Password"
    printf " ${C}║${N}  ${C}${BOLD}[7]${N}  ${C}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Browsers & Apps" "Chrome, Chromium, Discord..."
    printf " ${C}║${N}  ${Y}${BOLD}[8]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "RDP User Manager" "Create / Pass / Delete Users"
    printf " ${C}║${N}  ${R}${BOLD}[9]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Uninstall All RDP & VNC" "Purge Desktop, RDP & Apps"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit RDP Control Panel" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}RDP + noVNC${N}  ${D}»${N}  ${W}${BOLD}%-53.53s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# HELPER FUNCTIONS
# ==========================================================
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo -e "\n ${R}✕ Please run this script as root: ${W}sudo bash $0${N}\n"
        exit 1
    fi
}

show_connection_card() {
    detect_server_ip
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "DESKTOP CONNECTION DETAILS" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}${BOLD}%-54.54s${N}  ${G}║${N}\n" "RDP (xRDP)" "${SERVER_IP}:3389"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${C}${BOLD}%-54.54s${N}  ${G}║${N}\n" "noVNC Web" "http://${SERVER_IP}:6080/vnc.html"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Direct VNC" "${SERVER_IP}:5901 (Default pass: root)"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

apt_update_upgrade() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq || return 1
}

install_desktop_stack() {
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
        xfce4 xfce4-goodies xfce4-terminal \
        xrdp tigervnc-standalone-server tigervnc-common \
        novnc websockify dbus-x11 curl wget xdg-utils || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq firefox-esr 2>/dev/null || \
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq firefox 2>/dev/null || true
}

configure_xrdp_session() {
    adduser xrdp ssl-cert >/dev/null 2>&1 || true
    echo "xfce4-session" > /root/.xsession
    echo "xfce4-session" > /etc/skel/.xsession
    chmod +x /root/.xsession /etc/skel/.xsession
    systemctl enable --now xrdp
}

configure_vnc_novnc() {
    mkdir -p /root/.vnc
    if [[ ! -f /root/.vnc/passwd ]]; then
        printf "root\n" | vncpasswd -f > /root/.vnc/passwd
        chmod 600 /root/.vnc/passwd
    fi

    cat << 'EOF' > /root/.vnc/xstartup
#!/bin/sh
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
exec startxfce4
EOF
    chmod +x /root/.vnc/xstartup

    cat << 'EOF' > /root/.vnc/config
geometry=1280x720
depth=24
alwaysshared
EOF

    vncserver -kill :1 >/dev/null 2>&1 || true
    vncserver -localhost no :1 || return 1

    cat << 'EOF' > /etc/systemd/system/novnc.service
[Unit]
Description=noVNC Server (SPARK TECH | SKA)
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/websockify --web=/usr/share/novnc/ 6080 localhost:5901
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable --now novnc
}

configure_firewall_ports() {
    if command -v ufw >/dev/null 2>&1; then
        ufw allow 3389/tcp >/dev/null 2>&1 || true
        ufw allow 6080/tcp >/dev/null 2>&1 || true
        ufw allow 5901/tcp >/dev/null 2>&1 || true
        ufw reload >/dev/null 2>&1 || true
    fi
    return 0
}

# --- Browser & App Install Helpers ---
install_chrome_pkg() {
    local arch
    arch=$(dpkg --print-architecture 2>/dev/null || echo "amd64")
    if [[ "$arch" != "amd64" ]]; then
        return 0
    fi
    wget -q -O /tmp/chrome.deb "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq /tmp/chrome.deb || DEBIAN_FRONTEND=noninteractive apt-get -f install -y -qq
    rm -f /tmp/chrome.deb
    if [[ -f /usr/share/applications/google-chrome.desktop ]]; then
        sed -i 's|^Exec=.*google-chrome-stable.*|Exec=/usr/bin/google-chrome-stable --no-sandbox --disable-dev-shm-usage|g' /usr/share/applications/google-chrome.desktop
    fi
}

install_chromium_pkg() {
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq chromium chromium-l10n 2>/dev/null || \
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq chromium-browser 2>/dev/null || true
    for f in /usr/share/applications/chromium.desktop /usr/share/applications/chromium-browser.desktop; do
        [[ -f "$f" ]] && sed -i 's|^Exec=.*chromium.*|Exec=/usr/bin/chromium --no-sandbox --disable-dev-shm-usage|g' "$f"
    done
    return 0
}

install_discord_pkgs() {
    local arch
    arch=$(dpkg --print-architecture 2>/dev/null || echo "amd64")
    if [[ "$arch" != "amd64" ]]; then
        return 0
    fi
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq libgbm1 pulseaudio pavucontrol xdg-utils 2>/dev/null || true
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq libasound2t64 2>/dev/null || \
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq libasound2 2>/dev/null || true

    rm -f /tmp/discord.deb /tmp/discord-canary.deb
    wget -q -O /tmp/discord.deb "https://discord.com/api/download?platform=linux&format=deb" || true
    wget -q -O /tmp/discord-canary.deb "https://discord.com/api/download/canary?platform=linux&format=deb" || true

    [[ -s /tmp/discord.deb ]] && { dpkg -i /tmp/discord.deb >/dev/null 2>&1 || DEBIAN_FRONTEND=noninteractive apt-get -f install -y -qq; }
    [[ -s /tmp/discord-canary.deb ]] && { dpkg -i /tmp/discord-canary.deb >/dev/null 2>&1 || DEBIAN_FRONTEND=noninteractive apt-get -f install -y -qq; }
    rm -f /tmp/discord.deb /tmp/discord-canary.deb

    [[ -f /usr/share/applications/discord.desktop ]] && \
        sed -i 's|^Exec=.*|Exec=env ELECTRON_OZONE_PLATFORM=x11 XDG_SESSION_TYPE=x11 /usr/bin/discord --no-sandbox|' /usr/share/applications/discord.desktop
    [[ -f /usr/share/applications/discord-canary.desktop ]] && \
        sed -i 's|^Exec=.*|Exec=env ELECTRON_OZONE_PLATFORM=x11 XDG_SESSION_TYPE=x11 /usr/bin/discord-canary --no-sandbox|' /usr/share/applications/discord-canary.desktop
    return 0
}

install_brave_pkg() {
    mkdir -p --mode=0755 /usr/share/keyrings
    curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
        https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg || return 1
    echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" \
        > /etc/apt/sources.list.d/brave-browser-release.list
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq brave-browser || return 1
    [[ -f /usr/share/applications/brave-browser.desktop ]] && \
        sed -i 's|^Exec=.*brave-browser.*|Exec=/usr/bin/brave-browser-stable --no-sandbox --disable-dev-shm-usage|g' /usr/share/applications/brave-browser.desktop
}

create_desktop_shortcuts() {
    mkdir -p /root/Desktop
    local apps=(
        discord.desktop discord-canary.desktop
        microsoft-edge.desktop microsoft-edge-stable.desktop
        brave-browser.desktop chromium.desktop chromium-browser.desktop
        firefox.desktop firefox-esr.desktop
        google-chrome.desktop google-chrome-stable.desktop
    )
    for f in "${apps[@]}"; do
        [[ -f "/usr/share/applications/$f" ]] && cp -f "/usr/share/applications/$f" /root/Desktop/
    done
    chmod +x /root/Desktop/*.desktop 2>/dev/null || true
    for d in /root/Desktop/*.desktop; do
        [[ -f "$d" ]] && gio set "$d" metadata::trusted true 2>/dev/null || true
    done
    xfdesktop --reload 2>/dev/null || true
    return 0
}

# ==========================================================
# OPTION [1]: INSTALL ALL (DESKTOP + RDP + NOVNC + BROWSERS)
# ==========================================================
install_all() {
    show_sub_header "INSTALL DESKTOP + RDP + noVNC" "$G"

    print_section "01" "XFCE DESKTOP, xRDP, TIGERVNC & noVNC"
    run_step 1 5 "Updating & upgrading APT packages" apt_update_upgrade || return 1
    run_step 2 5 "Installing XFCE4, xRDP, VNC & noVNC" install_desktop_stack || return 1
    run_step 3 5 "Configuring xRDP & XFCE session" configure_xrdp_session || return 1
    run_step 4 5 "Configuring TigerVNC & noVNC service" configure_vnc_novnc || return 1
    run_step 5 5 "Opening firewall ports (3389/6080/5901)" configure_firewall_ports || true

    echo ""
    echo -ne " ${Y}▸ ${W}Install additional Web Browsers & Discord now? ${D}(Y/n)${W}: ${G}"
    read -r inst_b
    printf "${N}"
    inst_b=${inst_b:-y}
    if [[ "$inst_b" =~ ^[Yy]$ ]]; then
        install_browsers_core
    fi

    show_connection_card
}

# ==========================================================
# OPTION [2] / [3] / [4]: START / STOP / RESTART SERVICES
# ==========================================================
start_services() {
    show_sub_header "STARTING DESKTOP SERVICES" "$G"

    run_step 1 3 "Starting xRDP daemon" systemctl start xrdp || true
    run_step 2 3 "Starting TigerVNC server (:1)" bash -c 'pgrep -f "Xtigervnc :1" >/dev/null 2>&1 || vncserver -localhost no :1' || true
    run_step 3 3 "Starting noVNC web proxy (6080)" systemctl start novnc || true

    echo -e "\n ${G}✓ Desktop services start sequence finished.${N}"
    sleep 1
}

stop_services() {
    show_sub_header "STOPPING DESKTOP SERVICES" "$Y"

    run_step 1 3 "Stopping xRDP daemon" bash -c 'systemctl stop xrdp 2>/dev/null || true'
    run_step 2 3 "Stopping noVNC web proxy" bash -c 'systemctl stop novnc 2>/dev/null || true'
    run_step 3 3 "Stopping TigerVNC server (:1)" bash -c 'vncserver -kill :1 >/dev/null 2>&1 || pkill -f "Xtigervnc :1" >/dev/null 2>&1 || true'

    echo -e "\n ${Y}✓ Desktop services stopped.${N}"
    sleep 1
}

restart_services() {
    show_sub_header "RESTARTING DESKTOP SERVICES" "$C"

    run_step 1 3 "Restarting xRDP daemon" systemctl restart xrdp || true
    run_step 2 3 "Restarting TigerVNC server (:1)" bash -c 'vncserver -kill :1 >/dev/null 2>&1 || true; vncserver -localhost no :1' || true
    run_step 3 3 "Restarting noVNC web proxy" systemctl restart novnc || true

    echo -e "\n ${G}✓ All desktop services restarted.${N}"
    sleep 1
}

# ==========================================================
# OPTION [5]: SERVICE STATUS & LIVE LOGS
# ==========================================================
status_services() {
    while true; do
        show_sub_header "SERVICE STATUS, PORTS & LOGS" "$B"
        get_sys_info

        echo -e " ${C}▸${N} ${D}xRDP Service  :${N} ${SYS_XRDP_COL}● ${SYS_XRDP_TXT}${N}"
        echo -e " ${C}▸${N} ${D}noVNC Service :${N} ${SYS_NOVNC_COL}● ${SYS_NOVNC_TXT}${N}"
        echo -e " ${C}▸${N} ${D}VNC Display   :${N} ${SYS_VNC_COL}● ${SYS_VNC_TXT} (:1)${N}"
        echo -e " ${D}${LINE}${N}"

        echo -e " ${C}▸ Listening Ports (3389 / 6080 / 5901):${N}"
        local port_out=""
        if command -v ss >/dev/null 2>&1; then
            port_out=$(ss -tulpn 2>/dev/null | grep -E ":(3389|6080|5901)[[:space:]]" || true)
        elif command -v netstat >/dev/null 2>&1; then
            port_out=$(netstat -tulpn 2>/dev/null | grep -E ":(3389|6080|5901)[[:space:]]" || true)
        fi
        if [[ -n "$port_out" ]]; then
            echo "$port_out" | sed "s/^/   /"
        else
            echo -e "   ${R}No RDP/VNC/noVNC ports listening${N}"
        fi

        echo -e "\n ${D}${LINE}${N}"
        echo -e "  ${C}${BOLD}[1]${N} ${C}▸${N} ${W}View Live xRDP Logs${N}     ${V}${BOLD}[2]${N} ${V}▸${N} ${W}View Live noVNC Logs${N}     ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back${N}\n"
        echo -ne " ${C}▸ ${W}Choose option ${D}[0-2]${W}: ${C}"
        read -r s_opt
        printf "${N}"

        case "$s_opt" in
            1)
                echo -e "\n ${D}Showing live xRDP logs — press Ctrl+C to return...${N}\n"
                ( trap 'exit 0' INT; journalctl -u xrdp -n 50 -f )
                ;;
            2)
                echo -e "\n ${D}Showing live noVNC logs — press Ctrl+C to return...${N}\n"
                ( trap 'exit 0' INT; journalctl -u novnc -n 50 -f )
                ;;
            0|q|Q|"")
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
# OPTION [6]: CHANGE VNC PASSWORD
# ==========================================================
change_vnc_password() {
    show_sub_header "CHANGE TIGERVNC PASSWORD" "$V"

    if ! command -v vncpasswd >/dev/null 2>&1; then
        echo -e " ${R}✕ vncpasswd not found. Install Desktop + RDP + noVNC first.${N}"
        return 1
    fi

    echo -e " ${Y}▸${N} ${W}Enter your new VNC password below:${N}\n"
    if vncpasswd; then
        echo -e "\n ${G}✓ VNC password updated! Restart Services (Option 4) to apply.${N}"
    else
        echo -e "\n ${R}✕ Failed to update VNC password.${N}"
    fi
}

# ==========================================================
# OPTION [7]: INSTALL BROWSERS & APPS
# ==========================================================
install_browsers_core() {
    print_section "02" "INSTALLING BROWSERS, DISCORD & SHORTCUTS"
    run_step 1 4 "Installing Google Chrome (no-sandbox)" install_chrome_pkg || true
    run_step 2 4 "Installing Chromium Browser" install_chromium_pkg || true
    run_step 3 4 "Installing Discord & Discord Canary" install_discord_pkgs || true
    run_step 4 4 "Creating XFCE Desktop shortcuts" create_desktop_shortcuts || true

    echo ""
    echo -ne " ${Y}▸ ${W}Install Brave Browser? ${D}(y/N)${W}: ${C}"
    read -r inst_brave
    printf "${N}"
    if [[ "$inst_brave" =~ ^[Yy]$ ]]; then
        run_step 1 1 "Installing Brave Browser" install_brave_pkg || true
        create_desktop_shortcuts
    fi

    if command -v snap >/dev/null 2>&1; then
        echo -ne " ${Y}▸ ${W}Install Snap Store? ${D}(y/N)${W}: ${C}"
        read -r inst_snap
        printf "${N}"
        if [[ "$inst_snap" =~ ^[Yy]$ ]]; then
            run_step 1 1 "Installing Snap Store" bash -c 'snap install snap-store && mkdir -p /root/Desktop && [ -f /var/lib/snapd/desktop/applications/snap-store_snap-store.desktop ] && cp -f /var/lib/snapd/desktop/applications/snap-store_snap-store.desktop /root/Desktop/ && chmod +x /root/Desktop/snap-store_snap-store.desktop' || true
        fi
    fi

    systemctl restart xrdp >/dev/null 2>&1 || true
    echo -e "\n ${G}✓ Browser & App setup completed!${N}"
}

install_browsers() {
    show_sub_header "INSTALL WEB BROWSERS & APPS" "$C"
    install_browsers_core
}

# ==========================================================
# OPTION [8]: BUILT-IN RDP USER MANAGER
# ==========================================================
manage_rdp_users() {
    while true; do
        show_sub_header "RDP USER MANAGER" "$Y"

        echo -e " ${C}╔${HR}╗${N}"
        printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "MANAGE xRDP DESKTOP USERS" "[ SPARK TECH | SKA ]"
        echo -e " ${C}╠${HR}╣${N}"
        box_empty "$C"
        printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Create New RDP User" "Add User + Pass + XFCE"
        printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Change User Password" "Update Any User Password"
        printf " ${C}║${N}  ${B}${BOLD}[3]${N}  ${B}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "List Existing Users" "Show Regular Linux Users"
        printf " ${C}║${N}  ${R}${BOLD}[4]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Delete RDP User" "Remove User & Home Dir"
        box_empty "$C"
        echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
        printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Back to Main Menu" "Return"
        echo -e " ${C}╚${HR}╝${N}\n"

        echo -ne " ${C}▸ ${W}Choose action ${D}[0-4]${W}: ${C}"
        read -r u_opt
        printf "${N}"

        case "$u_opt" in
            1)
                echo ""
                echo -ne " ${C}▸ ${W}Enter new username: ${G}"
                read -r new_user
                printf "${N}"
                new_user=$(printf '%s' "$new_user" | tr -d '[:space:]')
                if [[ -z "$new_user" || "$new_user" == "root" ]]; then
                    echo -e "\n ${R}✕ Invalid username.${N}"
                    sleep 1
                    continue
                fi
                if id "$new_user" >/dev/null 2>&1; then
                    echo -e "\n ${Y}⚠ User '${new_user}' already exists.${N}"
                    sleep 1
                    continue
                fi
                echo -ne " ${C}▸ ${W}Enter password ${D}(hidden)${W}: ${N}"
                read -rs new_pass
                echo ""
                if [[ -z "$new_pass" ]]; then
                    echo -e "\n ${R}✕ Password cannot be empty.${N}"
                    sleep 1
                    continue
                fi
                echo -ne " ${Y}▸ ${W}Grant sudo privileges? ${D}(y/N)${W}: ${C}"
                read -r make_sudo
                printf "${N}"

                useradd -m -s /bin/bash "$new_user" && \
                    printf '%s:%s\n' "$new_user" "$new_pass" | chpasswd && \
                    echo "xfce4-session" > "/home/${new_user}/.xsession" && \
                    chown "${new_user}:${new_user}" "/home/${new_user}/.xsession" && \
                    chmod +x "/home/${new_user}/.xsession"
                if [[ $? -eq 0 ]]; then
                    [[ "$make_sudo" =~ ^[Yy]$ ]] && usermod -aG sudo "$new_user" 2>/dev/null || true
                    echo -e "\n ${G}✓ RDP user '${new_user}' created and configured for XFCE!${N}"
                else
                    echo -e "\n ${R}✕ Failed to create user '${new_user}'.${N}"
                fi
                read -rp " Press Enter to continue..."
                ;;
            2)
                echo ""
                echo -ne " ${C}▸ ${W}Enter username to change password: ${G}"
                read -r target_user
                printf "${N}"
                if [[ -n "$target_user" ]] && id "$target_user" >/dev/null 2>&1; then
                    passwd "$target_user" && echo -e "\n ${G}✓ Password updated for '${target_user}'.${N}" || echo -e "\n ${R}✕ Password update failed.${N}"
                else
                    echo -e "\n ${R}✕ User not found.${N}"
                fi
                read -rp " Press Enter to continue..."
                ;;
            3)
                echo -e "\n ${C}▸ Regular Users (UID >= 1000):${N}"
                awk -F: '$3 >= 1000 && $1 != "nobody" {printf "   • %-18s (Home: %s)\n", $1, $6}' /etc/passwd
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            4)
                echo ""
                echo -ne " ${R}▸ ${W}Enter username to delete: ${R}"
                read -r del_user
                printf "${N}"
                if [[ -z "$del_user" || "$del_user" == "root" ]]; then
                    echo -e "\n ${R}✕ Cannot delete root or empty user.${N}"
                elif id "$del_user" >/dev/null 2>&1; then
                    echo -ne " ${R}▸ ${W}Permanently delete '${del_user}' & home directory? ${D}(y/N)${W}: ${R}"
                    read -r del_ok
                    printf "${N}"
                    if [[ "$del_ok" =~ ^[Yy]$ ]]; then
                        pkill -u "$del_user" 2>/dev/null || true
                        userdel -r "$del_user" 2>/dev/null && echo -e "\n ${G}✓ User '${del_user}' deleted.${N}" || echo -e "\n ${R}✕ Failed to delete user.${N}"
                    fi
                else
                    echo -e "\n ${R}✕ User not found.${N}"
                fi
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
# OPTION [9]: UNINSTALL ALL RDP / VNC / DESKTOP
# ==========================================================
uninstall_all() {
    show_sub_header "UNINSTALL ALL RDP, VNC & DESKTOP" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — DESTRUCTIVE ACTION${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & disables xRDP, TigerVNC (:1) and noVNC services${N}"
    echo -e " ${W}▸ Purges XFCE4, xRDP, TigerVNC, noVNC, Browsers & Discord${N}"
    echo -e " ${W}▸ Removes /etc/xrdp, ~/.vnc, novnc.service & Desktop icons${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 4 "Stopping xRDP, VNC & noVNC services" bash -c 'systemctl stop xrdp novnc 2>/dev/null || true; systemctl disable xrdp novnc 2>/dev/null || true; vncserver -kill :1 >/dev/null 2>&1 || true'
    run_step 2 4 "Purging XFCE, xRDP, VNC & Browsers" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get purge -y -qq "xfce4*" xrdp "tigervnc*" novnc websockify firefox firefox-esr google-chrome-stable chromium chromium-browser brave-browser discord discord-canary 2>/dev/null || true'
    run_step 3 4 "Removing configs, keys & shortcuts" bash -c 'rm -rf /root/.vnc /etc/xrdp /etc/systemd/system/novnc.service /root/.xsession /etc/skel/.xsession /etc/apt/sources.list.d/google-chrome.list /etc/apt/sources.list.d/brave-browser-release.list /usr/share/keyrings/google-chrome.gpg /usr/share/keyrings/brave-browser-archive-keyring.gpg /root/Desktop/*.desktop; systemctl daemon-reload'
    run_step 4 4 "Cleaning unused APT dependencies" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get autoremove -y -qq >/dev/null 2>&1 || true; apt-get autoclean -y -qq >/dev/null 2>&1 || true'

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ UNINSTALL COMPLETE${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║            ${C}Thank you for using ${W}${BOLD}RDP + noVNC ${M}|${W} SPARK TECH | SKA${N}             ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down RDP Control Panel safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Root Verification & Startup Intro
check_root
detect_server_ip
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}RDP + noVNC${N}${C}]═[${D}SELECT 0-9${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            transition_anim "Starting Desktop + RDP + noVNC Installer"
            install_all
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
            transition_anim "Starting Desktop Services"
            start_services
            ;;
        3)
            transition_anim "Stopping Desktop Services"
            stop_services
            ;;
        4)
            transition_anim "Restarting Desktop Services"
            restart_services
            ;;
        5)
            transition_anim "Opening Status & Live Logs"
            status_services
            ;;
        6)
            transition_anim "Opening VNC Password Manager"
            change_vnc_password
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        7)
            transition_anim "Opening Browser & App Installer"
            install_browsers
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        8)
            transition_anim "Opening RDP User Manager"
            manage_rdp_users
            ;;
        9)
            transition_anim "Opening Uninstaller"
            uninstall_all
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-9.${N}"
            sleep 0.9
            ;;
    esac
done
