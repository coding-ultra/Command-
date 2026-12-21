#!/bin/bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_zerotier_$$.log"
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

# Live System & ZeroTier Telemetry
get_sys_info() {
    SYS_STATUS_TXT="NOT INSTALLED"
    SYS_STATUS_COL="$D"
    SYS_NODE_ID="---"
    SYS_NET_COUNT="0 Joined"

    if command -v zerotier-cli >/dev/null 2>&1; then
        if systemctl is-active --quiet zerotier-one 2>/dev/null; then
            SYS_STATUS_TXT="ACTIVE (RUNNING)"
            SYS_STATUS_COL="$G"
            local info_line net_cnt
            info_line=$(zerotier-cli info 2>/dev/null || true)
            SYS_NODE_ID=$(awk '{print $3}' <<< "$info_line")
            [[ -z "$SYS_NODE_ID" ]] && SYS_NODE_ID="Unknown"
            net_cnt=$(zerotier-cli listnetworks 2>/dev/null | awk 'NR>1 && NF>0 {c++} END {print c+0}')
            SYS_NET_COUNT="${net_cnt} Joined"
        else
            SYS_STATUS_TXT="INACTIVE (STOPPED)"
            SYS_STATUS_COL="$R"
            SYS_NODE_ID="Stopped"
            SYS_NET_COUNT="Offline"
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

# Startup Splash Animation (ZEROTIER)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                   ${M}${BOLD}▀▀█╗ █▀▀╗ █▀█╗ █▀█╗ ▀█▀╗ █╗ █▀▀╗ █▀█╗${N}                   ${C}║${N}"
        " ${C}║                   ${V}${BOLD}▄▀╔╝ █▀▀╗ █▀▄╝ █ █║  █╔╝ █║ █▀▀╗ █▀▄╝${N}                   ${C}║${N}"
        " ${C}║                   ${B}${BOLD}▀▀▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝  ▀╝  ▀╝ ▀▀▀╝ ▀ ▀╝${N}                   ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║     ${M}✦${W}${BOLD}  ZEROTIER CONTROL PANEL  ${C}|${W}  VPN MANAGER  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}     ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading ZeroTier...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!   ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live ZeroTier Telemetry
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║                   ${C}${BOLD}▀▀█╗ █▀▀╗ █▀█╗ █▀█╗ ▀█▀╗ █╗ █▀▀╗ █▀█╗${N}                   ${M}║${N}"
    echo -e " ${M}║                   ${V}${BOLD}▄▀╔╝ █▀▀╗ █▀▄╝ █ █║  █╔╝ █║ █▀▀╗ █▀▄╝${N}                   ${M}║${N}"
    echo -e " ${M}║                   ${B}${BOLD}▀▀▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝  ▀╝  ▀╝ ▀▀▀╝ ▀ ▀╝${N}                   ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_STATUS_COL}● %-18.18s${N}  ${D}│${N}  ${D}NODE: ${C}%-12.12s${N}  ${D}│${N}  ${D}NETS: ${W}%-17.17s${N}  ${M}║${N}\n" "$SYS_STATUS_TXT" "$SYS_NODE_ID" "$SYS_NET_COUNT"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "ZEROTIER CONTROL PANEL" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install & Join Network" "Setup ZeroTier + Join ID"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "ZeroTier Service & Networks" "Start / Logs / Status / Leave"
    printf " ${C}║${N}  ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Remove ZeroTier" "Purge Package & Data"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit ZeroTier Panel" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}ZEROTIER${N}  ${D}»${N}  ${W}${BOLD}%-56.56s${N}  ${border_col}║${N}\n" "$title"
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

install_zt_pkg() {
    if command -v zerotier-cli >/dev/null 2>&1; then
        return 0
    fi
    bash -o pipefail -c 'curl -fsSL https://install.zerotier.com | bash'
}

ensure_zt_service() {
    systemctl enable --now zerotier-one >/dev/null 2>&1 || return 1
    sleep 1
    systemctl is-active --quiet zerotier-one
}

# ==========================================================
# OPTION [1]: INSTALL & JOIN NETWORK
# ==========================================================
install_and_join_zt() {
    show_sub_header "INSTALL ZEROTIER & JOIN NETWORK" "$G"

    check_root || return 1

    print_section "01" "INSTALLING ZEROTIER ENGINE"
    run_step 1 2 "Downloading & installing ZeroTier" install_zt_pkg || return 1
    run_step 2 2 "Starting zerotier-one service" ensure_zt_service || return 1

    print_section "02" "JOIN ZEROTIER NETWORK"
    echo -e " ${Y}▸${N} ${W}Enter your 16-character ZeroTier Network ID below${N}"
    echo -e " ${D}  (Press Enter without typing to skip joining for now)${N}\n"
    echo -ne " ${M}❯ ${C}NETWORK ID: ${W}"
    read -r raw_id
    printf "${N}"

    local NETWORK_ID
    NETWORK_ID=$(printf '%s' "$raw_id" | tr -d '[:space:]')

    if [[ -z "$NETWORK_ID" ]]; then
        echo -e "\n ${Y}○ No Network ID provided. Skipped joining.${N}"
        return 0
    fi

    echo ""
    run_step 1 1 "Joining network ${NETWORK_ID}" zerotier-cli join "$NETWORK_ID" || return 1

    local node_id
    node_id=$(zerotier-cli info 2>/dev/null | awk '{print $3}')
    [[ -z "$node_id" ]] && node_id="Unknown"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "ZEROTIER NETWORK JOINED" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${G}${BOLD}%-54.54s${N}  ${G}║${N}\n" "Node ID" "${node_id}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "Network ID" "${NETWORK_ID}"
    printf " ${G}║${N}  ${Y}▸${N} ${D}%-12s :${N} ${Y}%-54.54s${N}  ${G}║${N}\n" "Next Step" "Authorize this Node ID in my.zerotier.com (if private)"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: SERVICE & NETWORK CONTROLS
# ==========================================================
manage_zt_service() {
    check_root || return 1

    while true; do
        show_sub_header "ZEROTIER SERVICE & NETWORK CONTROLS" "$Y"
        get_sys_info

        echo -e " ${C}▸${N} ${D}Status :${N} ${SYS_STATUS_COL}● ${SYS_STATUS_TXT}${N}   ${D}│   Node:${N} ${C}${SYS_NODE_ID}${N}   ${D}│   Nets:${N} ${W}${SYS_NET_COUNT}${N}"
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Start ZeroTier${N}             ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Stop ZeroTier${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Restart ZeroTier${N}           ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Live Logs (Ctrl+C exits)${N}"
        echo -e "  ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Status & Network List${N}      ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Leave a Network${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose action ${D}[0-6]${W}: ${C}"
        read -r act
        printf "${N}"

        case "$act" in
            1)
                systemctl start zerotier-one && echo -e "\n ${G}✓ ZeroTier started.${N}" || echo -e "\n ${R}✕ Failed to start ZeroTier.${N}"
                sleep 1
                ;;
            2)
                systemctl stop zerotier-one && echo -e "\n ${Y}✓ ZeroTier stopped.${N}" || echo -e "\n ${R}✕ Failed to stop ZeroTier.${N}"
                sleep 1
                ;;
            3)
                systemctl restart zerotier-one && echo -e "\n ${G}✓ ZeroTier restarted.${N}" || echo -e "\n ${R}✕ Failed to restart ZeroTier.${N}"
                sleep 1
                ;;
            4)
                echo -e "\n ${D}Showing live zerotier-one logs — press Ctrl+C to return...${N}\n"
                ( trap 'exit 0' INT; journalctl -u zerotier-one -n 50 -f )
                ;;
            5)
                echo ""
                echo -e " ${C}▸ Node Info:${N}"
                zerotier-cli info 2>/dev/null | sed "s/^/   /" || echo -e "   ${D}Unavailable${N}"
                echo -e "\n ${C}▸ Joined Networks:${N}"
                zerotier-cli listnetworks 2>/dev/null | sed "s/^/   /" || echo -e "   ${D}Unavailable${N}"
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            6)
                echo ""
                echo -e " ${C}▸ Current Networks:${N}"
                zerotier-cli listnetworks 2>/dev/null | sed "s/^/   /" || true
                echo ""
                echo -ne " ${R}▸ ${W}Enter Network ID to leave: ${C}"
                read -r leave_id
                printf "${N}"
                leave_id=$(printf '%s' "$leave_id" | tr -d '[:space:]')
                if [[ -n "$leave_id" ]]; then
                    if zerotier-cli leave "$leave_id"; then
                        echo -e "\n ${G}✓ Left network ${leave_id}.${N}"
                    else
                        echo -e "\n ${R}✕ Failed to leave network ${leave_id}.${N}"
                    fi
                else
                    echo -e "\n ${D}○ Cancelled.${N}"
                fi
                sleep 1.2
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
# OPTION [3]: REMOVE / UNINSTALL ZEROTIER
# ==========================================================
uninstall_zt() {
    show_sub_header "REMOVE ZEROTIER FROM SYSTEM" "$R"

    check_root || return 1

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops and disables zerotier-one service${N}"
    echo -e " ${W}▸ Removes & purges zerotier-one package${N}"
    echo -e " ${W}▸ Deletes /var/lib/zerotier-one identity & config data${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Removal cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 4 "Stopping & disabling zerotier-one" bash -c 'systemctl stop zerotier-one 2>/dev/null || true; systemctl disable zerotier-one 2>/dev/null || true'
    run_step 2 4 "Purging zerotier-one package" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get remove -y zerotier-one -qq >/dev/null 2>&1 || true; DEBIAN_FRONTEND=noninteractive apt-get purge -y zerotier-one -qq >/dev/null 2>&1 || true'
    run_step 3 4 "Deleting /var/lib/zerotier-one" rm -rf /var/lib/zerotier-one
    run_step 4 4 "Cleaning unused dependencies" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get autoremove -y -qq >/dev/null 2>&1 || true'

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ ZEROTIER REMOVED${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║              ${C}Thank you for using ${W}${BOLD}ZEROTIER ${M}|${W} SPARK TECH | SKA${N}              ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down ZeroTier Panel safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}ZEROTIER${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Opening ZeroTier Installer & Join"
            install_and_join_zt
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
            transition_anim "Opening ZeroTier Service & Networks"
            manage_zt_service
            ;;
        3)
            transition_anim "Opening ZeroTier Uninstaller"
            uninstall_zt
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
