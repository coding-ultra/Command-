#!/usr/bin/env bash
# ==============================================================================
#  DPANEL MANAGER
#  Main Credit (Panel Author) : NOVA STUDIO
#  Installer & UI Launcher    : SPARK TECH | SKA
# ==============================================================================

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_dpanel_$$.log"
START_DIR="$(pwd)"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Neon Cyber Color Palette (NOVA STUDIO | SPARK TECH | SKA)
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

# Repository Settings
REPO="https://github.com/nobita329/dpanel.git"
DIR="dpanel"

# Cached Telemetry
SYS_HOST=""
SYS_RAM=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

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
        printf "\r ${M}${frames[$idx]} ${C}%-52s${N}" "$label..."
        sleep 0.045
    done
    printf "\r ${G}✓ ${W}${BOLD}%-52s${N}\n" "$label - Ready"
    sleep 0.2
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

print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        printf " ${R}║${N}  ${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}%-51.51s${N}  ${R}║${N}\n" "This script must be run as root (sudo bash $0)"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

# Startup Splash Animation (DPANEL Logo Banner — Exact 75-char inner width)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                      ${M}${BOLD}█▀▄╗${N} ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}                       ${C}║${N}"
        " ${C}║                      ${V}${BOLD}█ █║${N} ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀║ █║  ${N}                       ${C}║${N}"
        " ${C}║                      ${B}${BOLD}▀▀╝ ${N} ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}                       ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║       ${M}✦${W}${BOLD}  DPANEL BY NOVA STUDIO  ${C}|${W}  INSTALLER BY SPARK TECH | SKA  ${M}✦${N}       ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading DPanel (NOVA STUDIO)...${N}" "$p"
        sleep 0.028
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}NOVA STUDIO | SPARK TECH | SKA!${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.35
    printf "\e[?25h"
}

# Main Header Banner + Live Telemetry + Credits (Exact 75-char inner width)
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║                      ${C}${BOLD}█▀▄╗${N} ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}                       ${M}║${N}"
    echo -e " ${M}║                      ${V}${BOLD}█ █║${N} ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀║ █║  ${N}                       ${M}║${N}"
    echo -e " ${M}║                      ${B}${BOLD}▀▀╝ ${N} ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}                       ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}● ONLINE${N}   ${D}│${N}   ${D}HOST: ${W}%-18.18s${N}   ${D}│${N}   ${D}RAM: ${C}%-20.20s${N}  ${M}║${N}\n" "$SYS_HOST" "$SYS_RAM"
    echo -e " ${M}║  ${Y}★ ${D}MAIN CREDIT: ${Y}${BOLD}NOVA STUDIO${N}         ${D}│${N}         ${D}LAUNCHER: ${C}${BOLD}SPARK TECH | SKA${N}  ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu (Exact 75-char inner width)
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "DPANEL MANAGER" "[ BY NOVA STUDIO ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Install DPanel" "Run DPanel Setup"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Update DPanel" "Pull & Update Panel"
    printf " ${C}║${N}  ${G}${BOLD}[3]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Start DPanel" "Start Service"
    printf " ${C}║${N}  ${R}${BOLD}[4]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Stop DPanel" "Stop Service"
    printf " ${C}║${N}  ${C}${BOLD}[5]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Restart DPanel" "Restart Service"
    printf " ${C}║${N}  ${B}${BOLD}[6]${N}  ${B}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Check Status" "Service Health Info"
    printf " ${C}║${N}  ${V}${BOLD}[7]${N}  ${V}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "View Logs" "Live Logs (Ctrl+C returns)"
    printf " ${C}║${N}  ${M}${BOLD}[8]${N}  ${M}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Reset Admin" "Reset Admin Credentials"
    printf " ${C}║${N}  ${R}${BOLD}[9]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Uninstall DPanel" "Remove Panel Installation"
    printf " ${C}║${N}  ${Y}${BOLD}[C]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Credits & Project Info" "NOVA STUDIO & SPARK TECH"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Exit DPanel Manager" "Close Session"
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
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}DPANEL${N}  ${D}»${N}  ${W}${BOLD}%-58.58s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# REPOSITORY SETUP HELPERS
# ==========================================================
ensure_git() {
    command -v git >/dev/null 2>&1 && return 0
    if command -v apt-get >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get update -y -q && DEBIAN_FRONTEND=noninteractive apt-get install -y -q git
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q git
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q git
    else
        echo "Package manager not supported. Please install git manually." >&2
        return 1
    fi
}

prepare_dpanel_repo() {
    cd "$START_DIR" || return 1
    if [[ -d "${DIR}/.git" ]]; then
        cd "$DIR" || return 1
        git reset --hard HEAD >/dev/null 2>&1 || true
        git pull origin main --quiet || git pull --quiet || return 1
    else
        if [[ -d "$DIR" && ! -d "${DIR}/.git" ]]; then
            rm -rf "$DIR"
        fi
        git clone --quiet "$REPO" "$DIR" || return 1
    fi
}

bootstrap_dpanel() {
    show_sub_header "PREPARING DPANEL REPOSITORY (BY NOVA STUDIO)" "$C"

    echo -e " ${V}${BOLD}◈ BOOTSTRAP OVERVIEW${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${Y}▸${N} ${D}Main Credit :${N} ${Y}${BOLD}NOVA STUDIO${N} ${D}(Creator of DPanel)${N}"
    echo -e " ${C}▸${N} ${D}Launcher UI :${N} ${C}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${C}▸${N} ${D}Repository  :${N} ${W}${REPO}${N}"
    echo -e " ${C}▸${N} ${D}Directory   :${N} ${W}${START_DIR}/${DIR}${N}"
    echo -e " ${D}${LINE}${N}\n"

    # Step 1/3: Git Verification
    print_section "01/03" "CHECKING & PREPARING GIT"
    run_step 1 3 "Checking & installing Git" ensure_git || exit 1

    # Step 2/3: Clone or Update Repository
    print_section "02/03" "PREPARING DPANEL REPOSITORY"
    if [[ -d "${START_DIR}/${DIR}/.git" ]]; then
        run_step 2 3 "Updating existing DPanel repo" prepare_dpanel_repo || exit 1
    else
        run_step 2 3 "Cloning DPanel repository" prepare_dpanel_repo || exit 1
    fi

    # Step 3/3: Verify run.sh
    print_section "03/03" "VERIFYING DPANEL CONTROLLER"
    cd "${START_DIR}/${DIR}" || exit 1

    if [[ ! -f "run.sh" ]]; then
        echo -e "\n ${R}✕ Error: run.sh not found in the repository!${N}\n"
        exit 1
    fi

    sed -i 's/\r$//' run.sh 2>/dev/null || true
    chmod +x run.sh
    run_step 3 3 "Verifying DPanel run.sh" bash -n run.sh || exit 1

    sleep 0.35
}

# ==========================================================
# ACTION RUNNER (SAFE RETURN TO MENU)
# ==========================================================
run_dpanel_cmd() {
    local action="$1"
    local title="$2"
    local color="${3:-$C}"

    show_sub_header "$title" "$color"
    cd "${START_DIR}/${DIR}" || {
        echo -e " ${R}✕ DPanel directory not found at ${START_DIR}/${DIR}.${N}"
        return 1
    }

    echo -e " ${C}▸${N} ${D}Executing:${N} ${W}${BOLD}bash run.sh ${action}${N}"
    echo -e " ${D}${LINE}${N}\n"

    if [[ "$action" == "logs" ]]; then
        echo -e " ${Y}▸${N} ${D}Press ${W}Ctrl+C${D} anytime to stop log view & return to menu.${N}\n"
        trap 'echo ""' INT
        bash run.sh "$action" || true
        trap 'cleanup; echo ""; exit 0' INT TERM
    else
        bash run.sh "$action"
        local rc=$?
        echo -e "\n ${D}${LINE}${N}"
        if [[ $rc -eq 0 ]]; then
            echo -e " ${G}✓ Action '${action}' finished cleanly.${N}"
        else
            echo -e " ${Y}○ Action '${action}' exited with code: ${W}${rc}${N}"
        fi
    fi
}

# ==========================================================
# OPTION [C]: CREDITS & PROJECT INFO
# ==========================================================
show_credits() {
    show_sub_header "CREDITS & PROJECT INFORMATION" "$Y"

    echo -e " ${Y}╔${HR}╗${N}"
    printf " ${Y}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${Y}║${N}\n" "PROJECT ATTRIBUTION & CREDITS" "[ DPANEL SUITE ]"
    echo -e " ${Y}╠${HR}╣${N}"
    box_empty "$Y"
    printf " ${Y}║${N}  ${Y}▸${N} ${D}%-14.14s :${N} ${Y}${BOLD}%-52.52s${N}  ${Y}║${N}\n" "Main Credit" "NOVA STUDIO (Full DPanel Author & Developer)"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}${BOLD}%-52.52s${N}  ${Y}║${N}\n" "Script Credit" "SPARK TECH | SKA (Manager & Neon Cyber UI)"
    printf " ${Y}║${N}  ${B}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${Y}║${N}\n" "Source Repo" "${REPO}"
    printf " ${Y}║${N}  ${G}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${Y}║${N}\n" "Local Folder" "$(ascii_clean "${START_DIR}/${DIR}")"
    box_empty "$Y"
    echo -e " ${Y}╚${HR}╝${N}"
}

# Exit Animation (Exact 75-char inner width)
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║       ${C}Thank you for using ${W}${BOLD}DPANEL ${D}by ${Y}${BOLD}NOVA STUDIO ${M}|${W} SPARK TECH | SKA${N}        ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down DPanel Manager safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# INITIALIZE & MAIN INTERACTIVE LOOP
# ==========================================================
check_root
startup_animation
bootstrap_dpanel

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}DPANEL${N}${C}]═[${D}SELECT 0-9 / C${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r choice
    printf "${N}"

    case "$choice" in
        1)
            transition_anim "Starting DPanel Installer"
            run_dpanel_cmd "install" "INSTALL DPANEL" "$G"
            ;;
        2)
            transition_anim "Updating DPanel"
            run_dpanel_cmd "update" "UPDATE DPANEL" "$Y"
            ;;
        3)
            transition_anim "Starting DPanel Service"
            run_dpanel_cmd "start" "START DPANEL SERVICE" "$G"
            ;;
        4)
            transition_anim "Stopping DPanel Service"
            run_dpanel_cmd "stop" "STOP DPANEL SERVICE" "$R"
            ;;
        5)
            transition_anim "Restarting DPanel Service"
            run_dpanel_cmd "restart" "RESTART DPANEL SERVICE" "$C"
            ;;
        6)
            transition_anim "Checking DPanel Status"
            run_dpanel_cmd "status" "DPANEL SERVICE STATUS" "$B"
            ;;
        7)
            transition_anim "Opening Live DPanel Logs"
            run_dpanel_cmd "logs" "LIVE DPANEL LOGS" "$V"
            ;;
        8)
            transition_anim "Launching Admin Password Reset"
            run_dpanel_cmd "reset-admin" "RESET ADMIN CREDENTIALS" "$M"
            ;;
        9)
            show_sub_header "UNINSTALL DPANEL" "$R"
            echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
            echo -e " ${D}${LINE}${N}"
            echo -e " ${W}▸ This will uninstall DPanel from this server.${N}\n"
            echo -ne " ${R}▸ ${W}Continue? ${D}[y/N]${W}: ${R}"
            read -r confirm
            printf "${N}"
            if [[ "$confirm" =~ ^[Yy]$ ]]; then
                transition_anim "Running DPanel Uninstaller"
                run_dpanel_cmd "uninstall" "UNINSTALL DPANEL" "$R"
            else
                echo -e "\n ${Y}○ Uninstall cancelled.${N}"
            fi
            ;;
        c|C)
            transition_anim "Loading Credits & Project Info"
            show_credits
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-9 or C.${N}"
            sleep 0.9
            continue
            ;;
    esac

    echo ""
    read -rp " Press Enter to return to menu..."
done
