#!/bin/bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_cloudflared_$$.log"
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

# Installer 2 (Screen Mode) Paths
CF_SCREEN_NAME="cf"
CF_SCREEN_SCRIPT="/etc/cloudflared/cf-screen.sh"
CF_SCREEN_LOG="/var/log/cloudflared-cf.log"

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Check if Installer 2 screen session is active
is_screen_cf_running() {
    command -v screen >/dev/null 2>&1 && screen -list 2>/dev/null | grep -qE "[0-9]+\.${CF_SCREEN_NAME}[[:space:]]"
}

# Live System & Cloudflared Telemetry (Supports both Systemd & Screen cf)
get_sys_info() {
    SYS_ARCH=$(dpkg --print-architecture 2>/dev/null || uname -m)
    SYS_STATUS_TXT="NOT INSTALLED"
    SYS_STATUS_COL="$D"
    SYS_PID="---"
    SYS_MODE="None"

    if command -v cloudflared >/dev/null 2>&1; then
        if systemctl is-active --quiet cloudflared 2>/dev/null; then
            SYS_STATUS_TXT="ACTIVE (RUNNING)"
            SYS_STATUS_COL="$G"
            SYS_PID=$(pgrep -x cloudflared 2>/dev/null | head -n 1 || echo "---")
            SYS_MODE="Systemd"
        elif is_screen_cf_running && pgrep -f "cloudflared tunnel run" >/dev/null 2>&1; then
            SYS_STATUS_TXT="ACTIVE (RUNNING)"
            SYS_STATUS_COL="$G"
            SYS_PID=$(pgrep -f "cloudflared tunnel run" 2>/dev/null | head -n 1 || echo "---")
            SYS_MODE="Screen (cf)"
        else
            SYS_STATUS_TXT="INACTIVE (STOPPED)"
            SYS_STATUS_COL="$R"
            if [[ -f "$CF_SCREEN_SCRIPT" ]]; then
                SYS_MODE="Screen (cf)"
            elif systemctl list-unit-files 2>/dev/null | grep -q "^cloudflared.service"; then
                SYS_MODE="Systemd"
            else
                SYS_MODE="Installed"
            fi
        fi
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

# Startup Splash Animation (CLOUDFLARE)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║             ${M}${BOLD}█▀▀╗ █╗   █▀█╗ █ █╗ █▀▄╗ █▀▀╗ █╗   ▄▀█╗ █▀█╗ █▀▀╗${N}             ${C}║${N}"
        " ${C}║             ${V}${BOLD}█╔═╝ █║   █ █║ █ █║ █ █║ █▀▀╗ █║   █▀█║ █▀▄╝ █▀▀╗${N}             ${C}║${N}"
        " ${C}║             ${B}${BOLD}▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀╝  ▀╝   ▀▀▀╝ ▀ ▀╝ ▀ ▀╝ ▀▀▀╝${N}             ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║      ${M}✦${W}${BOLD}  CLOUDFLARED TUNNEL MANAGER  ${C}|${W}  v3.0  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}       ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Cloudflare...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!   ${N}\n" "$(printf '█%.0s' {1..42})"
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
    echo -e " ${M}║             ${C}${BOLD}█▀▀╗ █╗   █▀█╗ █ █╗ █▀▄╗ █▀▀╗ █╗   ▄▀█╗ █▀█╗ █▀▀╗${N}             ${M}║${N}"
    echo -e " ${M}║             ${V}${BOLD}█╔═╝ █║   █ █║ █ █║ █ █║ █▀▀╗ █║   █▀█║ █▀▄╝ █▀▀╗${N}             ${M}║${N}"
    echo -e " ${M}║             ${B}${BOLD}▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀╝  ▀╝   ▀▀▀╝ ▀ ▀╝ ▀ ▀╝ ▀▀▀╝${N}             ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_STATUS_COL}● %-18.18s${N} ${D}│${N} ${D}ARCH: ${W}%-6.6s${N} ${D}│${N} ${D}PID: ${C}%-6.6s${N} ${D}│${N} ${D}MODE: ${W}%-14.14s${N} ${M}║${N}\n" "$SYS_STATUS_TXT" "$SYS_ARCH" "$SYS_PID" "$SYS_MODE"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "CLOUDFLARED TUNNEL MANAGER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Cloudflared" "Installer 1 & Installer 2"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Cloudflared Service Controls" "Start / Stop / Logs / Info"
    printf " ${C}║${N}  ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Uninstall Cloudflared" "Remove Service, Screen & Bin"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit Cloudflare Manager" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}CLOUDFLARE${N}  ${D}»${N}  ${W}${BOLD}%-54.54s${N}  ${border_col}║${N}\n" "$title"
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

# Smart Token Extractor:
# - Raw token ("eyJh...") -> kept as-is
# - Full command ("sudo cloudflared service install eyJh..." or
#   "cloudflared tunnel run --protocol http2 --token eyJh...") -> strips command & extracts pure token
extract_cf_token() {
    local raw="$1"
    local clean=""

    raw=$(printf '%s' "$raw" | tr -d '\r\n' | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')
    raw=$(printf '%s' "$raw" | sed -E 's/^(sudo[[:space:]]+)?cloudflared[[:space:]]+service[[:space:]]+install[[:space:]]*//I')
    raw=$(printf '%s' "$raw" | sed -E 's/^(sudo[[:space:]]+)?cloudflared[[:space:]]+tunnel[[:space:]]+run([[:space:]]+--?[a-zA-Z0-9_-]+([[:space:]]+[^[:space:]]+)?)*[[:space:]]+--token[[:space:]]*//I')

    if [[ -z "$raw" ]]; then
        printf ''
        return 0
    fi

    clean=$(printf '%s' "$raw" | awk '{print $NF}' | tr -d "\"'")
    printf '%s' "$clean"
}

# Stop any running screen 'cf' session
stop_screen_cf() {
    if is_screen_cf_running; then
        screen -S "$CF_SCREEN_NAME" -X quit >/dev/null 2>&1 || true
    fi
    pkill -f "cloudflared tunnel run" >/dev/null 2>&1 || true
    return 0
}

# --- Installer 1 Helpers (Standard APT + Systemd) ---
setup_cf_repo_v1() {
    mkdir -p --mode=0755 /usr/share/keyrings
    curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg | tee /usr/share/keyrings/cloudflare-main.gpg >/dev/null || return 1
    echo 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main' | tee /etc/apt/sources.list.d/cloudflared.list >/dev/null
}

install_cf_pkg_v1() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y cloudflared -qq || return 1
    command -v cloudflared >/dev/null 2>&1
}

clean_old_cf_service() {
    stop_screen_cf
    if systemctl list-units --type=service 2>/dev/null | grep -q cloudflared; then
        cloudflared service uninstall >/dev/null 2>&1 || true
    fi
    return 0
}

# --- Installer 2 Helpers (GitHub Binary + v2 GPG Repo + Detached Screen HTTP2) ---
download_cf_binary_v2() {
    local dl_arch
    dl_arch=$(dpkg --print-architecture 2>/dev/null || uname -m)
    case "$dl_arch" in
        amd64|x86_64)  dl_arch="amd64" ;;
        arm64|aarch64) dl_arch="arm64" ;;
        armhf|armv7l)  dl_arch="armhf" ;;
        *)             dl_arch="amd64" ;;
    esac

    curl -fsSL --output /tmp/cloudflared "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${dl_arch}" || return 1
    chmod +x /tmp/cloudflared || return 1
    mv -f /tmp/cloudflared /usr/local/bin/cloudflared || return 1
}

setup_cf_repo_v2() {
    mkdir -p --mode=0755 /usr/share/keyrings
    curl -fsSL https://pkg.cloudflare.com/cloudflare-public-v2.gpg | tee /usr/share/keyrings/cloudflare-public-v2.gpg >/dev/null || return 1
    echo 'deb [signed-by=/usr/share/keyrings/cloudflare-public-v2.gpg] https://pkg.cloudflare.com/cloudflared any main' | tee /etc/apt/sources.list.d/cloudflared.list >/dev/null
}

install_cf_and_screen_v2() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y cloudflared screen -qq || return 1
    command -v cloudflared >/dev/null 2>&1 && command -v screen >/dev/null 2>&1
}

start_cf_screen_v2() {
    local token="$1"
    mkdir -p /etc/cloudflared
    : > "$CF_SCREEN_LOG"

    cat <<EOF > "$CF_SCREEN_SCRIPT"
#!/bin/bash
cloudflared tunnel run --protocol http2 --token '${token}' 2>&1 | tee -a '${CF_SCREEN_LOG}'
EOF
    chmod 700 "$CF_SCREEN_SCRIPT"

    stop_screen_cf
    systemctl stop cloudflared >/dev/null 2>&1 || true

    # Launch detached background screen 'cf' (no new screen page opens for user)
    screen -dmS "$CF_SCREEN_NAME" "$CF_SCREEN_SCRIPT"
}

# ==========================================================
# OPTION [1] SUB-MENU: INSTALLER 1 & INSTALLER 2
# ==========================================================
install_cf_menu() {
    check_root || return 1

    while true; do
        show_sub_header "INSTALL CLOUDFLARED — SELECT INSTALLER" "$G"

        echo -e " ${C}╔${HR}╗${N}"
        printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "CHOOSE INSTALLATION METHOD" "[ SPARK TECH | SKA ]"
        echo -e " ${C}╠${HR}╣${N}"
        box_empty "$C"
        printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Installer 1 (Systemd Service)" "APT Repo + Auto Service"
        printf " ${C}║${N}  ${V}${BOLD}[2]${N}  ${V}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Installer 2 (Screen + HTTP2)" "Binary + v2 Repo + screen cf"
        box_empty "$C"
        echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
        printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Back to Main Menu" "Return"
        echo -e " ${C}╚${HR}╝${N}\n"

        echo -e " ${C}╔═[${G}${BOLD}INSTALLER SELECT${N}${C}]═[${D}SELECT 0-2${C}]${N}"
        echo -ne " ${C}╚═${M}❯ ${W}"
        read -r sub_opt
        printf "${N}"

        case "$sub_opt" in
            1)
                transition_anim "Starting Installer 1 (Systemd)"
                install_cf_v1
                echo ""
                read -rp " Press Enter to continue..."
                return 0
                ;;
            2)
                transition_anim "Starting Installer 2 (Screen + HTTP2)"
                install_cf_v2
                echo ""
                read -rp " Press Enter to continue..."
                return 0
                ;;
            0|q|Q)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid selection! Please choose 0-2.${N}"
                sleep 0.8
                ;;
        esac
    done
}

# ==========================================================
# INSTALLER 1: STANDARD APT + SYSTEMD SERVICE
# ==========================================================
install_cf_v1() {
    show_sub_header "INSTALLER 1 — SYSTEMD SERVICE (AUTO-FIX)" "$G"

    print_section "01" "REPOSITORY & BINARY SETUP"
    run_step 1 3 "Adding Cloudflare APT repository" setup_cf_repo_v1 || return 1
    run_step 2 3 "Installing cloudflared binary" install_cf_pkg_v1 || return 1
    run_step 3 3 "Cleaning conflicting services" clean_old_cf_service || true

    print_section "02" "TUNNEL TOKEN CONFIGURATION"
    echo -e " ${Y}▸${N} ${W}Paste your Cloudflare Tunnel Token below${N}"
    echo -e " ${D}  (Raw token OR full 'sudo cloudflared service install <token>' — auto cleaned)${N}\n"
    echo -ne " ${M}❯ ${C}INPUT TOKEN: ${W}"
    read -r USER_TOKEN
    printf "${N}"

    local CLEAN_TOKEN
    CLEAN_TOKEN=$(extract_cf_token "$USER_TOKEN")

    if [[ -z "$CLEAN_TOKEN" ]]; then
        echo -e "\n ${R}✕ Token cannot be empty!${N}"
        return 1
    fi

    echo -e " ${G}✓ ${D}Token parsed cleanly (${#CLEAN_TOKEN} chars)${N}\n"

    cloudflared service uninstall >/dev/null 2>&1 || true
    run_step 1 1 "Registering & starting tunnel" cloudflared service install "$CLEAN_TOKEN" || return 1

    sleep 2
    echo ""
    if systemctl is-active --quiet cloudflared 2>/dev/null; then
        echo -e " ${G}╔${HR}╗${N}"
        printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "CLOUDFLARED TUNNEL ONLINE" "SPARK TECH | SKA"
        echo -e " ${G}╠${HR}╣${N}"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${G}%-54.54s${N}  ${G}║${N}\n" "Status" "ACTIVE (SYSTEMD SERVICE)"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Logs Cmd" "journalctl -u cloudflared -f"
        echo -e " ${G}╚${HR}╝${N}"
    else
        echo -e " ${R}✕ Tunnel service failed to start.${N}"
        echo -e " ${D}  Debug command: ${W}sudo journalctl -u cloudflared -f${N}"
    fi
}

# ==========================================================
# INSTALLER 2: BINARY + V2 REPO + DETACHED SCREEN (HTTP2)
# ==========================================================
install_cf_v2() {
    show_sub_header "INSTALLER 2 — BINARY + SCREEN (HTTP2)" "$V"

    print_section "01" "BINARY, V2 REPOSITORY & SCREEN SETUP"
    run_step 1 4 "Downloading latest cloudflared binary" download_cf_binary_v2 || return 1
    run_step 2 4 "Adding Cloudflare public-v2 keyring" setup_cf_repo_v2 || return 1
    run_step 3 4 "Installing cloudflared & screen (APT)" install_cf_and_screen_v2 || return 1
    run_step 4 4 "Cleaning conflicting services" clean_old_cf_service || true

    print_section "02" "TUNNEL TOKEN INPUT (SCREEN: cf | HTTP2)"
    echo -e " ${Y}▸${N} ${W}Command format:${N} ${C}cloudflared tunnel run --protocol http2 --token (token)${N}"
    echo -e " ${D}  Paste raw token OR full 'sudo cloudflared service install <token>'${N}"
    echo -e " ${D}  (Prefix will be removed automatically & screen 'cf' runs in background)${N}\n"
    echo -ne " ${M}❯ ${C}INPUT TOKEN: ${W}"
    read -r USER_TOKEN
    printf "${N}"

    local CLEAN_TOKEN
    CLEAN_TOKEN=$(extract_cf_token "$USER_TOKEN")

    if [[ -z "$CLEAN_TOKEN" ]]; then
        echo -e "\n ${R}✕ Token cannot be empty!${N}"
        return 1
    fi

    echo -e " ${G}✓ ${D}Token parsed cleanly (${#CLEAN_TOKEN} chars)${N}\n"

    run_step 1 1 "Starting detached screen '${CF_SCREEN_NAME}' (http2)" start_cf_screen_v2 "$CLEAN_TOKEN" || return 1

    sleep 3
    echo ""
    if is_screen_cf_running && pgrep -f "cloudflared tunnel run" >/dev/null 2>&1; then
        echo -e " ${G}╔${HR}╗${N}"
        printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "CLOUDFLARED TUNNEL ONLINE" "SPARK TECH | SKA"
        echo -e " ${G}╠${HR}╣${N}"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${G}%-54.54s${N}  ${G}║${N}\n" "Status" "ACTIVE (SCREEN: ${CF_SCREEN_NAME} | PROTOCOL: HTTP2)"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Logs File" "${CF_SCREEN_LOG}"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "Attach Cmd" "screen -r ${CF_SCREEN_NAME}  (Ctrl+A then D to detach)"
        echo -e " ${G}╚${HR}╝${N}"
    else
        echo -e " ${R}✕ Cloudflared failed to stay running inside screen '${CF_SCREEN_NAME}'.${N}"
        if [[ -s "$CF_SCREEN_LOG" ]]; then
            echo -e "\n ${R}▸ Recent Log Output:${N}"
            tail -n 6 "$CF_SCREEN_LOG" | sed "s/^/   /"
        fi
    fi
}

# ==========================================================
# OPTION [2]: CLOUDFLARED SERVICE CONTROLS (SYSTEMD & SCREEN)
# ==========================================================
manage_cf_service() {
    check_root || return 1

    while true; do
        show_sub_header "CLOUDFLARED SERVICE CONTROLS" "$Y"
        get_sys_info

        echo -e " ${C}▸${N} ${D}Status :${N} ${SYS_STATUS_COL}● ${SYS_STATUS_TXT}${N}   ${D}│   PID:${N} ${C}${SYS_PID}${N}   ${D}│   Mode:${N} ${W}${SYS_MODE}${N}"
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Start Cloudflared${N}          ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Stop Cloudflared${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Restart Cloudflared${N}        ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Live Logs (Ctrl+C exits)${N}"
        echo -e "  ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Detailed Status${N}            ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose action ${D}[0-5]${W}: ${C}"
        read -r act
        printf "${N}"

        case "$act" in
            1)
                if systemctl list-unit-files 2>/dev/null | grep -q "^cloudflared.service"; then
                    systemctl start cloudflared && echo -e "\n ${G}✓ Cloudflared (systemd) started.${N}" || echo -e "\n ${R}✕ Failed to start Cloudflared.${N}"
                elif [[ -x "$CF_SCREEN_SCRIPT" ]]; then
                    stop_screen_cf
                    screen -dmS "$CF_SCREEN_NAME" "$CF_SCREEN_SCRIPT"
                    sleep 2
                    is_screen_cf_running && echo -e "\n ${G}✓ Cloudflared (screen '${CF_SCREEN_NAME}') started.${N}" || echo -e "\n ${R}✕ Failed to start screen '${CF_SCREEN_NAME}'.${N}"
                else
                    echo -e "\n ${R}✕ No Cloudflared service or screen config found. Install first.${N}"
                fi
                sleep 1
                ;;
            2)
                systemctl stop cloudflared >/dev/null 2>&1 || true
                stop_screen_cf
                echo -e "\n ${Y}✓ Cloudflared stopped.${N}"
                sleep 1
                ;;
            3)
                if is_screen_cf_running || { [[ -x "$CF_SCREEN_SCRIPT" ]] && ! systemctl list-unit-files 2>/dev/null | grep -q "^cloudflared.service"; }; then
                    stop_screen_cf
                    screen -dmS "$CF_SCREEN_NAME" "$CF_SCREEN_SCRIPT"
                    sleep 2
                    is_screen_cf_running && echo -e "\n ${G}✓ Cloudflared (screen '${CF_SCREEN_NAME}') restarted.${N}" || echo -e "\n ${R}✕ Failed to restart screen '${CF_SCREEN_NAME}'.${N}"
                elif systemctl list-unit-files 2>/dev/null | grep -q "^cloudflared.service"; then
                    systemctl restart cloudflared && echo -e "\n ${G}✓ Cloudflared (systemd) restarted.${N}" || echo -e "\n ${R}✕ Failed to restart Cloudflared.${N}"
                else
                    echo -e "\n ${R}✕ No Cloudflared service or screen config found.${N}"
                fi
                sleep 1
                ;;
            4)
                if is_screen_cf_running || { [[ -f "$CF_SCREEN_LOG" ]] && ! systemctl is-active --quiet cloudflared 2>/dev/null; }; then
                    echo -e "\n ${D}Showing live screen '${CF_SCREEN_NAME}' logs — press Ctrl+C to return...${N}\n"
                    ( trap 'exit 0' INT; tail -n 50 -f "$CF_SCREEN_LOG" )
                else
                    echo -e "\n ${D}Showing live cloudflared systemd logs — press Ctrl+C to return...${N}\n"
                    ( trap 'exit 0' INT; journalctl -u cloudflared -n 50 -f )
                fi
                ;;
            5)
                echo ""
                if is_screen_cf_running || [[ -f "$CF_SCREEN_SCRIPT" ]]; then
                    echo -e " ${C}▸ Screen Session (${CF_SCREEN_NAME}):${N}"
                    screen -ls 2>/dev/null | grep -E "Socket|${CF_SCREEN_NAME}" | sed "s/^/   /" || echo -e "   ${D}No active screen session${N}"
                    echo -e "\n ${C}▸ Running Process:${N}"
                    pgrep -af "cloudflared" 2>/dev/null | sed -E 's/--token[[:space:]]+[^[:space:]]+/--token [HIDDEN]/g' | sed "s/^/   /" || echo -e "   ${D}Not running${N}"
                    if [[ -s "$CF_SCREEN_LOG" ]]; then
                        echo -e "\n ${C}▸ Last 10 Log Lines:${N}"
                        tail -n 10 "$CF_SCREEN_LOG" | sed "s/^/   /"
                    fi
                fi
                if systemctl list-unit-files 2>/dev/null | grep -q "^cloudflared.service"; then
                    echo ""
                    systemctl status cloudflared --no-pager || true
                fi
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
# OPTION [3]: UNINSTALL CLOUDFLARED (BOTH MODES)
# ==========================================================
uninstall_cf() {
    show_sub_header "UNINSTALL CLOUDFLARED" "$R"

    check_root || return 1

    echo -e " ${R}${BOLD}◈ WARNING — DESTRUCTIVE ACTION${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops systemd service & kills screen '${CF_SCREEN_NAME}' tunnel${N}"
    echo -e " ${W}▸ Removes cloudflared package, /usr/local/bin/cloudflared & APT repo${N}"
    echo -e " ${W}▸ Cleans ${CF_SCREEN_SCRIPT} and ${CF_SCREEN_LOG}${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to proceed? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 3 "Stopping service & screen session" bash -c "screen -S '${CF_SCREEN_NAME}' -X quit >/dev/null 2>&1 || true; pkill -f 'cloudflared tunnel run' >/dev/null 2>&1 || true; cloudflared service uninstall >/dev/null 2>&1 || true"
    run_step 2 3 "Removing cloudflared package & bin" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get remove -y cloudflared -qq >/dev/null 2>&1 || true; rm -f /usr/local/bin/cloudflared'
    run_step 3 3 "Cleaning repos, keyrings & logs" rm -rf /etc/apt/sources.list.d/cloudflared.list /usr/share/keyrings/cloudflare-main.gpg /usr/share/keyrings/cloudflare-public-v2.gpg "$CF_SCREEN_SCRIPT" "$CF_SCREEN_LOG"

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
    echo -e " ${M}║             ${C}Thank you for using ${W}${BOLD}CLOUDFLARE ${M}|${W} SPARK TECH | SKA${N}             ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Cloudflare Manager safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}CLOUDFLARE${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case $option in
        1)
            transition_anim "Opening Cloudflared Installer Menu"
            install_cf_menu
            ;;
        2)
            transition_anim "Opening Cloudflared Service Controls"
            manage_cf_service
            ;;
        3)
            transition_anim "Opening Cloudflared Uninstaller"
            uninstall_cf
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
