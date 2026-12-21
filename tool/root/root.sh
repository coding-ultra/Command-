#!/bin/bash

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_root_access_$$.log"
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

# SSH Paths
CONFIG_FILE="/etc/ssh/sshd_config"
BACKUP_FILE="/etc/ssh/sshd_config.bak"
DROPIN_DIR="/etc/ssh/sshd_config.d"
DROPIN_FILE="${DROPIN_DIR}/01-root-access.conf"
SSH_SVC="ssh"

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

# Detect SSH systemd service name (ssh vs sshd)
detect_ssh_service() {
    if systemctl list-unit-files 2>/dev/null | grep -q "^ssh\.service"; then
        SSH_SVC="ssh"
    elif systemctl list-unit-files 2>/dev/null | grep -q "^sshd\.service"; then
        SSH_SVC="sshd"
    else
        SSH_SVC="ssh"
    fi
}

# Read effective SSH parameter value
get_ssh_effective_val() {
    local param_lc="$1"
    local param_orig="$2"
    local default_val="$3"
    local val=""

    if command -v sshd >/dev/null 2>&1; then
        val=$(sshd -T 2>/dev/null | awk -v k="$param_lc" '$1 == k {print $2; exit}')
    fi
    if [[ -z "$val" && -f "$DROPIN_FILE" ]]; then
        val=$(grep -iE "^[[:space:]]*${param_orig}[[:space:]]+" "$DROPIN_FILE" 2>/dev/null | tail -n 1 | awk '{print $2}')
    fi
    if [[ -z "$val" && -f "$CONFIG_FILE" ]]; then
        val=$(grep -iE "^[[:space:]]*${param_orig}[[:space:]]+" "$CONFIG_FILE" 2>/dev/null | tail -n 1 | awk '{print $2}')
    fi
    [[ -z "$val" ]] && val="$default_val"
    printf '%s' "$val"
}

# Live System & SSH Telemetry
get_sys_info() {
    detect_ssh_service
    SYS_HOST=$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo "server")
    SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
    [[ -z "$SYS_IP" ]] && SYS_IP="N/A"
    SYS_SESSIONS=$(who 2>/dev/null | grep -c "pts" || true)
    [[ -z "$SYS_SESSIONS" ]] && SYS_SESSIONS="0"

    if systemctl is-active --quiet "$SSH_SVC" 2>/dev/null || systemctl is-active --quiet ssh.socket 2>/dev/null; then
        SYS_SRV_TXT="ONLINE"
        SYS_SRV_COL="$G"
    else
        SYS_SRV_TXT="STOPPED"
        SYS_SRV_COL="$R"
    fi

    SYS_PORT=$(get_ssh_effective_val "port" "Port" "22")
    local root_val pass_val
    root_val=$(get_ssh_effective_val "permitrootlogin" "PermitRootLogin" "prohibit-password")
    pass_val=$(get_ssh_effective_val "passwordauthentication" "PasswordAuthentication" "no")

    if [[ "${root_val,,}" == "yes" ]]; then
        SYS_ROOT_TXT="[ ON ]"
        SYS_ROOT_COL="$G"
    else
        SYS_ROOT_TXT="[ OFF ]"
        SYS_ROOT_COL="$R"
    fi

    if [[ "${pass_val,,}" == "yes" ]]; then
        SYS_PASS_TXT="[ ON ]"
        SYS_PASS_COL="$G"
    else
        SYS_PASS_TXT="[ OFF ]"
        SYS_PASS_COL="$R"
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

# Startup Splash Animation (ROOT ACCESS)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║            ${M}${BOLD}█▀█╗ █▀█╗ █▀█╗ ▀█▀╗${N}   ${W}${BOLD}▄▀█╗ █▀▀╗ █▀▀╗ █▀▀╗ █▀▀╗ █▀▀╗${N}            ${C}║${N}"
        " ${C}║            ${V}${BOLD}█▀▄╝ █ █║ █ █║  █╔╝${N}   ${C}${BOLD}█▀█║ █╔═╝ █╔═╝ █▀▀╗ ▀▀█║ ▀▀█║${N}            ${C}║${N}"
        " ${C}║            ${B}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝  ▀╝ ${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝${N}            ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║     ${M}✦${W}${BOLD}  SSH COMMANDER  ${C}|${W}  ACCESS CONTROL v3.1  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}      ${C}║${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Root Access...${N}" "$p"
        sleep 0.03
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!    ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

# Main Header Banner + Live SSH Telemetry
show_header() {
    clear
    get_sys_info
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║            ${C}${BOLD}█▀█╗ █▀█╗ █▀█╗ ▀█▀╗${N}   ${W}${BOLD}▄▀█╗ █▀▀╗ █▀▀╗ █▀▀╗ █▀▀╗ █▀▀╗${N}            ${M}║${N}"
    echo -e " ${M}║            ${V}${BOLD}█▀▄╝ █ █║ █ █║  █╔╝${N}   ${C}${BOLD}█▀█║ █╔═╝ █╔═╝ █▀▀╗ ▀▀█║ ▀▀█║${N}            ${M}║${N}"
    echo -e " ${M}║            ${B}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝  ▀╝ ${N}   ${D}${BOLD}▀ ▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝ ▀▀▀╝${N}            ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${SYS_SRV_COL}● %-7.7s${N} ${D}│${N} ${D}HOST: ${W}%-13.13s${N} ${D}│${N} ${D}IP: ${C}%-15.15s${N} ${D}│${N} ${D}PORT: ${W}%-9.9s${N}  ${M}║${N}\n" "$SYS_SRV_TXT" "$SYS_HOST" "$SYS_IP" "$SYS_PORT"
    printf " ${M}║${N}  ${D}ROOT LOGIN: ${SYS_ROOT_COL}%-7.7s${N}  ${D}│${N}  ${D}PASS AUTH: ${SYS_PASS_COL}%-7.7s${N}  ${D}│${N}  ${D}SESSIONS: ${Y}%-14.14s${N}  ${M}║${N}\n" "$SYS_ROOT_TXT" "$SYS_PASS_TXT" "$SYS_SESSIONS"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "SSH ROOT ACCESS CONTROL" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Enable Root & Password Auth" "PermitRoot: YES | Pass: YES"
    printf " ${C}║${N}  ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Secure Lockdown (Key-Only)" "PermitRoot: NO  | Pass: NO"
    printf " ${C}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Set Root Password" "Quick Hidden / passwd Flow"
    printf " ${C}║${N}  ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Restore SSH Backup" "Revert sshd_config.bak"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Exit Root Access Manager" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title="$1"
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}ROOT ACCESS${N}  ${D}»${N}  ${W}${BOLD}%-53.53s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# HELPER FUNCTIONS
# ==========================================================
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo -e "\n ${R}✕ Please run this script as root (sudo).${N}\n"
        exit 1
    fi
}

backup_ssh_config() {
    cp -f "$CONFIG_FILE" "$BACKUP_FILE"
}

apply_ssh_policy() {
    local root_val="$1"
    local pass_val="$2"

    sed -i -E '/^[[:space:]]*PermitRootLogin[[:space:]]+/Id' "$CONFIG_FILE"
    sed -i -E '/^[[:space:]]*PasswordAuthentication[[:space:]]+/Id' "$CONFIG_FILE"
    {
        echo "PermitRootLogin ${root_val}"
        echo "PasswordAuthentication ${pass_val}"
    } >> "$CONFIG_FILE"

    # Override cloud-init / Ubuntu drop-in configs if sshd_config.d exists
    if [[ -d "$DROPIN_DIR" ]]; then
        cat <<EOF > "$DROPIN_FILE"
# Managed by SPARK TECH | SKA Root Access Manager
PermitRootLogin ${root_val}
PasswordAuthentication ${pass_val}
EOF
    fi
}

validate_and_restart_ssh() {
    if command -v sshd >/dev/null 2>&1; then
        sshd -t || return 1
    fi
    detect_ssh_service
    systemctl restart "$SSH_SVC" 2>/dev/null || service "$SSH_SVC" restart 2>/dev/null || return 1
}

# ==========================================================
# OPTION [1]: ENABLE ROOT & PASSWORD ACCESS
# ==========================================================
enable_access() {
    show_sub_header "ENABLE ROOT & PASSWORD ACCESS" "$G"

    print_section "01" "UNLOCKING SSH ACCESS"
    run_step 1 3 "Backing up sshd_config" backup_ssh_config || return 1
    run_step 2 3 "Enabling PermitRootLogin & PassAuth" apply_ssh_policy "yes" "yes" || return 1
    run_step 3 3 "Validating & reloading SSH daemon" validate_and_restart_ssh || return 1

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45s${N}${M}${BOLD}%23s${N}  ${G}║${N}\n" "ROOT & PASSWORD ACCESS ENABLED" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14s :${N} ${G}%-52.52s${N}  ${G}║${N}\n" "PermitRootLogin" "YES (Enabled)"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14s :${N} ${G}%-52.52s${N}  ${G}║${N}\n" "PasswordAuth" "YES (Enabled)"
    printf " ${G}║${N}  ${Y}▸${N} ${D}%-14s :${N} ${Y}%-52.52s${N}  ${G}║${N}\n" "Reminder" "Make sure a strong root password is set (Option 3)"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: SECURE LOCKDOWN (KEY-ONLY ACCESS)
# ==========================================================
secure_lockdown() {
    show_sub_header "SECURE LOCKDOWN MODE" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — LOCKDOWN MODE${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Sets ${R}PermitRootLogin no${W} and ${R}PasswordAuthentication no${N}"
    echo -e " ${W}▸ Only SSH key-based authentication for non-root users will work${N}\n"

    echo -ne " ${R}▸ ${W}Confirm Lockdown? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"

    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Lockdown cancelled.${N}"
        return 0
    fi

    echo ""
    run_step 1 3 "Backing up sshd_config" backup_ssh_config || return 1
    run_step 2 3 "Disabling Root & Password login" apply_ssh_policy "no" "no" || return 1
    run_step 3 3 "Validating & reloading SSH daemon" validate_and_restart_ssh || return 1

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ SERVER SECURED${N} ${D}│${N} ${W}Key-Only Mode active (${M}${BOLD}SPARK TECH | SKA${N}${W})${N}"
}

# ==========================================================
# OPTION [3]: SET ROOT PASSWORD
# ==========================================================
set_root_pass() {
    show_sub_header "ROOT PASSWORD MANAGEMENT" "$Y"

    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44s${N}${D}%24s${N}  ${C}║${N}\n" "CHOOSE PASSWORD METHOD" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Quick Set Password" "Hidden Input (chpasswd)"
    printf " ${C}║${N}  ${B}${BOLD}[2]${N}  ${B}▸${N} ${W}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Use passwd Command" "Manual Secure Flow"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36s${N}${D}%28s${N}  ${C}║${N}\n" "Back to Main Menu" "Cancel"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Choose option ${D}[0-2]${W}: ${C}"
    read -r choice
    printf "${N}"

    case "$choice" in
        1)
            echo ""
            echo -ne " ${C}▸ ${W}Enter new root password ${D}(hidden)${W}: ${N}"
            read -rs pass
            echo ""
            echo -ne " ${C}▸ ${W}Confirm root password   ${D}(hidden)${W}: ${N}"
            read -rs confirm_pass
            echo ""

            if [[ -z "$pass" ]]; then
                echo -e "\n ${R}✕ Password cannot be empty!${N}"
            elif [[ "$pass" != "$confirm_pass" ]]; then
                echo -e "\n ${R}✕ Passwords do not match!${N}"
            else
                if printf 'root:%s\n' "$pass" | chpasswd; then
                    echo -e "\n ${G}✓ Root password updated successfully!${N}"
                else
                    echo -e "\n ${R}✕ Failed to update root password.${N}"
                fi
            fi
            ;;
        2)
            echo ""
            if passwd root; then
                echo -e "\n ${G}✓ Root password updated successfully!${N}"
            else
                echo -e "\n ${R}✕ Password change failed or cancelled.${N}"
            fi
            ;;
        0|q|Q)
            return 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option.${N}"
            ;;
    esac
}

# ==========================================================
# OPTION [4]: RESTORE SSH BACKUP
# ==========================================================
restore_backup() {
    show_sub_header "RESTORE SSH CONFIGURATION BACKUP" "$B"

    if [[ ! -f "$BACKUP_FILE" ]]; then
        echo -e " ${R}✕ No backup file found at ${W}${BACKUP_FILE}${N}"
        return 1
    fi

    run_step 1 3 "Restoring ${BACKUP_FILE}" cp -f "$BACKUP_FILE" "$CONFIG_FILE" || return 1
    run_step 2 3 "Removing custom drop-in override" rm -f "$DROPIN_FILE" || true
    run_step 3 3 "Validating & reloading SSH daemon" validate_and_restart_ssh || return 1

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ BACKUP RESTORED${N} ${D}│${N} ${W}SSH configuration reverted safely.${N}"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║            ${C}Thank you for using ${W}${BOLD}ROOT ACCESS ${M}|${W} SPARK TECH | SKA${N}             ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Root Access Manager safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# Root Verification & Startup Intro
check_root
startup_animation

# Main Interactive Loop
while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}ROOT ACCESS${N}${C}]═[${D}SELECT 0-4${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Unlocking Root & Password Access"
            enable_access
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        2)
            transition_anim "Opening Secure Lockdown"
            secure_lockdown
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        3)
            transition_anim "Opening Root Password Manager"
            set_root_pass
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        4)
            transition_anim "Restoring SSH Configuration Backup"
            restore_backup
            echo ""
            read -rp " Press Enter to continue..."
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-4.${N}"
            sleep 0.9
            ;;
    esac
done

