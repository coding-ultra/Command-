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

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Live System & Cloudflared Telemetry
get_sys_info() {
    SYS_ARCH=$(dpkg --print-architecture 2>/dev/null || uname -m)
    SYS_STATUS_TXT="NOT INSTALLED"
    SYS_STATUS_COL="$D"
    SYS_PID="---"
    SYS_UPTIME="---"

    if command -v cloudflared >/dev/null 2>&1; then
        if systemctl is-active --quiet cloudflared 2>/dev/null; then
            SYS_STATUS_TXT="ACTIVE (RUNNING)"
            SYS_STATUS_COL="$G"
            SYS_PID=$(pgrep -x cloudflared 2>/dev/null | head -n 1 || echo "---")
            SYS_UPTIME=$(systemctl show -p ActiveEnterTimestamp cloudflared 2>/dev/null | cut -d'=' -f2 | cut -d' ' -f2-3)
            [[ -z "$SYS_UPTIME" ]] && SYS_UPTIME="Running"
        else
            SYS_STATUS_TXT="INACTIVE (STOPPED)"
            SYS_STATUS_COL="$R"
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
    printf " ${M}║${N}  ${SYS_STATUS_COL}● %-18.18s${N} ${D}│${N} ${D}ARCH: ${W}%-6.6s${N} ${D}│${N} ${D}PID: ${C}%-6.6s${N} ${D}│${N} ${D}UP: ${W}%-16.16s${N} ${M}║${N}\n" "$SYS_STATUS_TXT" "$SYS_ARCH" "$SYS_PID" "$SYS_UPTIME"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "CLOUDFLARED TUNNEL MANAGER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Cloudflared (Auto-Fix)" "Repo + Binary + Token"
    printf " ${C}║${N}  ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Uninstall Cloudflared" "Remove Service & Binary"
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
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}CLOUDFLARE${N}  ${D}»${N}  ${W}${BOLD}%-54s${N}  ${border_col}║${N}\n" "$title"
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

setup_cf_repo() {
    mkdir -p --mode=0755 /usr/share/keyrings
    curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg | tee /usr/share/keyrings/cloudflare-main.gpg >/dev/null || return 1
    echo 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main' | tee /etc/apt/sources.list.d/cloudflared.list >/dev/null
}

install_cf_pkg() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y cloudflared -qq || return 1
    command -v cloudflared >/dev/null 2>&1
}

clean_old_cf_service() {
    if systemctl list-units --type=service 2>/dev/null | grep -q cloudflared; then
        cloudflared service uninstall >/dev/null 2>&1 || true
    fi
    return 0
}

# ==========================================================
# OPTION [1]: INSTALL CLOUDFLARED
# ==========================================================
install_cf() {
    show_sub_header "INSTALL CLOUDFLARED TUNNEL (AUTO-FIX)" "$G"

    check_root || return 1

    print_section "01" "REPOSITORY & BINARY SETUP"
    run_step 1 3 "Adding Cloudflare APT repository" setup_cf_repo || return 1
    run_step 2 3 "Installing cloudflared binary" install_cf_pkg || return 1
    run_step 3 3 "Cleaning conflicting services" clean_old_cf_service || true

    print_section "02" "TUNNEL TOKEN CONFIGURATION"
    echo -e " ${Y}▸${N} ${W}Paste your Cloudflare Tunnel Token below${N}"
    echo -e " ${D}  (You can paste the full 'sudo cloudflared service install ...' command)${N}\n"
    echo -ne " ${M}❯ ${C}INPUT TOKEN: ${W}"
    read -r USER_TOKEN
    printf "${N}"

    # Clean command prefix if full command was pasted
    local CLEAN_TOKEN
    CLEAN_TOKEN=$(echo "$USER_TOKEN" | sed 's/sudo cloudflared service install //g' | sed 's/cloudflared service install //g' | xargs)

    if [[ -z "$CLEAN_TOKEN" ]]; then
        echo -e "\n ${R}✕ Token cannot be empty!${N}"
        return 1
    fi

    echo ""
    cloudflared service uninstall >/dev/null 2>&1 || true
    run_step 1 1 "Registering & starting tunnel" cloudflared service install "$CLEAN_TOKEN" || return 1

    sleep 2
    echo ""
    if systemctl is-active --quiet cloudflared 2>/dev/null; then
        echo -e " ${G}╔${HR}╗${N}"
        printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "CLOUDFLARED TUNNEL ONLINE" "SPARK TECH | SKA"
        echo -e " ${G}╠${HR}╣${N}"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${G}%-54.54s${N}  ${G}║${N}\n" "Status" "ACTIVE (RUNNING)"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Logs Cmd" "journalctl -u cloudflared -f"
        echo -e " ${G}╚${HR}╝${N}"
    else
        echo -e " ${R}✕ Tunnel service failed to start.${N}"
        echo -e " ${D}  Debug command: ${W}sudo journalctl -u cloudflared -f${N}"
    fi
}

# ==========================================================
# OPTION [2]: UNINSTALL CLOUDFLARED
# ==========================================================
uninstall_cf() {
    show_sub_header "UNINSTALL CLOUDFLARED" "$R"

    check_root || return 1

    echo -e " ${R}${BOLD}◈ WARNING — DESTRUCTIVE ACTION${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & uninstalls cloudflared tunnel service${N}"
    echo -e " ${W}▸ Removes cloudflared binary and APT repository${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to proceed? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 3 "Stopping & uninstalling service" bash -c 'cloudflared service uninstall >/dev/null 2>&1 || true'
    run_step 2 3 "Removing cloudflared package" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get remove -y cloudflared -qq >/dev/null 2>&1 || true'
    run_step 3 3 "Cleaning APT repo & keyring" rm -f /etc/apt/sources.list.d/cloudflared.list /usr/share/keyrings/cloudflare-main.gpg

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

    echo -e " ${C}╔═[${M}${BOLD}CLOUDFLARE${N}${C}]═[${D}SELECT 0-2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case $option in
        1)
            transition_anim "Opening Cloudflared Installer"
            install_cf
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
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
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-2.${N}"
            sleep 0.9
            ;;
    esac
done

