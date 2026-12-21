#!/bin/bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_wings_v2_$$.log"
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

# Global Variables
ARCH=""
WINGS_BIN="/usr/local/bin/wings"
WINGS_SVC="/etc/systemd/system/wings.service"
CERT_DIR="/etc/certs/wing"
CONFIG_DIR="/etc/pterodactyl"
HELPER_BIN="/usr/local/bin/wing"

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Live System Telemetry
get_sys_info() {
    SYS_HOST=$(ascii_clean "$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo 'server')")
    SYS_RAM=$(ascii_clean "$(free -h 2>/dev/null | awk '/^Mem:/ {print $3"/"$2}')")
    [[ -z "$SYS_RAM" ]] && SYS_RAM="N/A"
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
    printf "\r ${G}✓ ${W}${BOLD}%-50s${N}\n" "$label - Ready"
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

# Startup Splash Animation (PTERO V2 WINGS — Exact 75-char inner width)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║      ${M}${BOLD}█▀█╗ ▀█▀╗ █▀▀╗ █▀█╗ █▀█╗${N}  ${W}${BOLD}█ █╗ ▀▀█╗${N}  ${C}${BOLD}█   █╗ █╗ █▄ █╗ █▀▀▀╗ █▀▀╗${N}      ${C}║${N}"
        " ${C}║      ${V}${BOLD}█▀▀╝  █╔╝ █▀▀╗ █▀▄╝ █ █║${N}  ${C}${BOLD}█ █║ ▄▀╔╝${N}  ${M}${BOLD}█ █ █║ █║ █ ▀█║ █ ▀█║ ▀▀█║${N}      ${C}║${N}"
        " ${C}║      ${B}${BOLD}▀╝    ▀╝  ▀▀▀╝ ▀ ▀╝ ▀▀▀╝${N}  ${D}${BOLD}▀▄▀╝ ▀▀▀╝${N}  ${V}${BOLD}▀▄▀▄▀╝ ▀╝ ▀  ▀╝ ▀▀▀▀╝ ▀▀▀╝${N}      ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║       ${M}✦${W}${BOLD}  PTERO V2 WINGS  ${C}|${W}  DAEMON MANAGER  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}        ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Ptero V2 Wings...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!        ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live Telemetry (Exact 75-char inner width)
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║      ${C}${BOLD}█▀█╗ ▀█▀╗ █▀▀╗ █▀█╗ █▀█╗${N}  ${W}${BOLD}█ █╗ ▀▀█╗${N}  ${M}${BOLD}█   █╗ █╗ █▄ █╗ █▀▀▀╗ █▀▀╗${N}      ${M}║${N}"
    echo -e " ${M}║      ${V}${BOLD}█▀▀╝  █╔╝ █▀▀╗ █▀▄╝ █ █║${N}  ${C}${BOLD}█ █║ ▄▀╔╝${N}  ${V}${BOLD}█ █ █║ █║ █ ▀█║ █ ▀█║ ▀▀█║${N}      ${M}║${N}"
    echo -e " ${M}║      ${B}${BOLD}▀╝    ▀╝  ▀▀▀╝ ▀ ▀╝ ▀▀▀╝${N}  ${D}${BOLD}▀▄▀╝ ▀▀▀╝${N}  ${B}${BOLD}▀▄▀▄▀╝ ▀╝ ▀  ▀╝ ▀▀▀▀╝ ▀▀▀╝${N}      ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}● ONLINE${N}   ${D}│${N}   ${D}HOST: ${W}%-18.18s${N}   ${D}│${N}   ${D}RAM: ${C}%-20.20s${N}  ${M}║${N}\n" "$SYS_HOST" "$SYS_RAM"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu (Exact 75-char inner width)
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "PTERO V2 WINGS MANAGER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Install Ptero V2 Wings" "Docker, Binary, SSL & Svc"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Wings Service Controls" "Start / Stop / Logs / Info"
    printf " ${C}║${N}  ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Uninstall Wings Daemon" "Remove Binary, Svc & SSL"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Exit Wings Manager" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header (Exact 75-char inner width)
show_sub_header() {
    local title
    title=$(ascii_clean "$1")
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}PTERO V2 WINGS${N}  ${D}»${N}  ${W}${BOLD}%-50.50s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# HELPER FUNCTIONS
# ==========================================================
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo -e "\n ${R}✕ Please run this script as root (sudo).${N}\n"
        return 1
    fi
    return 0
}

detect_arch() {
    local raw_arch
    raw_arch=$(uname -m)
    case "$raw_arch" in
        x86_64)  ARCH="amd64" ;;
        aarch64) ARCH="arm64" ;;
        armv7l)  ARCH="arm32" ;;
        *)
            echo -e "\n ${R}✕ Unsupported architecture: ${W}${raw_arch}${N}\n"
            return 1
            ;;
    esac
    return 0
}

install_docker_engine() {
    if command -v docker >/dev/null 2>&1; then
        return 0
    fi
    bash -o pipefail -c 'curl -fsSL https://get.docker.com/ | CHANNEL=stable bash'
}

enable_docker_service() {
    systemctl enable --now docker
}

configure_grub_swap() {
    local grub_file="/etc/default/grub"
    if [[ ! -f "$grub_file" ]]; then
        return 0
    fi
    if ! grep -q "swapaccount=1" "$grub_file"; then
        if grep -q '^GRUB_CMDLINE_LINUX_DEFAULT=' "$grub_file"; then
            sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT="\([^"]*\)"/GRUB_CMDLINE_LINUX_DEFAULT="\1 swapaccount=1"/' "$grub_file"
            sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT=" /GRUB_CMDLINE_LINUX_DEFAULT="/' "$grub_file"
        else
            echo 'GRUB_CMDLINE_LINUX_DEFAULT="swapaccount=1"' >> "$grub_file"
        fi
        update-grub >/dev/null 2>&1 || true
    fi
    return 0
}

download_wings_binary() {
    mkdir -p "$CONFIG_DIR" /usr/local/bin
    if [[ ! -f "$WINGS_BIN" ]]; then
        curl -fsSL -o "$WINGS_BIN" "https://github.com/pterodactyl/wings/releases/latest/download/wings_linux_${ARCH}" || return 1
    fi
    chmod u+x "$WINGS_BIN"
}

setup_wings_service() {
    if [[ ! -f "$WINGS_SVC" ]]; then
        cat << 'EOF' > "$WINGS_SVC"
[Unit]
Description=Pterodactyl v2 Wings Daemon
After=docker.service
Requires=docker.service
PartOf=docker.service

[Service]
User=root
WorkingDirectory=/etc/pterodactyl
LimitNOFILE=4096
PIDFile=/var/run/wings/daemon.pid
ExecStart=/usr/local/bin/wings
Restart=on-failure
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF
    fi
    systemctl daemon-reload
    systemctl enable wings
}

setup_wings_ssl() {
    mkdir -p "$CERT_DIR"
    if [[ -f "${CERT_DIR}/fullchain.pem" && -f "${CERT_DIR}/privkey.pem" ]]; then
        return 0
    fi
    openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
        -subj "/C=NA/ST=NA/L=NA/O=NA/CN=Generic SSL Certificate" \
        -keyout "${CERT_DIR}/privkey.pem" \
        -out "${CERT_DIR}/fullchain.pem"
}

install_wing_helper() {
    cat << 'EOF' > "$HELPER_BIN"
#!/bin/bash
echo ""
echo "  PTERO V2 WINGS Helper (SPARK TECH | SKA)"
echo "  ──────────────────────────────────────────────"
echo "  start    sudo systemctl start wings"
echo "  stop     sudo systemctl stop wings"
echo "  restart  sudo systemctl restart wings"
echo "  status   sudo systemctl status wings"
echo "  logs     sudo journalctl -u wings -f"
echo "  enable   sudo systemctl enable wings"
echo "  disable  sudo systemctl disable wings"
echo ""
EOF
    chmod +x "$HELPER_BIN"
}

# ==========================================================
# OPTION [1]: INSTALL PTERO V2 WINGS
# ==========================================================
install_wings_v2() {
    show_sub_header "INSTALL PTERO V2 WINGS" "$G"

    check_root || return 1
    detect_arch || return 1

    local start_ts os_pretty kernel_ver
    start_ts=$(date +%s)
    os_pretty=$(ascii_clean "$(. /etc/os-release 2>/dev/null && echo "${PRETTY_NAME:-Linux}" || echo "Linux")")
    kernel_ver=$(ascii_clean "$(uname -r)")

    echo -e " ${V}${BOLD}◈ SYSTEM TELEMETRY & INSTALL SUMMARY${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${C}▸${N} ${D}OS       :${N} ${W}${os_pretty}${N}"
    echo -e " ${C}▸${N} ${D}Kernel   :${N} ${C}${kernel_ver}${N} ${D}│ Arch:${N} ${G}${ARCH}${N}"
    echo -e " ${C}▸${N} ${D}Binary   :${N} ${W}${WINGS_BIN}${N}"
    echo -e " ${C}▸${N} ${D}Config   :${N} ${W}${CONFIG_DIR}/${N}"
    echo -e " ${C}▸${N} ${D}SSL Cert :${N} ${W}Self-Signed (${CERT_DIR}/)${N}"
    echo -e " ${C}▸${N} ${D}Helper   :${N} ${W}${HELPER_BIN}${N}"
    echo -e " ${D}${LINE}${N}"

    echo -ne " ${Y}▸ ${W}Begin Ptero V2 Wings installation? ${D}(Y/n)${W}: ${G}"
    read -r start_conf
    printf "${N}"
    start_conf=${start_conf:-y}
    if [[ "$start_conf" != "y" && "$start_conf" != "Y" ]]; then
        echo -e "\n ${D}○ Installation cancelled.${N}"
        return 0
    fi

    local TOTAL_STEPS=7

    # Step 1: Docker Engine
    print_section "01" "DOCKER ENGINE & SERVICE"
    run_step 1 $TOTAL_STEPS "Installing Docker Engine" install_docker_engine || return 1
    run_step 2 $TOTAL_STEPS "Enabling Docker service" enable_docker_service || return 1

    # Step 2: Kernel & Wings Binary
    print_section "02" "KERNEL PARAMETERS & WINGS BINARY"
    run_step 3 $TOTAL_STEPS "Configuring GRUB swapaccount=1" configure_grub_swap || return 1
    run_step 4 $TOTAL_STEPS "Downloading Wings (linux_${ARCH})" download_wings_binary || return 1

    # Step 3: Systemd, SSL & Helper
    print_section "03" "SYSTEMD SERVICE, SSL & HELPER"
    run_step 5 $TOTAL_STEPS "Configuring wings.service" setup_wings_service || return 1
    run_step 6 $TOTAL_STEPS "Generating 4096-bit SSL cert" setup_wings_ssl || return 1
    run_step 7 $TOTAL_STEPS "Installing 'wing' helper command" install_wing_helper || return 1

    # Elapsed & Info
    local end_ts diff elapsed_str wings_ver docker_ver svc_state
    end_ts=$(date +%s)
    diff=$((end_ts - start_ts))
    elapsed_str=$(printf "%02d:%02d" $((diff / 60)) $((diff % 60)))
    wings_ver=$(ascii_clean "$("$WINGS_BIN" --version 2>/dev/null | head -n 1 || echo "installed")")
    docker_ver=$(ascii_clean "$(docker --version 2>/dev/null | sed 's/Docker version /v/' || echo "installed")")
    svc_state=$(ascii_clean "$(systemctl is-enabled wings 2>/dev/null || echo "enabled")")

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45.45s${N}${M}${BOLD}%23.23s${N}  ${G}║${N}\n" "PTERO V2 WINGS READY" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12.12s :${N} ${W}${BOLD}%-54.54s${N}  ${G}║${N}\n" "Duration" "${elapsed_str}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12.12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Wings Ver" "${wings_ver}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12.12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "Binary Path" "${WINGS_BIN}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12.12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "Config Dir" "${CONFIG_DIR}/"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12.12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "SSL Certs" "${CERT_DIR}/"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12.12s :${N} ${G}%-54.54s${N}  ${G}║${N}\n" "Service" "wings.service (${svc_state}) | Docker ${docker_ver}"
    box_empty "$G"
    echo -e " ${G}╠${HR}╣${N}"
    printf " ${G}║${N}  ${Y}▸${N} ${D}%-69.69s${N}  ${G}║${N}\n" "Next: Configure node token, then run 'systemctl start wings' or 'wing'"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: WINGS SERVICE CONTROLS
# ==========================================================
manage_wings_service() {
    check_root || return 1

    while true; do
        show_sub_header "WINGS SERVICE CONTROLS" "$Y"

        local st_raw st_col wings_ver
        st_raw=$(systemctl is-active wings 2>/dev/null || echo "inactive")
        if [[ "$st_raw" == "active" ]]; then
            st_col="${G}● ACTIVE${N}"
        else
            st_col="${R}● ${st_raw^^}${N}"
        fi
        wings_ver=$(ascii_clean "$("$WINGS_BIN" --version 2>/dev/null | head -n 1 || echo "Not installed")")

        echo -e " ${C}▸${N} ${D}Service Status :${N} ${st_col}   ${D}│   Version:${N} ${W}${wings_ver}${N}"
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Start Wings${N}          ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Stop Wings${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Restart Wings${N}        ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Live Logs (Ctrl+C exits)${N}"
        echo -e "  ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Detailed Status${N}      ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose action ${D}[0-5]${W}: ${C}"
        read -r act
        printf "${N}"

        case "$act" in
            1)
                systemctl start wings && echo -e "\n ${G}✓ Wings started.${N}" || echo -e "\n ${R}✕ Failed to start Wings.${N}"
                sleep 1
                ;;
            2)
                systemctl stop wings && echo -e "\n ${Y}✓ Wings stopped.${N}" || echo -e "\n ${R}✕ Failed to stop Wings.${N}"
                sleep 1
                ;;
            3)
                systemctl restart wings && echo -e "\n ${G}✓ Wings restarted.${N}" || echo -e "\n ${R}✕ Failed to restart Wings.${N}"
                sleep 1
                ;;
            4)
                echo -e "\n ${D}Showing live Wings logs — press Ctrl+C to return...${N}\n"
                ( trap 'exit 0' INT; journalctl -u wings -n 50 -f )
                ;;
            5)
                echo ""
                systemctl status wings --no-pager || true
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
# OPTION [3]: UNINSTALL WINGS DAEMON
# ==========================================================
uninstall_wings_v2() {
    show_sub_header "UNINSTALL PTERO V2 WINGS" "$R"

    check_root || return 1

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops and disables wings.service${N}"
    echo -e " ${W}▸ Removes ${WINGS_BIN}, ${WINGS_SVC}, ${HELPER_BIN}${N}"
    echo -e " ${W}▸ Deletes SSL certificates in ${CERT_DIR}${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    local del_cfg="n"
    echo -ne " ${Y}▸ ${W}Also delete ${CONFIG_DIR} config folder? ${D}(y/N)${W}: ${R}"
    read -r del_cfg
    printf "${N}"

    echo ""
    run_step 1 4 "Stopping & disabling wings.service" bash -c 'systemctl stop wings 2>/dev/null || true; systemctl disable wings 2>/dev/null || true'
    run_step 2 4 "Removing Wings binary & helper" rm -f "$WINGS_BIN" "$HELPER_BIN"
    run_step 3 4 "Removing systemd unit & SSL certs" bash -c "rm -rf '${WINGS_SVC}' '${CERT_DIR}' && systemctl daemon-reload"
    if [[ "$del_cfg" == "y" || "$del_cfg" == "Y" ]]; then
        run_step 4 4 "Deleting ${CONFIG_DIR}" rm -rf "$CONFIG_DIR"
    else
        run_step 4 4 "Keeping ${CONFIG_DIR} intact" true
    fi

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ UNINSTALL COMPLETE${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# Exit Animation (Exact 75-char inner width)
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║           ${C}Thank you for using ${W}${BOLD}PTERO V2 WINGS ${M}|${W} SPARK TECH | SKA${N}           ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Ptero V2 Wings safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Launch Startup Intro
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}PTERO V2 WINGS${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case $option in
        1)
            transition_anim "Opening Ptero V2 Wings Installer"
            install_wings_v2
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
            transition_anim "Opening Wings Service Controls"
            manage_wings_service
            ;;
        3)
            transition_anim "Opening Wings Uninstaller"
            uninstall_wings_v2
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-3.${N}"
            sleep 0.9
            ;;
    esac
done
