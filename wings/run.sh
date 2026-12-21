#!/bin/bash

# Restore cursor safely on exit / Ctrl+C
trap 'printf "\e[?25h\e[0m\n"; exit 0' INT TERM

# Repository URLs (coding-ultra/Command-/wings)
BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/wings"
WINGS_V1_URL="${BASE_URL}/V1/wings.sh"
WINGS_V2_URL="${BASE_URL}/V2/wings.sh"
DB_URL="${BASE_URL}/database"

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

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Live System Info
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

# Safe Remote Script Runner (Interactive TTY + Cache Bust + CRLF Fix)
run_remote_script() {
    local label="$1"
    local url="$2"
    local tmp_script
    tmp_script=$(mktemp /tmp/spark_mod_XXXXXX.sh)

    echo -e "\n ${C}▸${N} ${D}Loading ${W}${BOLD}${label}${N}${D}...${N}"
    if curl -fsSL "${url}?_=$(date +%s)" -o "$tmp_script"; then
        sed -i 's/\r$//' "$tmp_script" 2>/dev/null || true
        chmod +x "$tmp_script"
        if [[ -t 0 ]]; then
            bash "$tmp_script"
        elif [[ -r /dev/tty ]]; then
            bash "$tmp_script" </dev/tty
        else
            bash "$tmp_script"
        fi
        local rc=$?
        rm -f "$tmp_script"
        return $rc
    else
        echo -e " ${R}✕ Failed to download ${label}!${N}"
        echo -e " ${D}  URL: ${url}${N}"
        rm -f "$tmp_script"
        return 1
    fi
}

# Animated Module Transition
transition_anim() {
    local label="$1"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    printf "\e[?25l"
    echo ""
    for ((k=0; k<12; k++)); do
        local idx=$((k % ${#frames[@]}))
        printf "\r ${M}${frames[$idx]} ${C}%-45s${N}" "$label..."
        sleep 0.045
    done
    printf "\r ${G}✓ ${W}${BOLD}%-45s${N}\n" "$label - Ready"
    sleep 0.2
    printf "\e[?25h"
}

# Startup Splash Animation (WINGS & DATABASE)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║ ${M}${BOLD}█   █╗ █╗ █▄ █╗ █▀▀▀╗ █▀▀╗${N}  ${C}${BOLD}▄▀▄ ${N}  ${W}${BOLD}█▀▄╗ ▄▀█╗ ▀█▀╗ ▄▀█╗ █▀▄╗ ▄▀█╗ █▀▀╗ █▀▀╗${N} ${C}║${N}"
        " ${C}║ ${V}${BOLD}█ █ █║ █║ █ ▀█║ █ ▀█║ ▀▀█║${N}  ${M}${BOLD}█▄▀▄${N}  ${C}${BOLD}█ █║ █▀█║  █╔╝ █▀█║ █▀▄║ █▀█║ ▀▀█║ █▀▀╗${N} ${C}║${N}"
        " ${C}║ ${B}${BOLD}▀▄▀▄▀╝ ▀╝ ▀  ▀╝ ▀▀▀▀╝ ▀▀▀╝${N}  ${V}${BOLD}▀▀ ▀${N}  ${D}${BOLD}▀▀╝  ▀ ▀╝  ▀╝  ▀ ▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N} ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║    ${M}✦${W}${BOLD}  WINGS & DATABASE  ${C}|${W}  CONTROL PANEL v3.0  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}     ${C}║${N}"
        " ${C}╚${HR}╝${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.055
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Wings & DB...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!    ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.4
    printf "\e[?25h"
}

# Main Header Banner + Live Status Bar (Exact 75-char inner width)
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║ ${C}${BOLD}█   █╗ █╗ █▄ █╗ █▀▀▀╗ █▀▀╗${N}  ${M}${BOLD}▄▀▄ ${N}  ${W}${BOLD}█▀▄╗ ▄▀█╗ ▀█▀╗ ▄▀█╗ █▀▄╗ ▄▀█╗ █▀▀╗ █▀▀╗${N} ${M}║${N}"
    echo -e " ${M}║ ${V}${BOLD}█ █ █║ █║ █ ▀█║ █ ▀█║ ▀▀█║${N}  ${M}${BOLD}█▄▀▄${N}  ${C}${BOLD}█ █║ █▀█║  █╔╝ █▀█║ █▀▄║ █▀█║ ▀▀█║ █▀▀╗${N} ${M}║${N}"
    echo -e " ${M}║ ${B}${BOLD}▀▄▀▄▀╝ ▀╝ ▀  ▀╝ ▀▀▀▀╝ ▀▀▀╝${N}  ${V}${BOLD}▀▀ ▀${N}  ${D}${BOLD}▀▀╝  ▀ ▀╝  ▀╝  ▀ ▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N} ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}● ONLINE${N}   ${D}│${N}   ${D}HOST: ${W}%-19.19s${N}   ${D}│${N}   ${D}RAM: ${C}%-19.19s${N}  ${M}║${N}\n" "$SYS_HOST" "$SYS_RAM"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu (Exact 75-char inner width)
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "WINGS & DATABASE MANAGER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "SSL & Network Setup" "Certbot / Nginx"
    printf " ${C}║${N}  ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Wings Node Setup" "V1 & V2 Installers"
    printf " ${C}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Database Manager" "MySQL / MariaDB"
    printf " ${C}║${N}  ${V}${BOLD}[4]${N}  ${V}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Wings Service Control" "Start / Stop / Restart"
    printf " ${C}║${N}  ${M}${BOLD}[5]${N}  ${M}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Wings Logs & Debug" "Debug / Errors / Live"
    printf " ${C}║${N}  ${R}${BOLD}[6]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Uninstall Wings" "Panel-Safe Clean"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Exit Control Panel" "Close Session"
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
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}WINGS & DB${N}  ${D}»${N}  ${W}${BOLD}%-54.54s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# Live Spinner + Progress Bar Runner
run_step() {
    local current=$1
    local total=$2
    local message=$3
    shift 3

    local width=24
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))
    local fbar=""
    local ebar=""
    for ((i=0; i<filled; i++)); do fbar+="█"; done
    for ((i=0; i<empty; i++)); do ebar+="░"; done

    "$@" > /dev/null 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local i=0

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$i]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${W}%-34s${N}" "$percent" "$message"
        i=$(( (i + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local status=$?

    if [[ $status -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${W}%-34s${N}\n" "$percent" "$message"
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${R}%-34s${N}\n" "$percent" "$message"
    fi
    printf "\e[?25h"
}

# Quick Action Spinner
run_action() {
    local label="$1"
    shift
    "$@" > /dev/null 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local i=0

    printf "\e[?25l"
    echo ""
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$i]} ${C}%-45s${N}" "$label..."
        i=$(( (i + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${W}${BOLD}%-45s${N}\n" "$label - Done"
    else
        printf "\r ${R}✕ ${R}${BOLD}%-45s${N}\n" "$label - Failed (Is Wings installed?)"
    fi
    sleep 0.9
}

# Helper: Get Live Wings State (Icon separated for exact box alignment)
get_wings_status() {
    WINGS_ST_COL="$Y"
    WINGS_ST_ICON="○"
    WINGS_ST_TXT="NOT INSTALLED"
    if [[ -f /etc/systemd/system/wings.service ]]; then
        local state
        state=$(ascii_clean "$(systemctl is-active wings 2>/dev/null || true)")
        if [[ "$state" == "active" ]]; then
            WINGS_ST_COL="$G"
            WINGS_ST_ICON="●"
            WINGS_ST_TXT="RUNNING"
        else
            WINGS_ST_COL="$R"
            WINGS_ST_ICON="●"
            WINGS_ST_TXT="STOPPED (${state:-inactive})"
        fi
    fi
}

# Option 1: SSL & Public IP Setup
public_ip_setup() {
    show_sub_header "SSL & NETWORK SETUP" "$G"

    printf "\e[?25l"
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local tmp_ip="/tmp/.spark_ip_$$"
    (curl -s --max-time 5 https://ipinfo.io/ip || echo "Unable to detect") > "$tmp_ip" 2>/dev/null &
    local ip_pid=$!
    local s=0
    while kill -0 "$ip_pid" 2>/dev/null; do
        printf "\r ${C}${spin[$s]} ${D}Detecting Public IP...${N}"
        s=$(( (s + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$ip_pid"
    PUBLIC_IP=$(cat "$tmp_ip" 2>/dev/null)
    rm -f "$tmp_ip"
    [[ -z "$PUBLIC_IP" ]] && PUBLIC_IP="Unable to detect"
    printf "\e[?25h"
    printf "\r ${G}● ${D}PUBLIC IP ${C}▸ ${W}${BOLD}%-30s${N}\n" "$PUBLIC_IP"

    echo -e "\n ${M}${BOLD}◈ DOMAIN CONFIGURATION${N}"
    echo -e " ${D}${LINE}${N}"
    echo -ne " ${C}▸ ${W}Enter Domain for SSL ${D}(e.g., panel.example.com)${W}: ${C}"
    read -r DOMAIN
    printf "${N}"

    if [[ -z "$DOMAIN" ]]; then
        echo -e "\n ${R}✕ No domain entered. Setup aborted.${N}"
        echo -e " ${D}${LINE}${N}\n"
        read -rp " Press Enter to continue..."
        return
    fi

    echo -e " ${G}✓ ${D}Target Domain ${C}▸ ${W}${BOLD}$DOMAIN${N}"

    echo -e "\n ${M}${BOLD}◈ STEP 01 ${D}─ ${W}SYSTEM UPDATES & DATABASE${N}"
    echo -e " ${D}${LINE}${N}"

    run_step 1 5 "Updating package list" apt update -y
    run_step 2 5 "Installing MySQL & MariaDB" apt install -y mysql-server mariadb-server
    run_step 3 5 "Starting database services" bash -c "systemctl enable mysql; systemctl enable mariadb; systemctl start mysql; systemctl start mariadb"

    echo -e "\n ${M}${BOLD}◈ STEP 02 ${D}─ ${W}SSL CERTIFICATE PROVISIONING${N}"
    echo -e " ${D}${LINE}${N}"

    run_step 4 5 "Installing Certbot + Nginx" apt install -y certbot python3-certbot-nginx
    run_step 5 5 "Requesting SSL certificate" certbot certonly --nginx -d "$DOMAIN" --non-interactive --agree-tos --email "admin@$DOMAIN"

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ COMPLETE${N} ${D}│${N} ${W}SSL setup finished for ${C}${DOMAIN}${N}\n"
    read -rp " Press Enter to return to menu..."
}

# Option 2: Wings Node Setup Sub-Menu (V1 & V2)
wings_install_menu() {
    while true; do
        show_sub_header "WINGS NODE SETUP (V1 & V2)" "$C"

        echo -e " ${C}╔${HR}╗${N}"
        printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "SELECT WINGS VERSION" "[ INSTALLER HUB ]"
        echo -e " ${C}╠${HR}╣${N}"
        box_empty "$C"
        printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "PTERO V1 Installer" "wings/V1/wings.sh"
        printf " ${C}║${N}  ${V}${BOLD}[2]${N}  ${V}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "PTERO V2 Installer" "wings/V2/wings.sh"
        box_empty "$C"
        echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
        printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Back to Main Menu" "Return"
        echo -e " ${C}╚${HR}╝${N}\n"

        echo -e " ${C}╔═[${M}${BOLD}WINGS INSTALLER${N}${C}]═[${D}SELECT 0-2${C}]${N}"
        echo -ne " ${C}╚═${M}❯ ${W}"
        read -r vopt
        printf "${N}"

        case $vopt in
            1)
                transition_anim "Launching Wings V1 Installer"
                run_remote_script "Wings V1 Installer (V1/wings.sh)" "$WINGS_V1_URL"
                echo ""
                read -rp " Press Enter to return to Wings menu..."
                ;;
            2)
                transition_anim "Launching Wings V2 Installer"
                run_remote_script "Wings V2 Installer (V2/wings.sh)" "$WINGS_V2_URL"
                echo ""
                read -rp " Press Enter to return to Wings menu..."
                ;;
            0|b|B)
                return
                ;;
            *)
                echo -e "\n ${R}✕ Invalid option! Please select 0-2${N}"
                sleep 0.8
                ;;
        esac
    done
}

# Option 4: Wings Service Control
wings_control() {
    while true; do
        show_sub_header "WINGS SERVICE CONTROL" "$V"
        get_wings_status

        echo -e " ${V}╔${HR}╗${N}"
        printf " ${V}║${N}  ${D}WINGS DAEMON${N}   ${D}│${N}   ${D}STATUS:${N} ${WINGS_ST_COL}${BOLD}${WINGS_ST_ICON} %-42.42s${N}  ${V}║${N}\n" "$WINGS_ST_TXT"
        echo -e " ${V}╠${HR}╣${N}"
        box_empty "$V"
        printf " ${V}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${V}║${N}\n" "Start Wings" "systemctl start wings"
        printf " ${V}║${N}  ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${V}║${N}\n" "Stop Wings" "systemctl stop wings"
        printf " ${V}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${V}║${N}\n" "Restart Wings" "systemctl restart wings"
        printf " ${V}║${N}  ${C}${BOLD}[4]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${V}║${N}\n" "Check Wings Status" "Detailed Service Info"
        box_empty "$V"
        echo -e " ${V}║  ${D}${THIN}${V}  ║${N}"
        printf " ${V}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${V}║${N}\n" "Back to Main Menu" "Return"
        echo -e " ${V}╚${HR}╝${N}\n"

        echo -e " ${V}╔═[${C}${BOLD}WINGS CONTROL${N}${V}]═[${D}SELECT 0-4${V}]${N}"
        echo -ne " ${V}╚═${M}❯ ${W}"
        read -r wopt
        printf "${N}"

        case $wopt in
            1)
                run_action "Starting Wings daemon" sudo systemctl start wings
                ;;
            2)
                run_action "Stopping Wings daemon" sudo systemctl stop wings
                ;;
            3)
                run_action "Restarting Wings daemon" sudo systemctl restart wings
                ;;
            4)
                echo ""
                sudo systemctl status wings --no-pager || true
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            0|b|B)
                return
                ;;
            *)
                echo -e "\n ${R}✕ Invalid option! Please select 0-4${N}"
                sleep 0.8
                ;;
        esac
    done
}

# Option 5: Wings Logs & Debug Suite
wings_logs() {
    while true; do
        show_sub_header "WINGS LOGS & DEBUG" "$M"
        get_wings_status

        echo -e " ${M}╔${HR}╗${N}"
        printf " ${M}║${N}  ${D}LOG ENGINE  ${N}   ${D}│${N}   ${D}STATUS:${N} ${WINGS_ST_COL}${BOLD}${WINGS_ST_ICON} %-42.42s${N}  ${M}║${N}\n" "$WINGS_ST_TXT"
        echo -e " ${M}╠${HR}╣${N}"
        box_empty "$M"
        printf " ${M}║${N}  ${M}${BOLD}[1]${N}  ${M}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${M}║${N}\n" "Wings Debug Mode" "Live wings --debug"
        printf " ${M}║${N}  ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${M}║${N}\n" "Errors & Issues Only" "Filter Fatal/Error/TLS"
        printf " ${M}║${N}  ${C}${BOLD}[3]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${M}║${N}\n" "Live Service Logs" "journalctl -u wings -f"
        printf " ${M}║${N}  ${Y}${BOLD}[4]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${M}║${N}\n" "Last 100 Log Lines" "Quick Snapshot"
        printf " ${M}║${N}  ${G}${BOLD}[5]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${M}║${N}\n" "Quick Diagnostics" "Config / Docker / SSL"
        box_empty "$M"
        echo -e " ${M}║  ${D}${THIN}${M}  ║${N}"
        printf " ${M}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${M}║${N}\n" "Back to Main Menu" "Return"
        echo -e " ${M}╚${HR}╝${N}\n"

        echo -e " ${M}╔═[${C}${BOLD}WINGS LOGS & DEBUG${N}${M}]═[${D}SELECT 0-5${M}]${N}"
        echo -ne " ${M}╚═${C}❯ ${W}"
        read -r lopt
        printf "${N}"

        case $lopt in
            1)
                show_sub_header "WINGS DEBUG MODE (wings --debug)" "$M"
                if [[ ! -x /usr/local/bin/wings ]] && ! command -v wings >/dev/null 2>&1; then
                    echo -e " ${R}✕ Wings binary not found at /usr/local/bin/wings.${N}\n"
                    read -rp " Press Enter to continue..."
                    continue
                fi

                local was_active
                was_active=$(systemctl is-active wings 2>/dev/null || true)
                if [[ "$was_active" == "active" ]]; then
                    echo -e " ${Y}▸ Stopping background Wings service to avoid port conflicts...${N}"
                    sudo systemctl stop wings >/dev/null 2>&1 || true
                fi

                echo -e " ${C}▸ Starting Wings in DEBUG mode (Press Ctrl+C to stop & return)...${N}"
                echo -e " ${D}${LINE}${N}\n"

                trap 'echo ""' INT
                if [[ -x /usr/local/bin/wings ]]; then
                    sudo /usr/local/bin/wings --debug || true
                else
                    sudo wings --debug || true
                fi
                trap 'printf "\e[?25h\e[0m\n"; exit 0' INT TERM

                echo -e "\n ${D}${LINE}${N}"
                if [[ "$was_active" == "active" ]]; then
                    run_action "Restoring Wings background service" sudo systemctl start wings
                else
                    echo -ne " ${C}▸ ${W}Start Wings background service now? ${D}(Y/n)${W}: ${C}"
                    read -r rst
                    printf "${N}"
                    if [[ "$rst" != "n" && "$rst" != "N" ]]; then
                        run_action "Starting Wings background service" sudo systemctl start wings
                    fi
                fi
                read -rp " Press Enter to return to log menu..."
                ;;
            2)
                show_sub_header "WINGS ERRORS & ISSUES FILTER" "$R"
                echo -e " ${D}Scanning recent Wings logs for errors, warnings, SSL & auth issues...${N}"
                echo -e " ${D}${LINE}${N}\n"

                local err_out=""
                err_out=$(sudo journalctl -u wings -n 300 --no-pager 2>/dev/null | grep -iE "error|fatal|warn|fail|panic|refused|denied|certificate|tls|token|bind|timeout|missing|invalid" | tail -n 40 || true)

                if [[ -z "$err_out" && -f /var/log/pterodactyl/wings.log ]]; then
                    err_out=$(grep -iE "error|fatal|warn|fail|panic|refused|denied|certificate|tls|token|bind|timeout|missing|invalid" /var/log/pterodactyl/wings.log | tail -n 40 || true)
                fi

                if [[ -n "$err_out" ]]; then
                    echo -e "${R}${err_out}${N}"
                else
                    echo -e " ${G}✓ No errors or issues found in recent Wings logs.${N}"
                fi

                echo -e "\n ${D}${LINE}${N}"
                read -rp " Press Enter to continue..."
                ;;
            3)
                show_sub_header "LIVE WINGS SERVICE LOGS" "$C"
                echo -e " ${C}▸ Streaming live journalctl logs (Press Ctrl+C to return)...${N}"
                echo -e " ${D}${LINE}${N}\n"

                trap 'echo ""' INT
                sudo journalctl -u wings -f -n 50 || true
                trap 'printf "\e[?25h\e[0m\n"; exit 0' INT TERM

                echo -e "\n ${D}${LINE}${N}"
                read -rp " Press Enter to return to log menu..."
                ;;
            4)
                show_sub_header "LAST 100 WINGS LOG LINES" "$Y"
                sudo journalctl -u wings -n 100 --no-pager 2>/dev/null || echo -e " ${R}✕ Unable to read journalctl logs.${N}"
                echo -e "\n ${D}${LINE}${N}"
                read -rp " Press Enter to continue..."
                ;;
            5)
                show_sub_header "WINGS QUICK DIAGNOSTICS" "$G"

                local d_st w_st cfg_st ssl_st p8080 p2022
                d_st=$(systemctl is-active docker 2>/dev/null || echo "inactive")
                w_st=$(systemctl is-active wings 2>/dev/null || echo "inactive")

                if [[ -f /etc/pterodactyl/config.yml && -s /etc/pterodactyl/config.yml ]]; then
                    cfg_st="${G}Present (/etc/pterodactyl/config.yml)${N}"
                else
                    cfg_st="${R}Missing or Empty (/etc/pterodactyl/config.yml)${N}"
                fi

                if [[ -f /etc/certs/wing/fullchain.pem && -f /etc/certs/wing/privkey.pem ]]; then
                    ssl_st="${G}Self-Signed Found (/etc/certs/wing/)${N}"
                elif ls /etc/letsencrypt/live/*/fullchain.pem >/dev/null 2>&1; then
                    ssl_st="${G}Let's Encrypt Cert Found${N}"
                else
                    ssl_st="${Y}No Standard SSL Cert Detected${N}"
                fi

                p8080=$(ss -tulpn 2>/dev/null | grep -E ":8080\b" | head -n 1 || echo "Not listening")
                p2022=$(ss -tulpn 2>/dev/null | grep -E ":2022\b" | head -n 1 || echo "Not listening")

                echo -e " ${C}▸${N} ${D}Docker Service :${N} ${W}${BOLD}${d_st}${N}"
                echo -e " ${C}▸${N} ${D}Wings Service  :${N} ${W}${BOLD}${w_st}${N}"
                echo -e " ${C}▸${N} ${D}Config File    :${N} ${cfg_st}"
                echo -e " ${C}▸${N} ${D}SSL Certs      :${N} ${ssl_st}"
                echo -e " ${C}▸${N} ${D}Port 8080      :${N} ${W}${p8080}${N}"
                echo -e " ${C}▸${N} ${D}Port 2022 SFTP :${N} ${W}${p2022}${N}"

                echo -e "\n ${D}${LINE}${N}"
                read -rp " Press Enter to continue..."
                ;;
            0|b|B)
                return
                ;;
            *)
                echo -e "\n ${R}✕ Invalid option! Please select 0-5${N}"
                sleep 0.8
                ;;
        esac
    done
}

# Option 6: Uninstall Wings (Panel Safe)
uninstall_wings() {
    show_sub_header "UNINSTALL WINGS (PANEL SAFE)" "$R"

    echo -e " ${Y}${BOLD}◈ NOTICE${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Removes Pterodactyl Wings service & binaries${N}"
    echo -e " ${W}▸ Cleans Docker containers & cached images${N}"
    echo -e " ${G}▸ Panel installation remains completely intact${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to uninstall Wings? ${D}(y/N)${W}: ${R}"
    read -r U
    printf "${N}"

    if [[ "$U" != "y" && "$U" != "Y" ]]; then
        echo -e "\n ${D}○ Uninstallation cancelled.${N}\n"
        read -rp " Press Enter to continue..."
        return
    fi

    echo ""
    run_step 1 2 "Removing Wings daemon" bash -c "systemctl disable --now wings; rm -f /etc/systemd/system/wings.service; rm -rf /etc/pterodactyl /var/lib/pterodactyl; rm -f /usr/local/bin/wings"
    run_step 2 2 "Cleaning Docker system" docker system prune -a -f

    echo -e "\n ${M}${BOLD}◈ OPTIONAL ${D}─ ${W}DATABASE REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -ne " ${C}▸ ${W}Delete MariaDB database & user? ${D}(y/N)${W}: ${C}"
    read -r DBDEL
    printf "${N}"

    if [[ "$DBDEL" == "y" || "$DBDEL" == "Y" ]]; then
        echo -ne " ${D}  Database name: ${W}"
        read -r DROPDB
        echo -ne " ${D}  Database user: ${W}"
        read -r DROPUSER
        printf "${N}"

        if [[ -n "$DROPDB" ]]; then
            mysql -e "DROP DATABASE IF EXISTS \`$DROPDB\`;" 2>/dev/null
            echo -e " ${G}✓ Database '${W}$DROPDB${G}' deleted${N}"
        fi

        if [[ -n "$DROPUSER" ]]; then
            mysql -e "DROP USER IF EXISTS '$DROPUSER'@'127.0.0.1';" 2>/dev/null
            echo -e " ${G}✓ User '${W}$DROPUSER${G}' deleted${N}"
        fi

        mysql -e "FLUSH PRIVILEGES;" 2>/dev/null
    else
        echo -e " ${D}○ Database kept intact.${N}"
    fi

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ UNINSTALLATION COMPLETE${N} ${D}│${N} ${W}Panel files preserved.${N}\n"
    read -rp " Press Enter to continue..."
}

# Exit Animation (Exact 75-char inner width)
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║          ${C}Thank you for using ${W}${BOLD}WINGS & DATABASE ${M}|${W} SPARK TECH | SKA${N}          ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Wings & Database panel safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Launch Startup Intro
startup_animation

# Main Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}WINGS & DATABASE${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case $opt in
        1)
            transition_anim "Opening SSL & Network Setup"
            public_ip_setup
            ;;
        2)
            transition_anim "Opening Wings Installer Menu"
            wings_install_menu
            ;;
        3)
            transition_anim "Launching Database Manager"
            show_sub_header "DATABASE MANAGER" "$Y"
            run_remote_script "Database Manager (database)" "$DB_URL"
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            transition_anim "Opening Wings Service Control"
            wings_control
            ;;
        5)
            transition_anim "Opening Wings Logs & Debug"
            wings_logs
            ;;
        6)
            transition_anim "Opening Wings Uninstaller"
            uninstall_wings
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Please select 0-6${N}"
            sleep 0.9
            ;;
    esac
done
