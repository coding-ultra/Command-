#!/usr/bin/env bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_SCRIPT="/tmp/.spark_tool_module_$$.sh"
TMP_LOG="/tmp/.spark_tool_hub_$$.log"
SSHX_PID=""
SSHX_OUT=""

cleanup() {
    printf "\e[?25h\e[0m"
    if [[ -n "$SSHX_PID" ]] && kill -0 "$SSHX_PID" 2>/dev/null; then
        kill -TERM "$SSHX_PID" 2>/dev/null || true
    fi
    rm -f "$TMP_SCRIPT" "$TMP_LOG" "$SSHX_OUT"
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

# Remote Module URLs (coding-ultra/Command-/tool)
BASE_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/tool"
URL_RDP="${BASE_URL}/Rdp/run.sh"
URL_CLOUDFLARE="${BASE_URL}/cloudflare/cloudflare.sh"
URL_FIREWALL="${BASE_URL}/firewall/firewall.sh"
URL_ROOT="${BASE_URL}/root/root.sh"
URL_TAILSCALE="${BASE_URL}/tailscale/tailscale.sh"
URL_TELEBIT="${BASE_URL}/telebit/telebit.sh"
URL_ZEROTIER="${BASE_URL}/zerotier/zerotier.sh"

# Cached Header Telemetry
HEADER_IP=""
HEADER_OS=""
HEADER_HOST=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Strip non-ASCII chars so printf column widths never break box borders
ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Dependency Check (curl)
check_deps() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ Installing curl...${N}"
        if command -v apt-get >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl
        elif command -v dnf >/dev/null 2>&1; then
            dnf install -y -q curl
        elif command -v yum >/dev/null 2>&1; then
            yum install -y -q curl
        else
            echo -e " ${R}✕ curl is required. Please install curl manually.${N}\n"
            exit 1
        fi
    fi
}

# Quick Header Info (Cached)
init_header_info() {
    HEADER_HOST=$(ascii_clean "$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo 'server')")
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        HEADER_OS=$(ascii_clean "$(printf '%s' "${NAME:-Linux} ${VERSION_ID:-}" | sed 's/GNU\/Linux //g' | xargs)")
    else
        HEADER_OS="Linux"
    fi
    HEADER_IP=$(curl -4 -fsS --max-time 2 https://api.ipify.org 2>/dev/null || \
                curl -6 -fsS --max-time 2 https://api6.ipify.org 2>/dev/null || \
                hostname -I 2>/dev/null | awk '{print $1}')
    HEADER_IP=$(ascii_clean "${HEADER_IP:-Offline}")
}

# Pure Bash/Grep JSON String Extractor (No jq required)
json_val() {
    local json="$1"
    local key="$2"
    printf '%s' "$json" | grep -oE "\"${key}\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" | head -n 1 | sed -E 's/^"[^"]*"[[:space:]]*:[[:space:]]*"(.*)"$/\1/'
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
        tail -n 6 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        return "$rc"
    fi
}

# Startup Splash Animation (TOOL HUB)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                   ${M}${BOLD}▀█▀╗ █▀█╗ █▀█╗ █╗  ${N}   ${W}${BOLD}█ █╗ █ █╗ █▀▄╗${N}                    ${C}║${N}"
        " ${C}║                   ${V}${BOLD} █╔╝ █ █║ █ █║ █║  ${N}   ${C}${BOLD}█▀█║ █ █║ █▀▄║${N}                    ${C}║${N}"
        " ${C}║                   ${B}${BOLD} ▀╝  ▀▀▀╝ ▀▀▀╝ ▀▀▀╝${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}                    ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║      ${M}✦${W}${BOLD}  ALL-IN-ONE VPS TOOLKIT  ${C}|${W}  9 MODULES  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}      ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Tool Hub...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!   ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live Telemetry (Exact 75-char inner width)
show_header() {
    clear
    local ram_used
    ram_used=$(ascii_clean "$(free -h 2>/dev/null | awk '/^Mem:/ {print $3 "/" $2}')")
    [[ -z "$ram_used" ]] && ram_used="N/A"

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║                   ${C}${BOLD}▀█▀╗ █▀█╗ █▀█╗ █╗  ${N}   ${W}${BOLD}█ █╗ █ █╗ █▀▄╗${N}                    ${M}║${N}"
    echo -e " ${M}║                   ${V}${BOLD} █╔╝ █ █║ █ █║ █║  ${N}   ${C}${BOLD}█▀█║ █ █║ █▀▄║${N}                    ${M}║${N}"
    echo -e " ${M}║                   ${B}${BOLD} ▀╝  ▀▀▀╝ ▀▀▀╝ ▀▀▀╝${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝${N}                    ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}●${N} ${D}OS: ${W}%-18.18s${N} ${D}│${N} ${D}IP: ${C}%-16.16s${N} ${D}│${N} ${D}RAM: ${Y}%-16.16s${N}  ${M}║${N}\n" "$HEADER_OS" "$HEADER_IP" "$ram_used"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Hub Menu (Exact 75-char inner width)
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "SPARK TECH | SKA - MAIN TOOL HUB" "[ 9 TOOLS READY ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "RDP Hub (noVNC & Only-RDP)" "XFCE + xRDP + VNC Suite"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Cloudflare Tunnel Manager" "Systemd & Screen (HTTP2)"
    printf " ${C}║${N}  ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Ultimate Firewall Suite" "UFW / IPTables / Fail2ban"
    printf " ${C}║${N}  ${M}${BOLD}[4]${N}  ${M}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "SSH Root Access Manager" "Root Auth / Pass / Lockdown"
    printf " ${C}║${N}  ${C}${BOLD}[5]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Tailscale VPN Manager" "Auto Userspace Fix + SSH"
    printf " ${C}║${N}  ${B}${BOLD}[6]${N}  ${B}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Telebit Tunnel Manager" "HTTP & TCP Port Tunneling"
    printf " ${C}║${N}  ${V}${BOLD}[7]${N}  ${V}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "ZeroTier Control Panel" "Private Mesh VPN Manager"
    printf " ${C}║${N}  ${G}${BOLD}[8]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "SSHX Web Terminal" "Instant Browser Terminal"
    printf " ${C}║${N}  ${C}${BOLD}[9]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "VPS Information & GeoIP" "IPv4, IPv6, Location & Specs"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Exit Tool Hub" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header (Exact 75-char inner width, ASCII-safe)
show_sub_header() {
    local title
    title=$(ascii_clean "$1")
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}TOOL HUB${N}  ${D}»${N}  ${W}${BOLD}%-56.56s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# Fetch, Sanitize, Syntax-Check & Launch Remote Module
launch_module() {
    local name="$1"
    local url="$2"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')

    echo ""
    printf "\e[?25l"
    rm -f "$TMP_SCRIPT" "$TMP_LOG"

    curl -fsSL "${url}?t=$(date +%s)" -o "$TMP_SCRIPT" 2>"$TMP_LOG" &
    local pid=$!
    local idx=0
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${frames[$idx]} ${C}Fetching latest ${W}${BOLD}%s${N}${C}...${N}" "$name"
        idx=$(( (idx + 1) % ${#frames[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -ne 0 || ! -s "$TMP_SCRIPT" ]]; then
        printf "\r ${R}✕ Failed to fetch ${W}%s${R}!%-25s${N}\n" "$name" ""
        [[ -s "$TMP_LOG" ]] && echo -e " ${D}  $(tail -n 1 "$TMP_LOG")${N}"
        echo ""
        read -rp " Press Enter to return to Tool Hub..."
        return 1
    fi

    # Strip Windows CRLF if present & verify bash syntax
    sed -i 's/\r$//' "$TMP_SCRIPT"
    if ! bash -n "$TMP_SCRIPT" 2>"$TMP_LOG"; then
        printf "\r ${R}✕ Syntax check failed for ${W}%s${R}!%-20s${N}\n" "$name" ""
        tail -n 5 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        read -rp " Press Enter to return to Tool Hub..."
        return 1
    fi

    printf "\r ${G}✓ ${W}${BOLD}%s${N} ${G}verified - Launching...%-18s${N}\n" "$name" ""
    sleep 0.3

    chmod +x "$TMP_SCRIPT"
    bash "$TMP_SCRIPT"
    rm -f "$TMP_SCRIPT"
}

# ==========================================================
# OPTION [8]: SSHX COLLABORATIVE WEB TERMINAL (CLEAN UI + SAFE CTRL+C)
# ==========================================================
install_sshx_silent() {
    export PATH="/usr/local/bin:$HOME/.local/bin:$PATH"
    command -v sshx >/dev/null 2>&1 && return 0

    local tmp_dir="/tmp/.spark_sshx_dl_$$"
    mkdir -p "$tmp_dir"
    (
        cd "$tmp_dir" || exit 1
        curl -sSf https://sshx.io/get | sh
    )
    local rc=$?

    if [[ -x "${tmp_dir}/sshx" ]]; then
        if [[ "$EUID" -eq 0 ]]; then
            mv -f "${tmp_dir}/sshx" /usr/local/bin/sshx
            chmod +x /usr/local/bin/sshx
        else
            mkdir -p "$HOME/.local/bin"
            mv -f "${tmp_dir}/sshx" "$HOME/.local/bin/sshx"
            chmod +x "$HOME/.local/bin/sshx"
        fi
    fi
    rm -rf "$tmp_dir"

    export PATH="/usr/local/bin:$HOME/.local/bin:$PATH"
    command -v sshx >/dev/null 2>&1 || return "$rc"
}

run_sshx() {
    show_sub_header "SSHX - INSTANT COLLABORATIVE WEB TERMINAL" "$G"

    local cur_user cur_shell
    cur_user=$(ascii_clean "$(whoami 2>/dev/null || echo 'root')")
    cur_shell=$(ascii_clean "${SHELL:-/bin/bash}")

    # Clean Session Info Card (Exact 75-char inner width)
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${G}║${N}\n" "SSHX TERMINAL SESSION" "[ SPARK TECH | SKA ]"
    echo -e " ${G}╠${HR}╣${N}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${G}${BOLD}%-52.52s${N}  ${G}║${N}\n" "Username" "${cur_user}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${G}║${N}\n" "Host / Shell" "${HEADER_HOST} (${cur_shell})"
    printf " ${G}║${N}  ${Y}▸${N} ${D}%-14.14s :${N} ${Y}%-52.52s${N}  ${G}║${N}\n" "Controls" "Press [Ctrl+C] or [Q] to stop & return to Hub"
    echo -e " ${G}╚${HR}╝${N}\n"

    # Override global INT trap so Ctrl+C stops SSHX cleanly instead of exiting Tool Hub
    local sshx_stopped=0
    trap 'sshx_stopped=1' INT

    # Step 1: Silent binary setup with Neon Cyber animation
    run_step 1 2 "Preparing sshx binary (${cur_user})" install_sshx_silent || {
        trap 'cleanup; echo ""; exit 0' INT TERM
        echo ""
        read -rp " Press Enter to return to Tool Hub..."
        return 1
    }

    if [[ "$sshx_stopped" -eq 1 ]]; then
        trap 'cleanup; echo ""; exit 0' INT TERM
        echo -e "\n ${Y}○ Cancelled. Returning to Tool Hub...${N}"
        sleep 0.6
        return 0
    fi

    # Step 2: Launch sshx silently in background & capture live link
    export PATH="/usr/local/bin:$HOME/.local/bin:$PATH"
    SSHX_OUT="/tmp/.spark_sshx_out_$$.log"
    : > "$SSHX_OUT"
    sshx </dev/null >"$SSHX_OUT" 2>&1 &
    SSHX_PID=$!

    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local fbar="████████████████████████"
    local idx=0
    local waited=0
    local sshx_url=""
    local sshx_ver=""
    local clean_out=""

    printf "\e[?25l"
    while kill -0 "$SSHX_PID" 2>/dev/null && [[ "$sshx_stopped" -eq 0 ]] && [[ $waited -lt 200 ]]; do
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${C}] ${Y}100%% ${D}│ ${W}%-36s${N}" "Generating secure SSHX link..."
        clean_out=$(sed -r 's/\x1b\[[0-9;]*[a-zA-Z]//g' "$SSHX_OUT" 2>/dev/null | tr -d '\r')
        sshx_url=$(printf '%s\n' "$clean_out" | grep -oE 'https://sshx\.io/s/[A-Za-z0-9#_=./-]+' | head -n 1)
        if [[ -n "$sshx_url" ]]; then
            sshx_ver=$(printf '%s\n' "$clean_out" | grep -oE 'sshx v[0-9]+\.[0-9]+\.[0-9]+' | head -n 1)
            break
        fi
        idx=$(( (idx + 1) % ${#spin[@]} ))
        waited=$((waited + 1))
        sleep 0.1
    done
    printf "\e[?25h"

    if [[ "$sshx_stopped" -eq 1 ]]; then
        kill -TERM "$SSHX_PID" 2>/dev/null || true
        wait "$SSHX_PID" 2>/dev/null || true
        rm -f "$SSHX_OUT"
        SSHX_PID=""
        SSHX_OUT=""
        trap 'cleanup; echo ""; exit 0' INT TERM
        printf "\r\e[K ${Y}○ SSHX cancelled. Returning to Tool Hub...${N}\n"
        sleep 0.6
        return 0
    fi

    if [[ -z "$sshx_url" ]]; then
        printf "\r ${R}✕ ${C}[${R}${fbar}${C}] ${R}100%% ${D}│ ${R}%-36s${N}\n" "Failed to generate SSHX link"
        if [[ -s "$SSHX_OUT" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 6 "$SSHX_OUT" | sed "s/^/   /"
        fi
        kill -TERM "$SSHX_PID" 2>/dev/null || true
        wait "$SSHX_PID" 2>/dev/null || true
        rm -f "$SSHX_OUT"
        SSHX_PID=""
        SSHX_OUT=""
        trap 'cleanup; echo ""; exit 0' INT TERM
        echo ""
        read -rp " Press Enter to return to Tool Hub..."
        return 1
    fi

    printf "\r ${G}✓ ${C}[${G}${fbar}${C}] ${G}100%% ${D}│ ${W}%-36s${N}\n\n" "Secure SSHX link ready"

    sshx_url=$(ascii_clean "$sshx_url")
    sshx_ver=$(ascii_clean "${sshx_ver:-sshx}")

    # Display Neon Cyber SSHX Live Link Card (Exact 75-char inner width)
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${G}${BOLD}✓  %-45.45s${N}${M}${BOLD}%23.23s${N}  ${C}║${N}\n" "SSHX LIVE SESSION ACTIVE" "SPARK TECH | SKA"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}▸${N} ${D}%-14.14s :${N} ${G}${BOLD}● %-50.50s${N}  ${C}║${N}\n" "Status" "ONLINE & READY (${sshx_ver})"
    printf " ${C}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}${BOLD}%-52.52s${N}  ${C}║${N}\n" "Browser Link" "${sshx_url}"
    printf " ${C}║${N}  ${B}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${C}║${N}\n" "Active Shell" "${cur_user}@${HEADER_HOST} (${cur_shell})"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    printf " ${C}║${N}  ${Y}▸${N} ${D}%-69.69s${N}  ${C}║${N}\n" "Open link in browser | Press [Ctrl+C] or [Q] to stop & return to Hub"
    echo -e " ${C}╚${HR}╝${N}\n"

    # Wait smoothly while SSHX stays live (Ctrl+C or Q stops SSHX & returns to Hub)
    local p_idx=0
    local key=""
    printf "\e[?25l"
    while kill -0 "$SSHX_PID" 2>/dev/null && [[ "$sshx_stopped" -eq 0 ]]; do
        printf "\r ${G}${spin[$p_idx]} ${W}SSHX Tunnel Running ${D}│ ${Y}Press [Ctrl+C] or [Q] to stop & return...${N}"
        p_idx=$(( (p_idx + 1) % ${#spin[@]} ))
        if read -rsn1 -t 0.25 key 2>/dev/null; then
            if [[ "$key" == "q" || "$key" == "Q" ]]; then
                sshx_stopped=1
                break
            fi
        fi
    done
    printf "\e[?25h"

    # Stop SSHX daemon cleanly
    if [[ -n "$SSHX_PID" ]] && kill -0 "$SSHX_PID" 2>/dev/null; then
        kill -TERM "$SSHX_PID" 2>/dev/null || true
        sleep 0.2
        kill -KILL "$SSHX_PID" 2>/dev/null || true
    fi
    wait "$SSHX_PID" 2>/dev/null || true
    rm -f "$SSHX_OUT"
    SSHX_PID=""
    SSHX_OUT=""

    # Restore global INT/TERM trap for Main Tool Hub
    trap 'cleanup; echo ""; exit 0' INT TERM

    printf "\r\e[K ${G}✓ ${W}SSHX session stopped safely ${D}│ ${C}Returning to Tool Hub...${N}\n"
    sleep 0.8
}

# ==========================================================
# OPTION [9]: VPS INFORMATION & GEOIP LOCATOR
# ==========================================================
show_vps_info() {
    show_sub_header "VPS INFORMATION, NETWORK & GEOIP LOCATION" "$C"

    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    printf "\e[?25l"
    printf " ${M}${frames[0]} ${C}Gathering IPv4, IPv6, GeoIP location & hardware specs...${N}"

    # 1. Public IPv4, IPv6 & Private IP
    local ipv4 ipv6 local_ip
    ipv4=$(curl -4 -fsS --max-time 4 https://api.ipify.org 2>/dev/null || \
           curl -4 -fsS --max-time 4 https://ipv4.icanhazip.com 2>/dev/null | tr -d '[:space:]')
    ipv4=$(ascii_clean "${ipv4:-Not Available (IPv6-Only / Offline)}")

    ipv6=$(curl -6 -fsS --max-time 4 https://api6.ipify.org 2>/dev/null || \
           curl -6 -fsS --max-time 4 https://ipv6.icanhazip.com 2>/dev/null | tr -d '[:space:]')
    ipv6=$(ascii_clean "${ipv6:-Not Available}")

    local_ip=$(ascii_clean "$(hostname -I 2>/dev/null | awk '{print $1}')")
    [[ -z "$local_ip" ]] && local_ip="N/A"

    # 2. GeoIP Lookup (ip-api.com -> fallback ipinfo.io)
    local geo_json=""
    local country="" country_code="" region="" city="" isp="" org="" asn="" tz=""

    geo_json=$(curl -fsS --max-time 4 "http://ip-api.com/json/?fields=status,country,countryCode,regionName,city,isp,org,as,timezone" 2>/dev/null || true)
    if [[ "$(json_val "$geo_json" "status")" == "success" ]]; then
        country=$(json_val "$geo_json" "country")
        country_code=$(json_val "$geo_json" "countryCode")
        region=$(json_val "$geo_json" "regionName")
        city=$(json_val "$geo_json" "city")
        isp=$(json_val "$geo_json" "isp")
        org=$(json_val "$geo_json" "org")
        asn=$(json_val "$geo_json" "as")
        tz=$(json_val "$geo_json" "timezone")
    else
        geo_json=$(curl -fsS --max-time 4 "https://ipinfo.io/json" 2>/dev/null || true)
        if [[ -n "$geo_json" ]]; then
            country=$(json_val "$geo_json" "country")
            region=$(json_val "$geo_json" "region")
            city=$(json_val "$geo_json" "city")
            org=$(json_val "$geo_json" "org")
            isp="$org"
            asn=$(awk '{print $1}' <<< "$org")
            tz=$(json_val "$geo_json" "timezone")
        fi
    fi

    local location_str=""
    [[ -n "$city" ]] && location_str+="${city}"
    [[ -n "$region" ]] && location_str+="${location_str:+, }${region}"
    [[ -n "$country" ]] && location_str+="${location_str:+, }${country}"
    [[ -n "$country_code" ]] && location_str+=" (${country_code})"
    location_str=$(ascii_clean "${location_str:-Unavailable}")

    isp=$(ascii_clean "${isp:-Unavailable}")
    org=$(ascii_clean "${org:-$isp}")
    asn=$(ascii_clean "${asn:-Unavailable}")
    tz=$(ascii_clean "${tz:-$(timedatectl show -p Timezone --value 2>/dev/null || date +%Z)}")

    # 3. Hardware & OS Details (all ASCII-cleaned for exact border alignment)
    local os_pretty kernel arch virt cpu_model cpu_cores ram_info swap_info disk_info up_str load_str
    os_pretty=$(ascii_clean "$(awk -F= '/^PRETTY_NAME=/ {gsub(/"/,"",$2); print $2}' /etc/os-release 2>/dev/null)")
    [[ -z "$os_pretty" ]] && os_pretty="Linux"
    kernel=$(ascii_clean "$(uname -r 2>/dev/null || echo 'N/A')")
    arch=$(ascii_clean "$(uname -m 2>/dev/null || echo 'N/A')")
    virt=$(ascii_clean "$(systemd-detect-virt 2>/dev/null || echo 'Unknown')")
    [[ "$virt" == "none" ]] && virt="Dedicated / Bare Metal"

    cpu_model=$(awk -F: '/model name/ {print $2; exit}' /proc/cpuinfo 2>/dev/null | xargs)
    [[ -z "$cpu_model" ]] && cpu_model=$(lscpu 2>/dev/null | awk -F: '/Model name/ {print $2; exit}' | xargs)
    cpu_model=$(ascii_clean "${cpu_model:-Unknown CPU}")
    cpu_cores=$(ascii_clean "$(nproc 2>/dev/null || echo '?')")

    ram_info=$(ascii_clean "$(free -h 2>/dev/null | awk '/^Mem:/ {print $3 " / " $2 " (Free: " $4 ")"}')")
    [[ -z "$ram_info" ]] && ram_info="N/A"
    swap_info=$(ascii_clean "$(free -h 2>/dev/null | awk '/^Swap:/ {print $3 " / " $2}')")
    [[ -z "$swap_info" ]] && swap_info="N/A"
    disk_info=$(ascii_clean "$(df -h / 2>/dev/null | awk 'NR==2 {print $3 " / " $2 " (" $5 " used)"}')")
    [[ -z "$disk_info" ]] && disk_info="N/A"
    up_str=$(ascii_clean "$(uptime -p 2>/dev/null | sed 's/^up //' || uptime | awk '{print $3,$4}' | sed 's/,//')")
    load_str=$(ascii_clean "$(uptime | awk -F'load average:' '{print $2}' | xargs)")
    [[ -z "$load_str" ]] && load_str="N/A"

    printf "\r\e[K\e[?25h"

    # Display Network & GeoIP Card (Exact 75-char inner width)
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "NETWORK & VPS LOCATION (GEOIP)" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    printf " ${C}║${N}  ${G}▸${N} ${D}%-14.14s :${N} ${G}${BOLD}%-52.52s${N}  ${C}║${N}\n" "Public IPv4" "${ipv4}"
    printf " ${C}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}%-52.52s${N}  ${C}║${N}\n" "Public IPv6" "${ipv6}"
    printf " ${C}║${N}  ${B}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${C}║${N}\n" "Private IP" "${local_ip}"
    printf " ${C}║${N}  ${Y}▸${N} ${D}%-14.14s :${N} ${Y}${BOLD}%-52.52s${N}  ${C}║${N}\n" "Location" "${location_str}"
    printf " ${C}║${N}  ${V}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${C}║${N}\n" "ISP / Host" "${isp}"
    printf " ${C}║${N}  ${V}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${C}║${N}\n" "Organization" "${org}"
    printf " ${C}║${N}  ${M}▸${N} ${D}%-14.14s :${N} ${C}%-52.52s${N}  ${C}║${N}\n" "ASN" "${asn}"
    printf " ${C}║${N}  ${B}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${C}║${N}\n" "Timezone" "${tz}"
    echo -e " ${C}╚${HR}╝${N}\n"

    # Display Hardware & OS Card (Exact 75-char inner width)
    echo -e " ${M}╔${HR}╗${N}"
    printf " ${M}║${N}  ${C}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${M}║${N}\n" "SYSTEM & HARDWARE SPECIFICATIONS" "[ LIVE TELEMETRY ]"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${M}║${N}\n" "Hostname" "${HEADER_HOST}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${M}║${N}\n" "OS" "${os_pretty}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${M}║${N}\n" "Kernel / Arch" "${kernel} (${arch})"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${Y}%-52.52s${N}  ${M}║${N}\n" "Virtualization" "${virt}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${M}║${N}\n" "CPU" "${cpu_model} (${cpu_cores} vCPU)"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${G}%-52.52s${N}  ${M}║${N}\n" "Memory (RAM)" "${ram_info}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${M}║${N}\n" "Swap" "${swap_info}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}%-52.52s${N}  ${M}║${N}\n" "Disk (Root /)" "${disk_info}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${M}║${N}\n" "Uptime" "${up_str}"
    printf " ${M}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${Y}%-52.52s${N}  ${M}║${N}\n" "Load Average" "${load_str}"
    echo -e " ${M}╚${HR}╝${N}\n"

    read -rp " Press Enter to return to Tool Hub..."
}

# Exit Animation (Exact 75-char inner width)
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║              ${C}Thank you for using ${W}${BOLD}TOOL HUB ${M}|${W} SPARK TECH | SKA${N}              ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down SPARK TECH | SKA Tool Hub safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Initialize
check_deps
init_header_info
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}TOOL HUB${N}${C}]═[${D}SELECT 0-9${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1) launch_module "RDP Hub (noVNC & Only-RDP)" "$URL_RDP" ;;
        2) launch_module "Cloudflare Tunnel Manager"  "$URL_CLOUDFLARE" ;;
        3) launch_module "Ultimate Firewall Suite"    "$URL_FIREWALL" ;;
        4) launch_module "SSH Root Access Manager"    "$URL_ROOT" ;;
        5) launch_module "Tailscale VPN Manager"      "$URL_TAILSCALE" ;;
        6) launch_module "Telebit Tunnel Manager"     "$URL_TELEBIT" ;;
        7) launch_module "ZeroTier Control Panel"     "$URL_ZEROTIER" ;;
        8) run_sshx ;;
        9) show_vps_info ;;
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
