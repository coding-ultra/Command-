#!/usr/bin/env bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_telebit_$$.log"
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
OS_ID="unknown"
SYS_OS_SHORT="Linux"
TELEBIT_BIN=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Locate Telebit binary across common install paths
find_telebit_bin() {
    TELEBIT_BIN=""
    local candidates=(
        "$(command -v telebit 2>/dev/null || true)"
        "$HOME/telebit/bin/telebit"
        "$HOME/telebit/telebit"
        "$HOME/Applications/telebit/bin/telebit"
        "$HOME/.local/bin/telebit"
        "/usr/local/bin/telebit"
    )
    for bin in "${candidates[@]}"; do
        if [[ -n "$bin" && -x "$bin" ]]; then
            TELEBIT_BIN="$bin"
            return 0
        fi
    done
    return 1
}

# Detect Operating System
detect_os() {
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        OS_ID="${ID,,}"
        SYS_OS_SHORT="${NAME:-$ID} ${VERSION_ID:-}"
        SYS_OS_SHORT=$(printf '%s' "$SYS_OS_SHORT" | sed 's/GNU\/Linux //g' | xargs)
    else
        OS_ID="unknown"
        SYS_OS_SHORT="Linux"
    fi
}

# Live System & Telebit Telemetry
get_sys_info() {
    detect_os
    SYS_STATUS_TXT="NOT INSTALLED"
    SYS_STATUS_COL="$D"
    SYS_BIN_LABEL="Missing"

    if find_telebit_bin; then
        SYS_BIN_LABEL="Installed"
        if systemctl is-active --quiet telebit 2>/dev/null || \
           systemctl --user is-active --quiet telebit 2>/dev/null || \
           pgrep -f "telebit" >/dev/null 2>&1; then
            SYS_STATUS_TXT="ACTIVE (RUNNING)"
            SYS_STATUS_COL="$G"
        else
            SYS_STATUS_TXT="INACTIVE (STOPPED)"
            SYS_STATUS_COL="$Y"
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

# Startup Splash Animation (TELEBIT)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                     ${M}${BOLD}▀█▀╗ █▀▀╗ █╗   █▀▀╗ █▀▄╗ █╗ ▀█▀╗${N}                      ${C}║${N}"
        " ${C}║                     ${V}${BOLD} █╔╝ █▀▀╗ █║   █▀▀╗ █▀▄║ █║  █╔╝${N}                      ${C}║${N}"
        " ${C}║                     ${B}${BOLD} ▀╝  ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀╝  ▀╝ ${N}                      ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║     ${M}✦${W}${BOLD}  TELEBIT TUNNEL MANAGER  ${C}|${W}  HTTP & TCP  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}      ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Telebit...${N}" "$p"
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
    echo -e " ${M}║                     ${C}${BOLD}▀█▀╗ █▀▀╗ █╗   █▀▀╗ █▀▄╗ █╗ ▀█▀╗${N}                      ${M}║${N}"
    echo -e " ${M}║                     ${V}${BOLD} █╔╝ █▀▀╗ █║   █▀▀╗ █▀▄║ █║  █╔╝${N}                      ${M}║${N}"
    echo -e " ${M}║                     ${B}${BOLD} ▀╝  ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀╝  ▀╝ ${N}                      ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_STATUS_COL}● %-18.18s${N}  ${D}│${N}  ${D}OS: ${C}%-16.16s${N}  ${D}│${N}  ${D}BIN: ${W}%-16.16s${N}  ${M}║${N}\n" "$SYS_STATUS_TXT" "$SYS_OS_SHORT" "$SYS_BIN_LABEL"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "TELEBIT TUNNEL MANAGER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Install Telebit" "Auto OS Deps + HTTP Tunnel"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Telebit Controls & Ports" "Start / Stop / Port / Logs"
    printf " ${C}║${N}  ${R}${BOLD}[3]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Uninstall Telebit" "Remove Binary & Service"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit Telebit Manager" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}TELEBIT${N}  ${D}»${N}  ${W}${BOLD}%-57.57s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# HELPER FUNCTIONS
# ==========================================================
install_dependencies_pkg() {
    detect_os
    if command -v curl >/dev/null 2>&1; then
        return 0
    fi

    if [[ "$OS_ID" == "ubuntu" || "$OS_ID" == "debian" || "$OS_ID" == "kali" || "$OS_ID" == "linuxmint" ]]; then
        DEBIAN_FRONTEND=noninteractive apt-get update -qq || return 1
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl || return 1
    elif [[ "$OS_ID" == "fedora" || "$OS_ID" == "centos" || "$OS_ID" == "rhel" || "$OS_ID" == "rocky" || "$OS_ID" == "almalinux" ]]; then
        dnf install -y -q curl || yum install -y -q curl || return 1
    else
        command -v curl >/dev/null 2>&1 || return 1
    fi
}

# ==========================================================
# OPTION [1]: INSTALL TELEBIT
# ==========================================================
install_telebit() {
    show_sub_header "INSTALL TELEBIT TUNNEL" "$G"

    print_section "01" "OS DETECTION & DEPENDENCIES"
    echo -e " ${C}▸${N} ${D}Detected OS :${N} ${W}${SYS_OS_SHORT}${N}\n"
    run_step 1 1 "Checking & installing curl" install_dependencies_pkg || return 1

    print_section "02" "OFFICIAL TELEBIT INSTALLER"
    echo -e " ${Y}▸${N} ${W}Running official Telebit installer (follow any on-screen prompts)...${N}\n"
    if ! curl -fsSL https://get.telebit.io/ | bash; then
        echo -e "\n ${R}✕ Telebit installation failed.${N}"
        return 1
    fi

    # Refresh PATH & locate installed binary
    export PATH="$HOME/telebit/bin:$HOME/Applications/telebit/bin:$HOME/.local/bin:/usr/local/bin:$PATH"
    find_telebit_bin || true

    print_section "03" "CONFIGURE HTTP TUNNEL PORT"
    echo -ne " ${Y}▸ ${W}Enter local HTTP port to expose ${D}[Default: 8080, or 'skip']${W}: ${G}"
    read -r http_port
    printf "${N}"
    http_port=${http_port:-8080}

    if [[ "${http_port,,}" != "skip" && -n "$TELEBIT_BIN" ]]; then
        echo ""
        "$TELEBIT_BIN" http "$http_port" || echo -e " ${Y}⚠ Run '${W}telebit http ${http_port}${Y}' manually after setup.${N}"
    fi

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "TELEBIT INSTALLATION COMPLETE" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${W}%-54.54s${N}  ${G}║${N}\n" "Binary" "${TELEBIT_BIN:-telebit}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${G}%-54.54s${N}  ${G}║${N}\n" "HTTP Port" "${http_port}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-12s :${N} ${C}%-54.54s${N}  ${G}║${N}\n" "Check Status" "telebit status"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: TELEBIT SERVICE & PORT CONTROLS
# ==========================================================
manage_telebit() {
    while true; do
        show_sub_header "TELEBIT CONTROLS & PORT FORWARDING" "$Y"
        get_sys_info

        echo -e " ${C}▸${N} ${D}Status :${N} ${SYS_STATUS_COL}● ${SYS_STATUS_TXT}${N}   ${D}│   Binary:${N} ${W}${TELEBIT_BIN:-Not Installed}${N}"
        echo -e " ${D}${LINE}${N}\n"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Start Telebit${N}              ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Stop Telebit${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Restart Telebit${N}            ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Expose HTTP / TCP Port${N}"
        echo -e "  ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Status & Active Tunnels${N}    ${M}${BOLD}[6]${N} ${M}▸${N} ${W}Live Logs (Ctrl+C exits)${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose action ${D}[0-6]${W}: ${C}"
        read -r act
        printf "${N}"

        case "$act" in
            1)
                if systemctl list-unit-files 2>/dev/null | grep -q "^telebit\.service"; then
                    systemctl start telebit && echo -e "\n ${G}✓ Telebit service started.${N}" || echo -e "\n ${R}✕ Failed to start Telebit.${N}"
                elif [[ -n "$TELEBIT_BIN" ]]; then
                    "$TELEBIT_BIN" enable 2>/dev/null || "$TELEBIT_BIN" start 2>/dev/null || true
                    echo -e "\n ${G}✓ Telebit start command executed.${N}"
                else
                    echo -e "\n ${R}✕ Telebit is not installed.${N}"
                fi
                sleep 1
                ;;
            2)
                if systemctl list-unit-files 2>/dev/null | grep -q "^telebit\.service"; then
                    systemctl stop telebit 2>/dev/null || true
                fi
                if [[ -n "$TELEBIT_BIN" ]]; then
                    "$TELEBIT_BIN" disable 2>/dev/null || "$TELEBIT_BIN" stop 2>/dev/null || true
                fi
                pkill -f "telebit" 2>/dev/null || true
                echo -e "\n ${Y}✓ Telebit stopped.${N}"
                sleep 1
                ;;
            3)
                if systemctl list-unit-files 2>/dev/null | grep -q "^telebit\.service"; then
                    systemctl restart telebit && echo -e "\n ${G}✓ Telebit service restarted.${N}" || echo -e "\n ${R}✕ Failed to restart Telebit.${N}"
                elif [[ -n "$TELEBIT_BIN" ]]; then
                    "$TELEBIT_BIN" restart && echo -e "\n ${G}✓ Telebit restarted.${N}" || echo -e "\n ${R}✕ Failed to restart Telebit.${N}"
                else
                    echo -e "\n ${R}✕ Telebit is not installed.${N}"
                fi
                sleep 1
                ;;
            4)
                if [[ -z "$TELEBIT_BIN" ]]; then
                    echo -e "\n ${R}✕ Telebit is not installed.${N}"
                    sleep 1
                    continue
                fi
                echo ""
                echo -ne " ${C}▸ ${W}Protocol ${D}(http / tcp)${W} [http]: ${G}"
                read -r proto
                printf "${N}"
                proto=${proto:-http}
                echo -ne " ${C}▸ ${W}Local port ${D}(e.g. 8080, 25565, or 'none' to disable)${W}: ${G}"
                read -r tport
                printf "${N}"
                if [[ -n "$tport" ]]; then
                    echo ""
                    "$TELEBIT_BIN" "$proto" "$tport" || echo -e "\n ${R}✕ Failed to configure ${proto} ${tport}.${N}"
                else
                    echo -e "\n ${D}○ Cancelled.${N}"
                fi
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            5)
                echo ""
                if [[ -n "$TELEBIT_BIN" ]]; then
                    "$TELEBIT_BIN" status || true
                else
                    echo -e " ${R}✕ Telebit is not installed.${N}"
                fi
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            6)
                echo -e "\n ${D}Showing live Telebit logs — press Ctrl+C to return...${N}\n"
                if systemctl list-unit-files 2>/dev/null | grep -q "^telebit\.service"; then
                    ( trap 'exit 0' INT; journalctl -u telebit -n 50 -f )
                elif systemctl --user list-unit-files 2>/dev/null | grep -q "^telebit\.service"; then
                    ( trap 'exit 0' INT; journalctl --user -u telebit -n 50 -f )
                elif [[ -f "$HOME/.local/share/telebit/var/log/telebit.log" ]]; then
                    ( trap 'exit 0' INT; tail -n 50 -f "$HOME/.local/share/telebit/var/log/telebit.log" )
                else
                    echo -e " ${Y}⚠ No systemd unit or log file found.${N}"
                    sleep 1.2
                fi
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
# OPTION [3]: UNINSTALL TELEBIT
# ==========================================================
uninstall_telebit() {
    show_sub_header "UNINSTALL TELEBIT" "$R"

    if ! find_telebit_bin && [[ ! -d "$HOME/telebit" && ! -d "$HOME/Applications/telebit" && ! -f /etc/systemd/system/telebit.service ]]; then
        echo -e " ${Y}⚠ Telebit installation not found on this system.${N}"
        return 0
    fi

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & disables Telebit tunnel service${N}"
    echo -e " ${W}▸ Removes ~/telebit, ~/Applications/telebit & configs${N}"
    echo -e " ${W}▸ Deletes /etc/systemd/system/telebit.service (if present)${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 3 "Stopping Telebit processes & service" bash -c '
        [ -x "$HOME/telebit/telebit" ] && "$HOME/telebit/telebit" stop >/dev/null 2>&1 || true
        [ -x "$HOME/Applications/telebit/bin/telebit" ] && "$HOME/Applications/telebit/bin/telebit" disable >/dev/null 2>&1 || true
        systemctl stop telebit >/dev/null 2>&1 || true
        systemctl disable telebit >/dev/null 2>&1 || true
        systemctl --user stop telebit >/dev/null 2>&1 || true
        systemctl --user disable telebit >/dev/null 2>&1 || true
        pkill -f "telebit" >/dev/null 2>&1 || true
    '
    run_step 2 3 "Removing Telebit directories & binary" bash -c '
        rm -rf "$HOME/telebit" "$HOME/Applications/telebit" "$HOME/.config/telebit" "$HOME/.local/share/telebit" "$HOME/.local/bin/telebit"
        [ -L /usr/local/bin/telebit ] && rm -f /usr/local/bin/telebit || true
    '
    run_step 3 3 "Cleaning systemd unit files" bash -c '
        rm -f /etc/systemd/system/telebit.service "$HOME/.config/systemd/user/telebit.service"
        systemctl daemon-reload >/dev/null 2>&1 || true
        systemctl --user daemon-reload >/dev/null 2>&1 || true
    '

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ TELEBIT UNINSTALLED${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║              ${C}Thank you for using ${W}${BOLD}TELEBIT ${M}|${W} SPARK TECH | SKA${N}               ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Telebit Manager safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Launch Startup Intro
detect_os
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}TELEBIT${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Opening Telebit Installer"
            install_telebit
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
            transition_anim "Opening Telebit Controls & Ports"
            manage_telebit
            ;;
        3)
            transition_anim "Opening Telebit Uninstaller"
            uninstall_telebit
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
