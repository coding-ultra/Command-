#!/usr/bin/env bash
# ==============================================================================
#  VPANEL PRO AUTO INSTALLER
#  Main Credit (Panel Author) : NOVA STUDIO
#  Installer & UI Launcher    : SPARK TECH | SKA
# ==============================================================================

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_vpanel_pro_$$.log"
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
REPO="https://github.com/nobita329/vpanel-pro.git"
DIR="vpanel-pro"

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

# Startup Splash Animation (VPANEL PRO Logo Banner — Exact 75-char inner width)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local pad75
    pad75=$(printf '%75s' '')
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║${pad75}║${N}"
        " ${C}║              ${M}${BOLD}█ █╗${N} ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}   ${M}${BOLD}█▀█╗ █▀█╗ █▀█╗${N}              ${C}║${N}"
        " ${C}║              ${V}${BOLD}█ █║${N} ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╗ █║  ${N}   ${C}${BOLD}█▀▀╝ █▀▄╝ █ █║${N}              ${C}║${N}"
        " ${C}║              ${B}${BOLD}▀▄▀╝${N} ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}   ${W}${BOLD}▀╝   ▀ ▀╝ ▀▀▀╝${N}              ${C}║${N}"
        " ${C}║${pad75}║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║     ${M}✦${W}${BOLD}  VPANEL PRO BY NOVA STUDIO  ${C}|${W}  INSTALLER BY SPARK TECH | SKA  ${M}✦${N}     ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading vPanel Pro (NOVA STUDIO)...${N}" "$p"
        sleep 0.028
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}NOVA STUDIO | SPARK TECH | SKA!   ${N}\n" "$(printf '█%.0s' {1..42})"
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
    echo -e " ${M}║              ${C}${BOLD}█ █╗${N} ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}   ${M}${BOLD}█▀█╗ █▀█╗ █▀█╗${N}              ${M}║${N}"
    echo -e " ${M}║              ${V}${BOLD}█ █║${N} ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╗ █║  ${N}   ${C}${BOLD}█▀▀╝ █▀▄╝ █ █║${N}              ${M}║${N}"
    echo -e " ${M}║              ${B}${BOLD}▀▄▀╝${N} ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}   ${W}${BOLD}▀╝   ▀ ▀╝ ▀▀▀╝${N}              ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${G}● ONLINE${N}   ${D}│${N}   ${D}HOST: ${W}%-18.18s${N}   ${D}│${N}   ${D}RAM: ${C}%-20.20s${N}  ${M}║${N}\n" "$SYS_HOST" "$SYS_RAM"
    echo -e " ${M}║  ${Y}★ ${D}MAIN CREDIT: ${Y}${BOLD}NOVA STUDIO${N}         ${D}│${N}         ${D}LAUNCHER: ${C}${BOLD}SPARK TECH | SKA${N}  ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu (Exact 75-char inner width)
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "VPANEL PRO AUTO INSTALLER" "[ BY NOVA STUDIO ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Install / Update vPanel Pro" "Clone Repo & Run install.sh"
    printf " ${C}║${N}  ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Credits & Project Info" "NOVA STUDIO & SPARK TECH"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Exit vPanel Pro Installer" "Close Session"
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
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}VPANEL PRO${N}  ${D}»${N}  ${W}${BOLD}%-54.54s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# STEP HELPERS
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

prepare_vpanel_repo() {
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

# ==========================================================
# OPTION [1]: INSTALL / UPDATE & LAUNCH VPANEL PRO
# ==========================================================
run_vpanel_installer() {
    show_sub_header "AUTO INSTALLER (BY NOVA STUDIO)" "$G"

    echo -e " ${V}${BOLD}◈ DEPLOYMENT OVERVIEW${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${Y}▸${N} ${D}Main Credit :${N} ${Y}${BOLD}NOVA STUDIO${N} ${D}(Creator of vPanel Pro)${N}"
    echo -e " ${C}▸${N} ${D}Launcher UI :${N} ${C}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${C}▸${N} ${D}Repository  :${N} ${W}${REPO}${N}"
    echo -e " ${C}▸${N} ${D}Directory   :${N} ${W}${START_DIR}/${DIR}${N}"
    echo -e " ${D}${LINE}${N}\n"

    # Step 1/4: Git Verification
    print_section "01/04" "CHECKING & PREPARING GIT"
    run_step 1 4 "Checking & installing Git" ensure_git || return 1

    # Step 2/4: Prepare Repository Target
    print_section "02/04" "PREPARING VPANEL PRO REPOSITORY"
    if [[ -d "${START_DIR}/${DIR}/.git" ]]; then
        echo -e " ${Y}▸${N} ${W}Existing vPanel Pro directory found at ${C}${START_DIR}/${DIR}${N}"
        # Step 3/4: Update Repository
        print_section "03/04" "UPDATING EXISTING REPOSITORY"
        run_step 3 4 "Updating vPanel Pro from GitHub" prepare_vpanel_repo || { cd "$START_DIR" || true; return 1; }
    else
        echo -e " ${Y}▸${N} ${W}vPanel Pro not found locally — preparing fresh clone...${N}"
        # Step 3/4: Clone Repository
        print_section "03/04" "DOWNLOADING FROM GITHUB"
        run_step 3 4 "Cloning vPanel Pro repository" prepare_vpanel_repo || { cd "$START_DIR" || true; return 1; }
    fi

    # Step 4/4: Verify & Run install.sh
    print_section "04/04" "RUNNING VPANEL PRO INSTALLER"
    cd "${START_DIR}/${DIR}" || return 1

    if [[ ! -f "install.sh" ]]; then
        echo -e "\n ${R}✕ Error: install.sh not found in the repository!${N}"
        cd "$START_DIR" || true
        return 1
    fi

    sed -i 's/\r$//' install.sh 2>/dev/null || true
    chmod +x install.sh
    run_step 4 4 "Verifying vPanel Pro install.sh" bash -n install.sh || { cd "$START_DIR" || true; return 1; }

    transition_anim "Launching NOVA STUDIO vPanel Pro Installer"
    echo -e " ${D}${LINE}${N}\n"

    # Execute upstream vPanel Pro installer interactively in foreground
    bash install.sh
    local inst_rc=$?

    cd "$START_DIR" || true
    echo -e "\n ${D}${LINE}${N}"

    if [[ $inst_rc -eq 0 ]]; then
        echo ""
        echo -e " ${G}╔${HR}╗${N}"
        printf " ${G}║${N}  ${G}${BOLD}✓  %-45.45s${N}${Y}${BOLD}%23.23s${N}  ${G}║${N}\n" "VPANEL PRO SETUP COMPLETED" "NOVA STUDIO | SKA"
        echo -e " ${G}╠${HR}╣${N}"
        box_empty "$G"
        printf " ${G}║${N}  ${Y}▸${N} ${D}%-14.14s :${N} ${Y}${BOLD}%-52.52s${N}  ${G}║${N}\n" "Main Credit" "NOVA STUDIO (vPanel Pro Creator)"
        printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}%-52.52s${N}  ${G}║${N}\n" "Installer UI" "SPARK TECH | SKA"
        printf " ${G}║${N}  ${G}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${G}║${N}\n" "Repo Path" "$(ascii_clean "${START_DIR}/${DIR}")"
        box_empty "$G"
        echo -e " ${G}╚${HR}╝${N}"
    else
        echo -e "\n ${R}✕ vPanel Pro installer exited with status code: ${W}${inst_rc}${N}"
    fi
}

# ==========================================================
# OPTION [2]: CREDITS & PROJECT INFO
# ==========================================================
show_credits() {
    show_sub_header "CREDITS & PROJECT INFORMATION" "$Y"

    echo -e " ${Y}╔${HR}╗${N}"
    printf " ${Y}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${Y}║${N}\n" "PROJECT ATTRIBUTION & CREDITS" "[ VPANEL PRO SUITE ]"
    echo -e " ${Y}╠${HR}╣${N}"
    box_empty "$Y"
    printf " ${Y}║${N}  ${Y}▸${N} ${D}%-14.14s :${N} ${Y}${BOLD}%-52.52s${N}  ${Y}║${N}\n" "Main Credit" "NOVA STUDIO (Full vPanel Pro Author)"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}${BOLD}%-52.52s${N}  ${Y}║${N}\n" "Script Credit" "SPARK TECH | SKA (Auto-Installer & Neon UI)"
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
    echo -e " ${M}║     ${C}Thank you for using ${W}${BOLD}VPANEL PRO ${D}by ${Y}${BOLD}NOVA STUDIO ${M}|${W} SPARK TECH | SKA${N}      ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down vPanel Pro Auto Installer safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# INITIALIZE & MAIN LOOP
# ==========================================================
check_root
startup_animation

# Optional direct run flag (--auto / -y)
if [[ "${1:-}" == "--auto" || "${1:-}" == "-y" ]]; then
    run_vpanel_installer
    exit $?
fi

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}VPANEL PRO${N}${C}]═[${D}SELECT 0-2${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Preparing vPanel Pro Auto Installer"
            run_vpanel_installer
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            transition_anim "Loading Credits & Project Info"
            show_credits
            echo ""
            read -rp " Press Enter to return to menu..."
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
