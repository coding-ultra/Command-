#!/bin/bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_mythical_hub_$$.log"
CURRENT_TMP_SCRIPT=""
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
    [[ -n "$CURRENT_TMP_SCRIPT" ]] && rm -f "$CURRENT_TMP_SCRIPT"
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

# Remote Script URLs (coding-ultra/Command-)
BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/dash/Mythicaldash"
V3_URL="${BASE_URL}/mythicaldashv3"
V4_URL="${BASE_URL}/mythicaldashv4"

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Live System Telemetry
get_sys_info() {
    SYS_HOST=$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo "server")
    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {print $3"/"$2}')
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
    printf "\r ${G}✓ ${W}${BOLD}%-50s${N}\n" "$label — Ready"
    sleep 0.15
    printf "\e[?25h"
}

# Startup Splash Animation (MYTHICAL DASH HUB)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║        ${M}${BOLD}█▄ ▄█╗ █ █╗ ▀█▀╗ █ █╗ █╗ █▀▀╗ ▄▀█╗ █╗  ${N}  ${W}${BOLD}█▀▄╗ ▄▀█╗ █▀▀╗ █ █╗${N}       ${C}║${N}"
        " ${C}║        ${V}${BOLD}█ ▀ █║ ▀█╔╝  █╔╝ █▀█║ █║ █╔═╝ █▀█║ █║  ${N}  ${C}${BOLD}█ █║ █▀█║ ▀▀█║ █▀█║${N}       ${C}║${N}"
        " ${C}║        ${B}${BOLD}▀   ▀╝  ▀╝   ▀╝  ▀ ▀╝ ▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝${N}  ${D}${BOLD}▀▀╝  ▀ ▀╝ ▀▀▀╝ ▀ ▀╝${N}       ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║          ${M}✦${W}${BOLD}  DASHBOARD HUB  ${C}|${W}  V3 & V4  ${C}|${W}  BY SPARK TECH | SKA  ${M}✦${N}          ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Hub...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA! ${N}\n" "$(printf '█%.0s' {1..42})"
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
    echo -e " ${M}║        ${C}${BOLD}█▄ ▄█╗ █ █╗ ▀█▀╗ █ █╗ █╗ █▀▀╗ ▄▀█╗ █╗  ${N}  ${W}${BOLD}█▀▄╗ ▄▀█╗ █▀▀╗ █ █╗${N}       ${M}║${N}"
    echo -e " ${M}║        ${V}${BOLD}█ ▀ █║ ▀█╔╝  █╔╝ █▀█║ █║ █╔═╝ █▀█║ █║  ${N}  ${C}${BOLD}█ █║ █▀█║ ▀▀█║ █▀█║${N}       ${M}║${N}"
    echo -e " ${M}║        ${B}${BOLD}▀   ▀╝  ▀╝   ▀╝  ▀ ▀╝ ▀╝ ▀▀▀╝ ▀ ▀╝ ▀▀▀╝${N}  ${D}${BOLD}▀▀╝  ▀ ▀╝ ▀▀▀╝ ▀ ▀╝${N}       ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}● ONLINE${N}   ${D}│${N}   ${D}HOST: ${W}%-18.18s${N}   ${D}│${N}   ${D}RAM: ${C}%-20.20s${N}  ${M}║${N}\n" "$SYS_HOST" "$SYS_RAM"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "MYTHICAL DASH HUB (V3 & V4)" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "MythicalDash v3" "Install / Update / Remove"
    printf " ${C}║${N}  ${V}${BOLD}[2]${N}  ${V}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "MythicalDash v4 (Remastered)" "Install / Uninstall"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit Dashboard Hub" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Fetch, sanitize, syntax-check & launch selected manager
launch_module() {
    local name="$1"
    local url="$2"
    local cache_url="${url}?_=$(date +%s)"
    local tmp_script=""

    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${R}✕ 'curl' is not installed on this server.${N}"
        echo -e " ${D}  Install it first: apt-get update && apt-get install -y curl${N}\n"
        return 1
    fi

    tmp_script=$(mktemp /tmp/.spark_dash_XXXXXX.sh) || {
        echo -e "\n ${R}✕ Failed to create temporary script file.${N}\n"
        return 1
    }
    CURRENT_TMP_SCRIPT="$tmp_script"

    printf "\e[?25l"
    echo ""
    curl -fsSL "$cache_url" -o "$tmp_script" 2>"$TMP_LOG" &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0

    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$idx]} ${C}Fetching latest %-38s${N}" "${name}..."
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -ne 0 || ! -s "$tmp_script" ]]; then
        printf "\r ${R}✕ Failed to download %-36s${N}\n" "${name}"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        fi
        rm -f "$tmp_script"
        CURRENT_TMP_SCRIPT=""
        echo ""
        return 1
    fi

    # Strip Windows CRLF and guard against copy-paste corruption
    sed -i 's/\r$//; s/\\vert{}\\vert{}/||/g; s/\\vert{}/|/g; s/\\%/%/g' "$tmp_script"

    # Syntax check before launching
    if ! bash -n "$tmp_script" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax error detected in %-30s${N}\n" "${name}"
        echo -e "\n ${R}▸ Error Details:${N}"
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        rm -f "$tmp_script"
        CURRENT_TMP_SCRIPT=""
        echo ""
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%-50s${N}\n" "${name} — Starting"
    sleep 0.25

    chmod +x "$tmp_script"
    bash "$tmp_script"
    local exit_code=$?

    rm -f "$tmp_script"
    CURRENT_TMP_SCRIPT=""
    return "$exit_code"
}

# Exit Animation (Same Style as Wings Panel)
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║         ${C}Thank you for using ${W}${BOLD}MYTHICAL DASH HUB ${M}|${W} SPARK TECH | SKA${N}          ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Dashboard Hub safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}MYTHICAL DASH HUB${N}${C}]═[${D}SELECT 0-2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case $option in
        1)
            transition_anim "Loading MythicalDash v3 Manager"
            if ! launch_module "MythicalDash v3" "$V3_URL"; then
                read -rp " Press Enter to return to menu..."
            fi
            ;;
        2)
            transition_anim "Loading MythicalDash v4 Manager"
            if ! launch_module "MythicalDash v4" "$V4_URL"; then
                read -rp " Press Enter to return to menu..."
            fi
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
