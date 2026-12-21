#!/bin/bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_tailscale_$$.log"
TS_UP_LOG="/tmp/.spark_ts_up_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG" "$TS_UP_LOG"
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

# Live System & Tailscale Telemetry
get_sys_info() {
    SYS_STATUS_TXT="NOT INSTALLED"
    SYS_STATUS_COL="$D"
    SYS_TS_IP="---"
    SYS_TS_MODE="Standard"

    if [[ -f /etc/default/tailscaled ]] && grep -q "userspace-networking" /etc/default/tailscaled 2>/dev/null; then
        SYS_TS_MODE="Userspace"
    fi

    if command -v tailscale >/dev/null 2>&1; then
        if systemctl is-active --quiet tailscaled 2>/dev/null; then
            SYS_STATUS_TXT="ACTIVE (RUNNING)"
            SYS_STATUS_COL="$G"
            SYS_TS_IP=$(tailscale ip -4 2>/dev/null | head -n 1)
            [[ -z "$SYS_TS_IP" ]] && SYS_TS_IP="Not Logged In"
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

# Startup Splash Animation (TAILSCALE)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                ${M}${BOLD}▀█▀╗ ▄▀█╗ █╗ █╗   █▀▀╗ █▀▀╗ ▄▀█╗ █╗   █▀▀╗${N}                 ${C}║${N}"
        " ${C}║                ${V}${BOLD} █╔╝ █▀█║ █║ █║   ▀▀█║ █╔═╝ █▀█║ █║   █▀▀╗${N}                 ${C}║${N}"
        " ${C}║                ${B}${BOLD} ▀╝  ▀ ▀╝ ▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}                 ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║       ${M}✦${W}${BOLD}  TAILSCALE VPN MANAGER  ${C}|${W}  AUTO-FIX  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}       ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Tailscale...${N}" "$p"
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
    echo -e " ${M}║                ${C}${BOLD}▀█▀╗ ▄▀█╗ █╗ █╗   █▀▀╗ █▀▀╗ ▄▀█╗ █╗   █▀▀╗${N}                 ${M}║${N}"
    echo -e " ${M}║                ${V}${BOLD} █╔╝ █▀█║ █║ █║   ▀▀█║ █╔═╝ █▀█║ █║   █▀▀╗${N}                 ${M}║${N}"
    echo -e " ${M}║                ${B}${BOLD} ▀╝  ▀ ▀╝ ▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}                 ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_STATUS_COL}● %-18.18s${N}  ${D}│${N}  ${D}IP: ${C}%-16.16s${N}  ${D}│${N}  ${D}MODE: ${W}%-15.15s${N}  ${M}║${N}\n" "$SYS_STATUS_TXT" "$SYS_TS_IP" "$SYS_TS_MODE"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "TAILSCALE VPN MANAGER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Tailscale" "Auto Userspace Fix + SSH"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Tailscale Service Controls" "Start / Restart / Logs"
    printf " ${C}║${N}  ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Uninstall Tailscale" "Purge Package & Data"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit Tailscale Manager" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}TAILSCALE${N}  ${D}»${N}  ${W}${BOLD}%-55s${N}  ${border_col}║${N}\n" "$title"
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

download_install_tailscale() {
    bash -o pipefail -c 'curl -fsSL https://tailscale.com/install.sh | sh'
}

start_tailscaled_initial() {
    systemctl enable tailscaled >/dev/null 2>&1 || true
    systemctl start tailscaled >/dev/null 2>&1 || true
    sleep 1
    return 0
}

# Apply Userspace Networking Fix automatically with sed (No nano needed)
apply_userspace_fix() {
    touch /etc/default/tailscaled
    chmod +w /etc/default/tailscaled
    if grep -qE '^[[:space:]]*#?[[:space:]]*FLAGS=' /etc/default/tailscaled; then
        sed -i -E 's|^[[:space:]]*#?[[:space:]]*FLAGS=.*|FLAGS="--tun=userspace-networking"|' /etc/default/tailscaled
    else
        echo 'FLAGS="--tun=userspace-networking"' >> /etc/default/tailscaled
    fi
    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl restart tailscaled || return 1
    sleep 2
    return 0
}

# Run 'tailscale up' and detect whether an auth link appears or already connected
# Returns: 0 = Authorized / OK | 1 = Failed or No link detected
attempt_tailscale_up() {
    : > "$TS_UP_LOG"
    tailscale up > "$TS_UP_LOG" 2>&1 &
    local ts_pid=$!
    local auth_url=""
    local waited=0
    local max_wait=24   # 24 * 0.5s = 12 seconds wait for auth link

    printf "\e[?25l"
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0

    while [[ $waited -lt $max_wait ]]; do
        # Check if auth link appeared in output
        auth_url=$(grep -oE 'https://[^[:space:]]+' "$TS_UP_LOG" 2>/dev/null | head -n 1)
        if [[ -n "$auth_url" ]]; then
            printf "\r\e[K\e[?25h"
            echo -e " ${G}✓ ${W}${BOLD}Authentication link detected!${N}"
            echo -e " ${D}${LINE}${N}"
            echo -e " ${C}▸ ${W}Open this link in your browser to authorize:${N}"
            echo -e "\n   ${Y}${BOLD}${auth_url}${N}\n"
            echo -e " ${D}  Waiting for you to complete login in browser (Ctrl+C to cancel)...${N}"

            wait "$ts_pid"
            local rc=$?
            if [[ $rc -eq 0 ]]; then
                echo -e " ${G}✓ ${W}Authorization successful!${N}"
                return 0
            else
                echo -e " ${R}✕ Tailscale authorization failed or was cancelled.${N}"
                return 1
            fi
        fi

        # Check if 'tailscale up' already exited
        if ! kill -0 "$ts_pid" 2>/dev/null; then
            wait "$ts_pid"
            local rc=$?
            printf "\r\e[K\e[?25h"
            if [[ $rc -eq 0 ]] && tailscale ip -4 >/dev/null 2>&1; then
                echo -e " ${G}✓ ${W}Tailscale is already authenticated & connected!${N}"
                return 0
            else
                return 1
            fi
        fi

        printf "\r ${M}${spin[$idx]} ${C}Checking for Tailscale login link...${N}"
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.5
        waited=$((waited + 1))
    done

    # Timed out without any auth link
    printf "\r\e[K\e[?25h"
    kill "$ts_pid" 2>/dev/null || true
    wait "$ts_pid" 2>/dev/null || true
    return 1
}

# Enable Tailscale SSH after authorization completes
enable_tailscale_ssh() {
    tailscale up --ssh || tailscale set --ssh
}

# Smart Connect Workflow: Standard first -> Auto Userspace Fallback -> Enable SSH
connect_tailscale_smart() {
    echo -e " ${C}▸ ${W}Running standard ${C}tailscale up${W} & checking for login link...${N}\n"

    if attempt_tailscale_up; then
        echo -e " ${G}✓ ${W}Direct connection OK!${N}\n"
    else
        echo -e " ${Y}⚠ No auth link detected (standard TUN unavailable or daemon error).${N}"
        if [[ -s "$TS_UP_LOG" ]]; then
            echo -e " ${D}  Last output: $(tail -n 1 "$TS_UP_LOG")${N}"
        fi
        echo -e " ${C}▸ ${W}Auto-applying Userspace Networking fix (${C}--tun=userspace-networking${W})...${N}\n"

        run_step 1 2 "Updating /etc/default/tailscaled" apply_userspace_fix || return 1
        run_step 2 2 "Verifying tailscaled service" systemctl is-active --quiet tailscaled || {
            echo -e " ${R}✕ tailscaled failed to start even in userspace mode.${N}"
            echo -e " ${D}  Check logs: ${W}journalctl -u tailscaled -n 30${N}"
            return 1
        }

        echo -e "\n ${C}▸ ${W}Retrying ${C}tailscale up${W} in userspace mode...${N}\n"
        if ! attempt_tailscale_up; then
            echo -e "\n ${R}✕ Still could not get auth link.${N}"
            [[ -s "$TS_UP_LOG" ]] && tail -n 5 "$TS_UP_LOG" | sed "s/^/   /"
            return 1
        fi
    fi

    # Final step: Enable Tailscale SSH after authorization
    echo ""
    run_step 1 1 "Enabling Tailscale SSH (--ssh)" enable_tailscale_ssh || {
        echo -e " ${Y}⚠ Tailscale connected, but enabling --ssh returned a warning.${N}"
    }
    return 0
}

# ==========================================================
# OPTION [1]: INSTALL TAILSCALE
# ==========================================================
install_tailscale() {
    show_sub_header "INSTALL TAILSCALE (AUTO-FIX + SSH)" "$G"

    check_root || return 1

    print_section "01" "INSTALLING TAILSCALE & DAEMON"
    run_step 1 2 "Downloading & installing Tailscale" download_install_tailscale || return 1
    run_step 2 2 "Starting tailscaled service" start_tailscaled_initial || true

    print_section "02" "AUTHENTICATION & AUTO USERSPACE CHECK"
    connect_tailscale_smart || return 1

    local ts_ip ts_mode="Standard (Kernel TUN)"
    ts_ip=$(tailscale ip -4 2>/dev/null | head -n 1)
    [[ -z "$ts_ip" ]] && ts_ip="Check 'tailscale status'"
    if grep -q "userspace-networking" /etc/default/tailscaled 2>/dev/null; then
        ts_mode="Userspace (--tun=userspace-networking)"
    fi

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "TAILSCALE INSTALLATION COMPLETE" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${G}${BOLD}%-54.54s${N}  ${G}║${N}\n" "Tailscale IP" "${ts_ip}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Network Mode" "${ts_mode}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "Tailscale SSH" "Enabled (tailscale up --ssh)"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Logs Command" "journalctl -u tailscaled -f"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: TAILSCALE SERVICE CONTROLS
# ==========================================================
manage_tailscale_service() {
    check_root || return 1

    while true; do
        show_sub_header "TAILSCALE SERVICE CONTROLS" "$Y"
        get_sys_info

        echo -e " ${C}▸${N} ${D}Status :${N} ${SYS_STATUS_COL}● ${SYS_STATUS_TXT}${N}   ${D}│   IP:${N} ${C}${SYS_TS_IP}${N}   ${D}│   Mode:${N} ${W}${SYS_TS_MODE}${N}"
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Start Tailscaled${N}           ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Stop Tailscaled${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Restart Tailscaled${N}         ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Live Logs (Ctrl+C exits)${N}"
        echo -e "  ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Tailscale Status & IP${N}      ${M}${BOLD}[6]${N} ${M}▸${N} ${W}Userspace Fix & Re-Auth${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose action ${D}[0-6]${W}: ${C}"
        read -r act
        printf "${N}"

        case "$act" in
            1)
                systemctl start tailscaled && echo -e "\n ${G}✓ tailscaled started.${N}" || echo -e "\n ${R}✕ Failed to start tailscaled.${N}"
                sleep 1
                ;;
            2)
                systemctl stop tailscaled && echo -e "\n ${Y}✓ tailscaled stopped.${N}" || echo -e "\n ${R}✕ Failed to stop tailscaled.${N}"
                sleep 1
                ;;
            3)
                systemctl restart tailscaled && echo -e "\n ${G}✓ tailscaled restarted.${N}" || echo -e "\n ${R}✕ Failed to restart tailscaled.${N}"
                sleep 1
                ;;
            4)
                echo -e "\n ${D}Showing live tailscaled logs — press Ctrl+C to return...${N}\n"
                ( trap 'exit 0' INT; journalctl -u tailscaled -n 50 -f )
                ;;
            5)
                echo ""
                tailscale status || true
                echo ""
                echo -e " ${C}▸ Tailscale IPs:${N}"
                tailscale ip 2>/dev/null | sed "s/^/   /" || echo -e "   ${D}Unavailable${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            6)
                echo ""
                run_step 1 1 "Applying --tun=userspace-networking" apply_userspace_fix && {
                    echo ""
                    connect_tailscale_smart
                }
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
# OPTION [3]: UNINSTALL TAILSCALE
# ==========================================================
uninstall_tailscale() {
    show_sub_header "UNINSTALL TAILSCALE" "$R"

    check_root || return 1

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops and disables tailscaled service${N}"
    echo -e " ${W}▸ Purges tailscale package & unused dependencies${N}"
    echo -e " ${W}▸ Deletes /var/lib/tailscale, /etc/tailscale & /var/cache/tailscale${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]([Ee][Ss])?$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 4 "Stopping & disabling tailscaled" bash -c 'systemctl stop tailscaled 2>/dev/null || true; systemctl disable tailscaled 2>/dev/null || true'
    run_step 2 4 "Purging tailscale package" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get purge -y tailscale -qq >/dev/null 2>&1 || true'
    run_step 3 4 "Cleaning Tailscale config & data" rm -rf /var/lib/tailscale /etc/tailscale /var/cache/tailscale /etc/default/tailscaled
    run_step 4 4 "Removing unused dependencies" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get autoremove -y -qq >/dev/null 2>&1 || true'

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
    echo -e " ${M}║             ${C}Thank you for using ${W}${BOLD}TAILSCALE ${M}|${W} SPARK TECH | SKA${N}              ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Tailscale Manager safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}TAILSCALE${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case $option in
        1)
            transition_anim "Opening Tailscale Installer"
            install_tailscale
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
            transition_anim "Opening Tailscale Service Controls"
            manage_tailscale_service
            ;;
        3)
            transition_anim "Opening Tailscale Uninstaller"
            uninstall_tailscale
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
