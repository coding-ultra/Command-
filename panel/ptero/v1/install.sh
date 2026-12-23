#!/usr/bin/env bash
# ==============================================================================
#  PTERO V1 CONTROL CENTER — SPARK TECH | SKA
#  All-in-One: Fresh Install v1.x • Safe Updater • User Manager • SSL/Nginx
#              phpMyAdmin • Service Control • Backup & Diagnostics
# ==============================================================================

set -o pipefail

# Safe cursor restore & temp cleanup on exit / Ctrl+C
TMP_LOG="/tmp/.spark_ptero_v1_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# --- ROOT CHECK ---
if [[ "$EUID" -ne 0 ]]; then
    echo -e "\e[91m ✕ This script must be run as root! Use: sudo bash $0\e[0m"
    exit 1
fi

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

# Core Paths & Constants
PANEL_DIR="/var/www/pterodactyl"
PHP_VERSION="8.3"
GITHUB_REPO="pterodactyl/panel"
BACKUP_BASE_DIR="/var/backups/pterodactyl"
CRED_FILE="/root/pterodactyl_credentials.txt"

# Cached Telemetry Variables
SYS_OS=""
SYS_OS_ID="unknown"
SYS_CODENAME=""
SYS_IP=""
SYS_HOST=""
SYS_TZ="UTC"
PANEL_INSTALLED=false
PANEL_VER="Not Installed"
DOMAIN_DEFAULT=""

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%75s${col}║${N}\n" ""
}

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

type_text() {
    local text="$1"
    local delay="${2:-0.015}"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

status_msg() {
    case "$1" in
        OK)   echo -e " ${G}✓${N} $2" ;;
        ERR)  echo -e " ${R}✕${N} $2" ;;
        INFO) echo -e " ${C}▸${N} $2" ;;
        WAIT) echo -e " ${Y}◌${N} $2" ;;
        WARN) echo -e " ${Y}⚠${N} $2" ;;
    esac
}

print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

pause() {
    echo ""
    read -rp " Press Enter to continue..."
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
        sleep 0.04
    done
    printf "\r ${G}✓ ${W}${BOLD}%-50s${N}\n" "$label - Ready"
    sleep 0.16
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

    : > "$TMP_LOG"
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
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
            echo ""
        fi
        return "$rc"
    fi
}

# ==========================================================
# SYSTEM AUTO-DETECTION & TELEMETRY
# ==========================================================
detect_ip_once() {
    [[ -n "$SYS_IP" ]] && return 0
    if command -v curl >/dev/null 2>&1; then
        SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null || curl -4fsS --max-time 2 https://ifconfig.me 2>/dev/null || true)
    fi
    [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
    SYS_IP=$(ascii_clean "${SYS_IP:-127.0.0.1}")
}

detect_system() {
    detect_ip_once

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS_ID="${ID,,}"
        SYS_OS=$(ascii_clean "$(printf '%s' "${NAME:-Linux} ${VERSION_ID:-}" | sed 's/GNU\/Linux //g' | xargs)")
        SYS_CODENAME="${VERSION_CODENAME:-}"
    else
        SYS_OS_ID="linux"
        SYS_OS="Linux"
        SYS_CODENAME=""
    fi

    if [[ -z "$SYS_CODENAME" ]] && command -v lsb_release >/dev/null 2>&1; then
        SYS_CODENAME=$(lsb_release -cs 2>/dev/null || true)
    fi

    SYS_HOST=$(ascii_clean "$(hostname -f 2>/dev/null || hostname 2>/dev/null || echo "$SYS_IP")")

    SYS_TZ=$(timedatectl show --property=Timezone --value 2>/dev/null || true)
    [[ -z "$SYS_TZ" && -f /etc/timezone ]] && SYS_TZ=$(tr -d ' \n\r' < /etc/timezone 2>/dev/null || true)
    [[ -z "$SYS_TZ" && -L /etc/localtime ]] && SYS_TZ=$(readlink /etc/localtime 2>/dev/null | sed -n 's|.*/zoneinfo/||p')
    SYS_TZ=$(ascii_clean "${SYS_TZ:-UTC}")

    if [[ "$SYS_HOST" == *"."* && "$SYS_HOST" != "localhost"* ]]; then
        DOMAIN_DEFAULT="$SYS_HOST"
    else
        DOMAIN_DEFAULT="$SYS_IP"
    fi

    PANEL_INSTALLED=false
    PANEL_VER="Not Installed"
    if [[ -d "$PANEL_DIR" && -f "$PANEL_DIR/.env" ]]; then
        PANEL_INSTALLED=true
        if [[ -f "$PANEL_DIR/config/app.php" ]]; then
            PANEL_VER=$(ascii_clean "$(grep -oP "'version'\s*=>\s*'\K[^']+" "$PANEL_DIR/config/app.php" 2>/dev/null || echo 'v1.x Ready')")
        else
            PANEL_VER="v1.x Ready"
        fi
    fi

    # Only override default PHP 8.3 if a Pterodactyl-supported PHP (8.2/8.3) is active
    local det_php
    det_php=$(php -v 2>/dev/null | head -n 1 | awk '{print $2}' | cut -d'.' -f1,2)
    if [[ "$det_php" == "8.3" || "$det_php" == "8.2" ]]; then
        PHP_VERSION="$det_php"
    elif [[ "$PANEL_INSTALLED" == true && -n "$det_php" ]]; then
        PHP_VERSION="$det_php"
    fi
}

db_cli() {
    if command -v mariadb >/dev/null 2>&1; then
        echo "mariadb"
    else
        echo "mysql"
    fi
}

svc_state_pair() {
    local svc="$1"
    local var_txt="$2"
    local var_col="$3"
    if systemctl is-active --quiet "$svc" 2>/dev/null || pgrep -f "$svc" >/dev/null 2>&1; then
        printf -v "$var_txt" '%s' "Running"
        printf -v "$var_col" '%s' "$G"
    else
        printf -v "$var_txt" '%s' "Stopped"
        printf -v "$var_col" '%s' "$R"
    fi
}

# ==========================================================
# NEON CYBER BANNERS & UI (EXACT 75-CHAR INNER WIDTH)
# ==========================================================
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    local lines=(
        " ${C}╔${HR}╗${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}║                   ${M}${BOLD}█▀█╗ ▀█▀╗ █▀▀╗ █▀█╗ █▀█╗${N}   ${W}${BOLD}█ █╗ ▄█╗ ${N}                    ${C}║${N}"
        " ${C}║                   ${V}${BOLD}█▀▀╝  █╔╝ █▀▀╗ █▀▄╝ █ █║${N}   ${C}${BOLD}█ █║  █║ ${N}                    ${C}║${N}"
        " ${C}║                   ${B}${BOLD}▀╝    ▀╝  ▀▀▀╝ ▀ ▀╝ ▀▀▀╝${N}   ${D}${BOLD}▀▄▀╝ ▀▀▀╝${N}                    ${C}║${N}"
        " ${C}║                                                                           ║${N}"
        " ${C}╠${HR}╣${N}"
        " ${C}║      ${M}✦${W}${BOLD}  PTERO V1 PANEL  ${C}|${W}  STABLE v1.x STACK  ${C}|${W}  SPARK TECH | SKA  ${M}✦${N}      ${C}║${N}"
        " ${C}╚${HR}╝${N}"
    )

    for line in "${lines[@]}"; do
        echo -e "$line"
        sleep 0.045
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Ptero V1...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!   ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

show_header() {
    clear
    detect_system

    local p_col="$R" p_txt="NOT INSTALLED"
    if [[ "$PANEL_INSTALLED" == true ]]; then
        p_col="$G"
        p_txt="INSTALLED (${PANEL_VER})"
    fi

    local st_ngx col_ngx st_db col_db st_php col_php st_q col_q
    svc_state_pair "nginx" st_ngx col_ngx
    if systemctl is-active --quiet mariadb 2>/dev/null || systemctl is-active --quiet mysql 2>/dev/null; then
        st_db="Running"; col_db="$G"
    else
        st_db="Stopped"; col_db="$R"
    fi
    svc_state_pair "php${PHP_VERSION}-fpm" st_php col_php
    svc_state_pair "pteroq" st_q col_q

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║                   ${C}${BOLD}█▀█╗ ▀█▀╗ █▀▀╗ █▀█╗ █▀█╗${N}   ${W}${BOLD}█ █╗ ▄█╗ ${N}                    ${M}║${N}"
    echo -e " ${M}║                   ${V}${BOLD}█▀▀╝  █╔╝ █▀▀╗ █▀▄╝ █ █║${N}   ${C}${BOLD}█ █║  █║ ${N}                    ${M}║${N}"
    echo -e " ${M}║                   ${B}${BOLD}▀╝    ▀╝  ▀▀▀╝ ▀ ▀╝ ▀▀▀╝${N}   ${D}${BOLD}▀▄▀╝ ▀▀▀╝${N}                    ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}  ${p_col}● %-18.18s${N} ${D}│${N} ${D}OS: ${W}%-20.20s${N} ${D}│${N} ${D}IP: ${C}%-17.17s${N}  ${M}║${N}\n" "$p_txt" "$SYS_OS" "$SYS_IP"
    printf " ${M}║${N}  ${D}NGX: ${col_ngx}● %-7.7s${N} ${D}│${N} ${D}MARIADB: ${col_db}● %-7.7s${N} ${D}│${N} ${D}PHP: ${col_php}● %-7.7s${N} ${D}│${N} ${D}QUEUE: ${col_q}● %-7.7s${N}  ${M}║${N}\n" "$st_ngx" "$st_db" "$st_php" "$st_q"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    printf " ${C}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${C}║${N}\n" "PTERO V1 CONTROL CENTER" "[ SPARK TECH | SKA ]"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    printf " ${C}║${N}  ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Install Pterodactyl v1.x" "Fresh Stack + SSL + Admin"
    printf " ${C}║${N}  ${G}${BOLD}[2]${N}  ${G}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "User Manager" "Custom / Auto Admin / Reset"
    printf " ${C}║${N}  ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Update Panel (v1.x Stable)" "Auto-Backup & Safe Release"
    printf " ${C}║${N}  ${C}${BOLD}[4]${N}  ${C}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Domain, Nginx & SSL Setup" "HTTPS / HTTP / Auto Certbot"
    printf " ${C}║${N}  ${V}${BOLD}[5]${N}  ${V}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Service Control & Repair" "Restart / Perms / Logs / Bak"
    printf " ${C}║${N}  ${B}${BOLD}[6]${N}  ${B}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Install phpMyAdmin" "Auto Nginx + SSL + DB User"
    printf " ${C}║${N}  ${Y}${BOLD}[7]${N}  ${Y}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "View Saved Credentials" "Admin & Database Passwords"
    printf " ${C}║${N}  ${R}${BOLD}[8]${N}  ${R}▸${N} ${W}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Uninstall Pterodactyl Panel" "Remove Panel & DB (Safe)"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    printf " ${C}║${N}  ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}%-36.36s${N}${D}%28.28s${N}  ${C}║${N}\n" "Exit PTERO V1 Control" "Close Session"
    echo -e " ${C}╚${HR}╝${N}\n"
}

show_sub_header() {
    local title
    title=$(ascii_clean "$1")
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    printf " ${border_col}║${N}  ${M}✦${N} ${C}${BOLD}PTERO V1${N}  ${D}»${N}  ${W}${BOLD}%-56.56s${N}  ${border_col}║${N}\n" "$title"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# SHARED HELPERS
# ==========================================================
ask_input() {
    local label="$1"
    local default="$2"
    local var_name="$3"
    local val=""
    echo -ne " ${C}▸ ${W}${label} ${D}[${default}]${W}: ${C}"
    read -r val
    printf "${N}"
    [[ -z "$val" ]] && val="$default"
    printf -v "$var_name" '%s' "$val"
}

generate_random_password() {
    local len="${1:-16}"
    if command -v openssl >/dev/null 2>&1; then
        openssl rand -base64 48 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c "$len"
    else
        head -c 64 /dev/urandom 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c "$len"
    fi
}

# Safe .env Updater (handles special chars safely including &, /, \)
update_env() {
    local key="$1"
    local value="$2"
    local file="${3:-$PANEL_DIR/.env}"
    [[ ! -f "$file" ]] && touch "$file"

    if grep -q "^${key}=" "$file"; then
        if command -v python3 >/dev/null 2>&1; then
            ENV_K="$key" ENV_V="$value" ENV_F="$file" python3 -c '
import os
k, v, f = os.environ["ENV_K"], os.environ["ENV_V"], os.environ["ENV_F"]
with open(f, "r", encoding="utf-8", errors="ignore") as fp:
    lines = fp.readlines()
with open(f, "w", encoding="utf-8") as fp:
    for line in lines:
        if line.startswith(k + "="):
            fp.write(f"{k}={v}\n")
        else:
            fp.write(line)
' 2>/dev/null && return 0
        fi
        local esc_val
        esc_val=$(printf '%s' "$value" | sed -e 's/[\\&|]/\\&/g')
        sed -i "s|^${key}=.*|${key}=${esc_val}|" "$file"
    else
        printf '%s=%s\n' "$key" "$value" >> "$file"
    fi
}

# Bulletproof APP_KEY guard — fixes MissingAppKeyException without overwriting valid keys
ensure_app_key() {
    local env_file="${PANEL_DIR}/.env"
    [[ ! -f "$env_file" ]] && touch "$env_file"

    local cur_key=""
    cur_key=$(grep -E '^APP_KEY=' "$env_file" 2>/dev/null | tail -n 1 | cut -d'=' -f2- | tr -d "\"'\r\n ")

    # If a valid non-empty APP_KEY already exists, preserve it!
    if [[ -n "$cur_key" && "${#cur_key}" -ge 32 ]]; then
        # Clear stale config cache only if cached config has empty key
        if [[ -f "${PANEL_DIR}/bootstrap/cache/config.php" ]] && grep -q "'key' => ''" "${PANEL_DIR}/bootstrap/cache/config.php" 2>/dev/null; then
            rm -f "${PANEL_DIR}/bootstrap/cache/config.php"
        fi
        return 0
    fi

    # Remove stale cached config so Laravel does not boot with an empty cached key
    rm -f "${PANEL_DIR}/bootstrap/cache/config.php"

    # Laravel's key:generate only replaces an existing APP_KEY= line; ensure the line exists
    if ! grep -q '^APP_KEY=' "$env_file" 2>/dev/null; then
        printf 'APP_KEY=\n' >> "$env_file"
    fi

    if [[ -f "${PANEL_DIR}/artisan" ]]; then
        (cd "$PANEL_DIR" && php artisan key:generate --force --no-interaction >/dev/null 2>&1) || true
    fi

    # Verify key was written; if still empty, generate valid base64 32-byte key directly
    cur_key=$(grep -E '^APP_KEY=' "$env_file" 2>/dev/null | tail -n 1 | cut -d'=' -f2- | tr -d "\"'\r\n ")
    if [[ -z "$cur_key" || "${#cur_key}" -lt 32 ]]; then
        local gen_key=""
        if command -v openssl >/dev/null 2>&1; then
            gen_key="base64:$(openssl rand -base64 32 | tr -d '\r\n')"
        else
            gen_key="base64:$(head -c 32 /dev/urandom | base64 | tr -d '\r\n')"
        fi
        update_env "APP_KEY" "$gen_key" "$env_file"
    fi

    rm -f "${PANEL_DIR}/bootstrap/cache/config.php"
    return 0
}

# Fetch Pterodactyl Stable v1.x Releases from GitHub (excludes v2 & prereleases)
fetch_github_v1_versions() {
    local json=""
    if command -v curl >/dev/null 2>&1; then
        json=$(curl -fsSL --max-time 8 "https://api.github.com/repos/${GITHUB_REPO}/releases?per_page=30" 2>/dev/null || true)
    fi
    if [[ -n "$json" ]]; then
        if command -v python3 >/dev/null 2>&1; then
            local py_out
            py_out=$(printf '%s' "$json" | python3 -c '
import sys, json
try:
    data = json.load(sys.stdin)
    for r in data:
        if r.get("prerelease", False) or r.get("draft", False):
            continue
        tag = r.get("tag_name", "")
        if tag.startswith("v1."):
            print(tag)
except Exception:
    pass
' 2>/dev/null || true)
            if [[ -n "$py_out" ]]; then
                printf '%s\n' "$py_out"
                return 0
            fi
        fi
        local parsed
        parsed=$(printf '%s' "$json" | grep -oP '"tag_name":\s*"\K[^"]+' | grep -E '^v1\.[0-9]+\.[0-9]+$' 2>/dev/null || true)
        if [[ -n "$parsed" ]]; then
            printf '%s\n' "$parsed"
            return 0
        fi
    fi
    printf '%s\n' "latest"
}

select_v1_version() {
    local var_name="$1"
    local tags=()
    local i=0
    echo -e "\n ${M}${BOLD}◈ AVAILABLE PTERODACTYL v1.x RELEASES${N}"
    echo -e " ${D}${LINE}${N}"
    while IFS= read -r tag; do
        [[ -z "$tag" ]] && continue
        tags+=("$tag")
        i=$((i + 1))
        echo -e "  ${C}[${i}]${N} ${W}${tag}${N} ${D}(Stable v1.x)${N}"
    done < <(fetch_github_v1_versions 2>/dev/null)

    [[ ${#tags[@]} -eq 0 ]] && tags=("latest")
    local max=${#tags[@]}
    local chosen="${tags[0]}"
    echo -ne "\n ${C}▸ ${W}Select version [1-${max}] or type tag ${D}[Default: 1 (${chosen})]${W}: ${C}"
    read -r v_choice
    printf "${N}"
    if [[ "$v_choice" =~ ^[0-9]+$ && "$v_choice" -ge 1 && "$v_choice" -le "$max" ]]; then
        chosen="${tags[$((v_choice - 1))]}"
    elif [[ -n "$v_choice" && "$v_choice" != "1" ]]; then
        chosen="$v_choice"
    fi
    printf -v "$var_name" '%s' "$chosen"
    status_msg "OK" "Selected release: ${W}${chosen}${N}"
}

detect_php_socket() {
    local sock=""
    if [[ -S "/run/php/php${PHP_VERSION}-fpm.sock" ]]; then
        sock="/run/php/php${PHP_VERSION}-fpm.sock"
    else
        sock=$(find /run/php -maxdepth 1 -name "php*-fpm.sock" 2>/dev/null | sort -V | tail -n 1)
    fi
    [[ -z "$sock" ]] && sock="/run/php/php${PHP_VERSION}-fpm.sock"
    printf '%s' "$sock"
}

nginx_http2_lines() {
    local nver nmaj nmin
    nver=$(nginx -v 2>&1 | grep -oP 'nginx/\K[0-9.]+' || echo "1.24")
    nmaj=$(cut -d. -f1 <<< "$nver")
    nmin=$(cut -d. -f2 <<< "$nver")
    if [[ "${nmaj:-1}" -gt 1 ]] || { [[ "${nmaj:-1}" -eq 1 && "${nmin:-0}" -ge 25 ]]; }; then
        printf 'listen 443 ssl;\n    http2 on;'
    else
        printf 'listen 443 ssl http2;'
    fi
}

write_panel_nginx_conf() {
    local domain="$1"
    local mode="$2"   # ssl | http
    local fullchain="${3:-/etc/certs/panel/fullchain.pem}"
    local privkey="${4:-/etc/certs/panel/privkey.pem}"
    local php_sock
    php_sock=$(detect_php_socket)

    rm -f /etc/nginx/sites-enabled/default

    if [[ "$mode" == "http" ]]; then
        cat <<EOF > /etc/nginx/sites-available/pterodactyl.conf
server {
    listen 80;
    server_name ${domain};

    root ${PANEL_DIR}/public;
    index index.php;
    charset utf-8;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        fastcgi_split_path_info ^(.+\.php)(/.+)\$;
        fastcgi_pass unix:${php_sock};
        fastcgi_index index.php;
        include /etc/nginx/fastcgi_params;
        fastcgi_param PHP_VALUE "upload_max_filesize=100M \n post_max_size=100M";
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTP_PROXY "";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 16k;
        fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF
    else
        local h2_block
        h2_block=$(nginx_http2_lines)
        cat <<EOF > /etc/nginx/sites-available/pterodactyl.conf
server {
    listen 80;
    server_name ${domain};
    return 301 https://\$server_name\$request_uri;
}

server {
    ${h2_block}
    server_name ${domain};

    root ${PANEL_DIR}/public;
    index index.php;

    ssl_certificate ${fullchain};
    ssl_certificate_key ${privkey};

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        fastcgi_split_path_info ^(.+\.php)(/.+)\$;
        fastcgi_pass unix:${php_sock};
        fastcgi_index index.php;
        include /etc/nginx/fastcgi_params;
        fastcgi_param PHP_VALUE "upload_max_filesize=100M \n post_max_size=100M";
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTP_PROXY "";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 16k;
        fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF
    fi

    ln -sf /etc/nginx/sites-available/pterodactyl.conf /etc/nginx/sites-enabled/pterodactyl.conf
    nginx -t && systemctl restart nginx
}

# Safe Laravel User Upsert (guarantees APP_KEY + UUID + handles special chars)
upsert_ptero_user() {
    local u_email="$1"
    local u_user="$2"
    local u_pass="$3"
    local u_admin="$4"
    local u_first="${5:-Admin}"
    local u_last="${6:-User}"

    cd "$PANEL_DIR" || return 1
    ensure_app_key
    chmod -R 775 storage bootstrap/cache 2>/dev/null || true
    chown -R www-data:www-data "$PANEL_DIR" 2>/dev/null || true

    if php artisan p:user:make -n \
        --email="$u_email" \
        --username="$u_user" \
        --password="$u_pass" \
        --admin="$u_admin" \
        --name-first="$u_first" \
        --name-last="$u_last" >/dev/null 2>&1; then
        return 0
    fi

    # Fallback: update existing user or create with valid UUID
    P_EMAIL="$u_email" P_USER="$u_user" P_PASS="$u_pass" P_ADM="$u_admin" P_FIRST="$u_first" P_LAST="$u_last" php -r '
require "vendor/autoload.php";
$app = require_once "bootstrap/app.php";
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();
$u = Pterodactyl\Models\User::where("username", getenv("P_USER"))
    ->orWhere("email", getenv("P_EMAIL"))
    ->first();
if (!$u) {
    $u = new Pterodactyl\Models\User();
    $u->uuid = Ramsey\Uuid\Uuid::uuid4()->toString();
    $u->username = getenv("P_USER");
}
$u->email = getenv("P_EMAIL");
$u->name_first = getenv("P_FIRST");
$u->name_last = getenv("P_LAST");
$u->password = Illuminate\Support\Facades\Hash::make(getenv("P_PASS"));
$u->root_admin = (getenv("P_ADM") === "1");
$u->save();
'
}

# ==========================================================
# FULL SAFETY BACKUP ENGINE
# ==========================================================
backup_panel() {
    print_section "00" "CREATING FULL SAFETY BACKUP"
    if [[ ! -d "$PANEL_DIR" ]]; then
        status_msg "WARN" "Panel directory ${PANEL_DIR} does not exist. Skipping backup."
        return 0
    fi

    mkdir -p "$BACKUP_BASE_DIR"
    local ts
    ts=$(date +%Y%m%d_%H%M%S)

    if [[ -f "$PANEL_DIR/.env" ]]; then
        cp -f "$PANEL_DIR/.env" "${BACKUP_BASE_DIR}/.env.backup_${ts}"
        status_msg "OK" "Backed up .env -> ${BACKUP_BASE_DIR}/.env.backup_${ts}"
    fi

    local db_host="127.0.0.1" db_port="3306" db_name="panel" db_user="pterodactyl" db_pass=""
    if [[ -f "$PANEL_DIR/.env" ]]; then
        db_host=$(grep -E '^DB_HOST=' "$PANEL_DIR/.env" | head -n 1 | cut -d= -f2- | tr -d "\"' ")
        db_port=$(grep -E '^DB_PORT=' "$PANEL_DIR/.env" | head -n 1 | cut -d= -f2- | tr -d "\"' ")
        db_name=$(grep -E '^DB_DATABASE=' "$PANEL_DIR/.env" | head -n 1 | cut -d= -f2- | tr -d "\"' ")
        db_user=$(grep -E '^DB_USERNAME=' "$PANEL_DIR/.env" | head -n 1 | cut -d= -f2- | tr -d "\"' ")
        db_pass=$(grep -E '^DB_PASSWORD=' "$PANEL_DIR/.env" | head -n 1 | cut -d= -f2- | tr -d "\"' ")
    fi
    [[ -z "$db_host" ]] && db_host="127.0.0.1"
    [[ -z "$db_port" ]] && db_port="3306"
    [[ -z "$db_name" ]] && db_name="panel"
    [[ -z "$db_user" ]] && db_user="pterodactyl"

    local dump_cmd=""
    command -v mariadb-dump >/dev/null 2>&1 && dump_cmd="mariadb-dump"
    [[ -z "$dump_cmd" ]] && command -v mysqldump >/dev/null 2>&1 && dump_cmd="mysqldump"

    if [[ -n "$dump_cmd" ]]; then
        local db_file="${BACKUP_BASE_DIR}/pterodactyl_db_${db_name}_${ts}.sql"
        if [[ -n "$db_pass" ]]; then
            MYSQL_PWD="$db_pass" "$dump_cmd" -h "$db_host" -P "$db_port" -u "$db_user" "$db_name" > "$db_file" 2>/dev/null || \
            "$dump_cmd" "$db_name" > "$db_file" 2>/dev/null || true
        else
            "$dump_cmd" "$db_name" > "$db_file" 2>/dev/null || true
        fi
        if [[ -s "$db_file" ]]; then
            gzip -f "$db_file" 2>/dev/null || true
            status_msg "OK" "Database snapshot -> ${db_file}.gz"
        else
            rm -f "$db_file"
            status_msg "WARN" "Database dump empty or skipped."
        fi
    fi

    local file_bak="${BACKUP_BASE_DIR}/panel_files_${ts}.tar.gz"
    run_step 1 1 "Archiving panel files" tar --exclude='./storage/logs/*.log' -czf "$file_bak" -C "$PANEL_DIR" . || true
    status_msg "OK" "Backup stored in ${C}${BACKUP_BASE_DIR}${N}"
}

# ==========================================================
# OPTION [1]: FULL FRESH PTERODACTYL v1.x INSTALLATION
# ==========================================================
install_ptero_v1_pkgs() {
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq || return 1
    apt-get install -y -qq curl wget apt-transport-https ca-certificates gnupg unzip git tar sudo lsb-release jq cron openssl || return 1

    local os_fam
    os_fam=$(lsb_release -is 2>/dev/null | tr '[:upper:]' '[:lower:]' || echo "$SYS_OS_ID")
    mkdir -p --mode=0755 /usr/share/keyrings

    if [[ "$os_fam" == *"ubuntu"* ]]; then
        apt-get install -y -qq software-properties-common || true
        LC_ALL=C.UTF-8 add-apt-repository -y ppa:ondrej/php >/dev/null 2>&1 || true
    elif [[ "$os_fam" == *"debian"* ]]; then
        local code="${SYS_CODENAME:-$(lsb_release -cs 2>/dev/null || echo 'trixie')}"
        if curl -fsSLo /tmp/debsuryorg-archive-keyring.deb https://packages.sury.org/debsuryorg-archive-keyring.deb 2>/dev/null && \
           dpkg -i /tmp/debsuryorg-archive-keyring.deb >/dev/null 2>&1 && \
           [[ -f /usr/share/keyrings/debsuryorg-archive-keyring.gpg ]]; then
            rm -f /tmp/debsuryorg-archive-keyring.deb
            echo "deb [signed-by=/usr/share/keyrings/debsuryorg-archive-keyring.gpg] https://packages.sury.org/php/ ${code} main" > /etc/apt/sources.list.d/sury-php.list
        else
            rm -f /tmp/debsuryorg-archive-keyring.deb
            curl -fsSL https://packages.sury.org/php/apt.gpg | gpg --dearmor --yes -o /usr/share/keyrings/sury-php.gpg 2>/dev/null || true
            echo "deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ ${code} main" > /etc/apt/sources.list.d/sury-php.list
        fi
    fi

    apt-get update -qq || return 1
    if ! apt-cache show "php${PHP_VERSION}-fpm" >/dev/null 2>&1 && apt-cache show php8.2-fpm >/dev/null 2>&1; then
        PHP_VERSION="8.2"
    fi

    apt-get install -y -qq \
        "php${PHP_VERSION}" "php${PHP_VERSION}-cli" "php${PHP_VERSION}-fpm" "php${PHP_VERSION}-common" \
        "php${PHP_VERSION}-mysql" "php${PHP_VERSION}-mbstring" "php${PHP_VERSION}-bcmath" \
        "php${PHP_VERSION}-xml" "php${PHP_VERSION}-zip" "php${PHP_VERSION}-curl" \
        "php${PHP_VERSION}-gd" "php${PHP_VERSION}-intl" \
        mariadb-server nginx redis-server certbot python3-certbot-nginx || return 1

    update-alternatives --set php "/usr/bin/php${PHP_VERSION}" >/dev/null 2>&1 || true
    systemctl enable --now mariadb 2>/dev/null || systemctl enable --now mysql 2>/dev/null || true
    systemctl enable --now redis-server 2>/dev/null || systemctl enable --now redis 2>/dev/null || true
    systemctl enable --now "php${PHP_VERSION}-fpm" nginx cron 2>/dev/null || true

    if ! command -v composer >/dev/null 2>&1; then
        curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer || return 1
    fi
}

install_ptero() {
    show_sub_header "INSTALL PTERODACTYL v1.x (FRESH STACK)" "$G"
    detect_system

    local DOMAIN EMAIL USERNAME PASSWORD DB_NAME DB_USER DB_PASS VER_TAG SSL_TYPE SSL_NAME APP_NAME
    ask_input "Panel Domain / IP" "$DOMAIN_DEFAULT" DOMAIN
    ask_input "Admin Email" "admin@${DOMAIN}" EMAIL
    ask_input "Admin Username" "admin" USERNAME

    while true; do
        ask_input "Admin Password (min 8 chars)" "Admin@12345" PASSWORD
        if [[ ${#PASSWORD} -ge 8 ]]; then
            break
        fi
        status_msg "ERR" "Password must be at least 8 characters! (Current: ${#PASSWORD})"
    done

    ask_input "Database Name" "panel" DB_NAME
    ask_input "Database User" "pterodactyl" DB_USER
    local def_db_pw
    def_db_pw=$(generate_random_password 16)
    ask_input "Database Password" "$def_db_pw" DB_PASS
    ask_input "Panel App Name" "SKA HOST" APP_NAME

    select_v1_version VER_TAG

    if [[ "$DOMAIN" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        status_msg "WARN" "IP address detected — Let's Encrypt requires a domain."
        ask_input "SSL Mode (y=Self-Signed, 0=HTTP Only)" "y" SSL_TYPE
    else
        ask_input "SSL Mode (n=Certbot Let's Encrypt, y=Self-Signed, 0=HTTP Only)" "y" SSL_TYPE
    fi

    case "$SSL_TYPE" in
        y|Y) SSL_TYPE="y"; SSL_NAME="Self-Signed HTTPS" ;;
        n|N) SSL_TYPE="n"; SSL_NAME="Certbot (Let's Encrypt)" ;;
        0)   SSL_TYPE="0"; SSL_NAME="HTTP Only (No SSL)" ;;
        *)   SSL_TYPE="y"; SSL_NAME="Self-Signed HTTPS" ;;
    esac

    # Review Card
    echo ""
    echo -e " ${Y}╔${HR}╗${N}"
    printf " ${Y}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${Y}║${N}\n" "REVIEW INSTALLATION CONFIG" "[ SPARK TECH | SKA ]"
    echo -e " ${Y}╠${HR}╣${N}"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${Y}║${N}\n" "Domain / Host" "$(ascii_clean "$DOMAIN")"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${G}%-52.52s${N}  ${Y}║${N}\n" "Admin Account" "$(ascii_clean "$USERNAME ($EMAIL)")"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${Y}║${N}\n" "Database" "$(ascii_clean "$DB_NAME / $DB_USER")"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}%-52.52s${N}  ${Y}║${N}\n" "Release / SSL" "$(ascii_clean "$VER_TAG | $SSL_NAME")"
    echo -e " ${Y}╚${HR}╝${N}\n"

    echo -ne " ${G}▸ ${W}Start Pterodactyl v1.x installation? ${D}(Y/n)${W}: ${G}"
    read -r conf
    printf "${N}"
    conf=${conf:-y}
    if [[ ! "$conf" =~ ^[Yy]$ ]]; then
        status_msg "INFO" "Installation cancelled."
        pause
        return 0
    fi

    print_section "01" "PACKAGES, PHP ${PHP_VERSION}, MARIADB, REDIS & NGINX"
    run_step 1 6 "Installing PHP ${PHP_VERSION}, MariaDB, Redis, Nginx" install_ptero_v1_pkgs || { pause; return 1; }

    print_section "02" "DOWNLOADING PTERODACTYL v1.x (${VER_TAG})"
    mkdir -p "$PANEL_DIR"
    cd "$PANEL_DIR" || return 1

    local dl_url=""
    if [[ "$VER_TAG" == "latest" ]]; then
        dl_url="https://github.com/${GITHUB_REPO}/releases/latest/download/panel.tar.gz"
    else
        dl_url="https://github.com/${GITHUB_REPO}/releases/download/${VER_TAG}/panel.tar.gz"
    fi

    _download_extract_panel() {
        cd "$PANEL_DIR" || return 1
        rm -f bootstrap/cache/*.php 2>/dev/null || true
        curl -fsSL -o panel.tar.gz "$dl_url" || return 1
        tar -xzf panel.tar.gz || return 1
        rm -f panel.tar.gz
        chmod -R 755 storage/* bootstrap/cache/
    }
    run_step 2 6 "Downloading & extracting ${VER_TAG}" _download_extract_panel || { pause; return 1; }

    print_section "03" "DATABASE, .ENV & COMPOSER DEPENDENCIES"
    _setup_panel_db() {
        local dcmd
        dcmd=$(db_cli)
        local esc_pass="${DB_PASS//\'/\'\'}"
        "$dcmd" -e "CREATE USER IF NOT EXISTS '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${esc_pass}';" || return 1
        "$dcmd" -e "ALTER USER '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${esc_pass}';" 2>/dev/null || true
        "$dcmd" -e "CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`;" || return 1
        "$dcmd" -e "GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'127.0.0.1' WITH GRANT OPTION;" || return 1
        "$dcmd" -e "FLUSH PRIVILEGES;" || return 1
    }
    run_step 3 6 "Creating MariaDB database & user" _setup_panel_db || { pause; return 1; }

    if [[ ! -f "$PANEL_DIR/.env" ]]; then
        if [[ -f "$PANEL_DIR/.env.example" ]]; then
            cp "$PANEL_DIR/.env.example" "$PANEL_DIR/.env"
        else
            curl -fsSL -o "$PANEL_DIR/.env" https://raw.githubusercontent.com/pterodactyl/panel/1.0-develop/.env.example 2>/dev/null || touch "$PANEL_DIR/.env"
        fi
    fi

    local proto="https"
    [[ "$SSL_TYPE" == "0" ]] && proto="http"

    update_env "APP_URL" "${proto}://${DOMAIN}"
    update_env "APP_ENV" "production"
    update_env "APP_ENVIRONMENT_ONLY" "false"
    update_env "RECAPTCHA_ENABLED" "false"
    update_env "APP_NAME" "\"${APP_NAME}\""
    update_env "APP_TIMEZONE" "${SYS_TZ}"
    update_env "DB_CONNECTION" "mysql"
    update_env "DB_HOST" "127.0.0.1"
    update_env "DB_PORT" "3306"
    update_env "DB_DATABASE" "${DB_NAME}"
    update_env "DB_USERNAME" "${DB_USER}"
    update_env "DB_PASSWORD" "\"${DB_PASS}\""
    update_env "CACHE_DRIVER" "redis"
    update_env "SESSION_DRIVER" "redis"
    update_env "QUEUE_CONNECTION" "redis"
    update_env "REDIS_HOST" "127.0.0.1"
    update_env "REDIS_PASSWORD" "null"
    update_env "REDIS_PORT" "6379"

    # Guarantee valid APP_KEY exists BEFORE composer & artisan boot
    ensure_app_key

    _composer_and_migrate() {
        cd "$PANEL_DIR" || return 1
        rm -f bootstrap/cache/config.php
        COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction || return 1
        ensure_app_key
        php artisan migrate --seed --force || return 1
        php artisan p:location:make --short=IN --long='India' >/dev/null 2>&1 || true
    }
    run_step 4 6 "Installing Composer packages & migrations" _composer_and_migrate || { pause; return 1; }

    print_section "04" "QUEUE WORKER, CRONTAB, NGINX & SSL"
    _setup_queue_cron() {
        local cron_cmd="* * * * * /usr/bin/php ${PANEL_DIR}/artisan schedule:run >> /dev/null 2>&1"
        (crontab -l 2>/dev/null | grep -v 'pterodactyl/artisan schedule:run'; echo "$cron_cmd") | crontab -
        cat <<'EOF' > /etc/systemd/system/pteroq.service
[Unit]
Description=Pterodactyl Queue Worker
After=redis-server.service

[Service]
User=www-data
Group=www-data
Restart=always
ExecStart=/usr/bin/php /var/www/pterodactyl/artisan queue:work --queue=high,standard,low --sleep=3 --tries=3
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF
        systemctl daemon-reload && systemctl enable --now pteroq.service && systemctl restart pteroq.service
    }
    run_step 5 6 "Setting up pteroq.service & crontab" _setup_queue_cron || { pause; return 1; }

    mkdir -p /etc/certs/panel
    local cert_full="/etc/certs/panel/fullchain.pem"
    local cert_key="/etc/certs/panel/privkey.pem"

    if [[ "$SSL_TYPE" == "n" ]]; then
        write_panel_nginx_conf "$DOMAIN" "http" >/dev/null 2>&1 || true
        if certbot certonly --nginx --non-interactive --agree-tos --email "$EMAIL" -d "$DOMAIN" >/dev/null 2>&1 && \
           [[ -f "/etc/letsencrypt/live/${DOMAIN}/fullchain.pem" ]]; then
            ln -sf "/etc/letsencrypt/live/${DOMAIN}/fullchain.pem" "$cert_full"
            ln -sf "/etc/letsencrypt/live/${DOMAIN}/privkey.pem" "$cert_key"
            status_msg "OK" "Let's Encrypt SSL obtained for ${DOMAIN}"
        else
            status_msg "WARN" "Certbot failed — falling back to Self-Signed SSL."
            SSL_TYPE="y"
            SSL_NAME="Self-Signed HTTPS"
        fi
    fi

    if [[ "$SSL_TYPE" == "y" ]]; then
        openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
            -subj "/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${DOMAIN}" \
            -keyout "$cert_key" -out "$cert_full" >/dev/null 2>&1
    fi

    _finalize_web_and_admin() {
        if [[ "$SSL_TYPE" == "0" ]]; then
            write_panel_nginx_conf "$DOMAIN" "http" || return 1
        else
            write_panel_nginx_conf "$DOMAIN" "ssl" "$cert_full" "$cert_key" || return 1
        fi
        cd "$PANEL_DIR" || return 1
        ensure_app_key
        rm -f bootstrap/cache/config.php
        php artisan view:clear >/dev/null 2>&1 || true
        php artisan config:clear >/dev/null 2>&1 || true
        php artisan cache:clear >/dev/null 2>&1 || true
        php artisan config:cache >/dev/null 2>&1 || true
        chown -R www-data:www-data "$PANEL_DIR"
        chmod -R 775 "$PANEL_DIR/storage" "$PANEL_DIR/bootstrap/cache"
        php artisan queue:restart >/dev/null 2>&1 || true
        upsert_ptero_user "$EMAIL" "$USERNAME" "$PASSWORD" "1" "Admin" "User"
    }

    local mode_lbl="HTTPS"
    [[ "$SSL_TYPE" == "0" ]] && mode_lbl="HTTP"
    run_step 6 6 "Configuring Nginx (${mode_lbl}) & admin user" _finalize_web_and_admin || {
        status_msg "WARN" "Nginx or admin user creation reported an error — check details above."
    }

    local final_url="${proto}://${DOMAIN}"
    cat <<EOF > "$CRED_FILE"
========================================
 PTERO V1 INSTALLATION DETAILS
 Date: $(date)
========================================
Panel URL:     ${final_url}
Admin Email:   ${EMAIL}
Admin User:    ${USERNAME}
Admin Pass:    ${PASSWORD}

Database Name: ${DB_NAME}
Database User: ${DB_USER}
Database Pass: ${DB_PASS}
========================================
EOF
    chmod 600 "$CRED_FILE"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45.45s${N}${M}${BOLD}%23.23s${N}  ${G}║${N}\n" "PTERO V1 INSTALLATION COMPLETE" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${G}${BOLD}%-52.52s${N}  ${G}║${N}\n" "Panel URL" "$(ascii_clean "$final_url")"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${G}║${N}\n" "Admin User" "$(ascii_clean "$USERNAME")"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${Y}%-52.52s${N}  ${G}║${N}\n" "Admin Pass" "$(ascii_clean "$PASSWORD")"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}%-52.52s${N}  ${G}║${N}\n" "Credentials" "$CRED_FILE"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
    pause
}

# ==========================================================
# OPTION [2]: USER MANAGEMENT
# ==========================================================
create_user() {
    show_sub_header "USER MANAGEMENT" "$G"

    if [[ ! -d "$PANEL_DIR" || ! -f "$PANEL_DIR/.env" ]]; then
        status_msg "ERR" "Panel not found at ${PANEL_DIR}. Install Pterodactyl v1 first."
        pause
        return 1
    fi

    ensure_app_key

    echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Custom User Create${N}        ${D}(Interactive p:user:make)${N}"
    echo -e "  ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Auto Create Admin User${N}    ${D}(Random clean credentials)${N}"
    echo -e "  ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Reset Existing Password${N}   ${D}(By username or email)${N}"
    echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

    echo -ne " ${C}▸ ${W}Choose option ${D}[0-3]${W}: ${C}"
    read -r choice
    printf "${N}"

    cd "$PANEL_DIR" || return 1

    case "$choice" in
        1)
            echo ""
            status_msg "INFO" "Launching interactive Pterodactyl user creator..."
            php artisan p:user:make
            ;;
        2)
            local r_user="admin_$(openssl rand -hex 2)"
            local r_pass="Adm@$(generate_random_password 12)"
            local r_email="${r_user}@panel.local"
            status_msg "WAIT" "Creating auto admin user..."
            if upsert_ptero_user "$r_email" "$r_user" "$r_pass" "1" "Admin" "Auto"; then
                echo ""
                status_msg "OK" "Auto Admin User Created!"
                echo -e "   ${D}Username :${N} ${G}${BOLD}${r_user}${N}"
                echo -e "   ${D}Password :${N} ${G}${BOLD}${r_pass}${N}"
                echo -e "   ${D}Email    :${N} ${W}${r_email}${N}"
            else
                status_msg "ERR" "Failed to create auto admin user."
            fi
            ;;
        3)
            echo ""
            local target_u new_pw
            ask_input "Username or Email to reset" "admin" target_u
            while true; do
                ask_input "New Password (min 8 chars)" "Admin@12345" new_pw
                [[ ${#new_pw} -ge 8 ]] && break
                status_msg "ERR" "Password must be at least 8 characters! (Current: ${#new_pw})"
            done
            if T_USER="$target_u" T_PASS="$new_pw" php -r '
require "vendor/autoload.php";
$app = require_once "bootstrap/app.php";
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();
$u = Pterodactyl\Models\User::where("username", getenv("T_USER"))->orWhere("email", getenv("T_USER"))->first();
if ($u) { $u->password = Illuminate\Support\Facades\Hash::make(getenv("T_PASS")); $u->save(); echo "SUCCESS"; }
' 2>/dev/null | grep -q "SUCCESS"; then
                status_msg "OK" "Password updated for '${W}${target_u}${N}'!"
            else
                status_msg "ERR" "User '${target_u}' not found."
            fi
            ;;
        0|q|Q) return 0 ;;
        *) status_msg "ERR" "Invalid option." ;;
    esac
    pause
}

# ==========================================================
# OPTION [3]: SAFE PANEL UPDATE (STABLE v1.x)
# ==========================================================
update_panel() {
    show_sub_header "UPDATE PTERODACTYL PANEL (v1.x STABLE)" "$Y"

    if [[ ! -d "$PANEL_DIR" || ! -f "$PANEL_DIR/.env" ]]; then
        status_msg "ERR" "Panel not found at ${PANEL_DIR}."
        pause
        return 1
    fi

    local selected_tag=""
    select_v1_version selected_tag

    echo -ne "\n ${Y}▸ ${W}Backup & update panel to ${C}${selected_tag}${W}? ${D}(Y/n)${W}: ${G}"
    read -r conf
    printf "${N}"
    conf=${conf:-y}
    if [[ ! "$conf" =~ ^[Yy]$ ]]; then
        status_msg "INFO" "Update cancelled."
        pause
        return 0
    fi

    backup_panel

    cd "$PANEL_DIR" || return 1
    php artisan down >/dev/null 2>&1 || touch storage/framework/down 2>/dev/null || true

    local dl_url=""
    if [[ "$selected_tag" == "latest" ]]; then
        dl_url="https://github.com/${GITHUB_REPO}/releases/latest/download/panel.tar.gz"
    else
        dl_url="https://github.com/${GITHUB_REPO}/releases/download/${selected_tag}/panel.tar.gz"
    fi
    local tmp_tar="/tmp/pterodactyl_v1_${selected_tag}.tar.gz"

    run_step 1 4 "Downloading ${selected_tag} archive" bash -c "
        curl -fsSL -o '${tmp_tar}' '${dl_url}' && tar -tzf '${tmp_tar}' >/dev/null 2>&1
    " || {
        php artisan up >/dev/null 2>&1 || rm -f storage/framework/down 2>/dev/null || true
        pause
        return 1
    }

    run_step 2 4 "Extracting update & preserving .env" bash -c "
        MID=\$(date +%s)
        cp '${PANEL_DIR}/.env' \"/tmp/env_\${MID}\"
        rm -f '${PANEL_DIR}/bootstrap/cache/'*.php 2>/dev/null || true
        tar -xzf '${tmp_tar}' -C '${PANEL_DIR}' && rm -f '${tmp_tar}'
        cp \"/tmp/env_\${MID}\" '${PANEL_DIR}/.env'
        rm -f \"/tmp/env_\${MID}\"
        chmod -R 755 '${PANEL_DIR}/storage/'* '${PANEL_DIR}/bootstrap/cache/'
    " || {
        php artisan up >/dev/null 2>&1 || rm -f storage/framework/down 2>/dev/null || true
        pause
        return 1
    }

    ensure_app_key

    run_step 3 4 "Updating Composer & running migrations" bash -c "
        cd '${PANEL_DIR}' &&
        export COMPOSER_ALLOW_SUPERUSER=1
        composer install --no-dev --optimize-autoloader --no-interaction &&
        php artisan view:clear 2>/dev/null || true
        php artisan config:clear 2>/dev/null || true
        php artisan cache:clear 2>/dev/null || true
        php artisan migrate --seed --force &&
        php artisan config:cache 2>/dev/null || true
    " || true

    run_step 4 4 "Restoring permissions & restarting queue" bash -c "
        chown -R www-data:www-data '${PANEL_DIR}'
        chmod -R 775 '${PANEL_DIR}/storage' '${PANEL_DIR}/bootstrap/cache'
        cd '${PANEL_DIR}' && php artisan queue:restart 2>/dev/null || true
        systemctl restart pteroq.service 2>/dev/null || true
        systemctl restart 'php${PHP_VERSION}-fpm' 2>/dev/null || true
        nginx -t 2>/dev/null && systemctl restart nginx 2>/dev/null || true
        cd '${PANEL_DIR}' && (php artisan up 2>/dev/null || rm -f storage/framework/down 2>/dev/null || true)
    " || true

    echo ""
    status_msg "OK" "Panel updated cleanly to ${C}${selected_tag}${N}!"
    pause
}

# ==========================================================
# OPTION [4]: DOMAIN, NGINX & SSL CONFIGURATOR
# ==========================================================
domain_ssl_menu() {
    while true; do
        show_sub_header "DOMAIN, NGINX & SSL CONFIGURATOR" "$C"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Configure Nginx with SSL (HTTPS)${N}   ${D}(Let's Encrypt / Self-Signed)${N}"
        echo -e "  ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Configure Nginx without SSL (HTTP)${N} ${D}(Port 80 Only)${N}"
        echo -e "  ${C}${BOLD}[3]${N} ${C}▸${N} ${W}Auto SSL Generator (Certbot)${N}       ${D}(Live HTTPS + Redirect)${N}"
        echo -e "  ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Quick Change Panel Domain / URL${N}    ${D}(Update .env & Nginx)${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose option ${D}[0-4]${W}: ${C}"
        read -r ssl_opt
        printf "${N}"

        case "$ssl_opt" in
            1)
                [[ ! -d "$PANEL_DIR" ]] && { status_msg "ERR" "Panel not found at ${PANEL_DIR}"; pause; continue; }
                echo ""
                local dom ssl_path fullchain privkey
                ask_input "Panel Domain" "$DOMAIN_DEFAULT" dom
                echo -e "   ${D}y = Let's Encrypt (/etc/letsencrypt/live/${dom})${N}"
                echo -e "   ${D}n = Local Self-Signed (/etc/certs/panel)${N}"
                ask_input "Use Let's Encrypt path? (y/n)" "n" ssl_path
                if [[ "$ssl_path" =~ ^[Yy]$ ]]; then
                    fullchain="/etc/letsencrypt/live/${dom}/fullchain.pem"
                    privkey="/etc/letsencrypt/live/${dom}/privkey.pem"
                else
                    mkdir -p /etc/certs/panel
                    fullchain="/etc/certs/panel/fullchain.pem"
                    privkey="/etc/certs/panel/privkey.pem"
                    openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
                        -subj "/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${dom}" \
                        -keyout "$privkey" -out "$fullchain" >/dev/null 2>&1
                fi
                update_env "APP_URL" "https://${dom}"
                if write_panel_nginx_conf "$dom" "ssl" "$fullchain" "$privkey"; then
                    cd "$PANEL_DIR" && php artisan config:clear >/dev/null 2>&1 && php artisan config:cache >/dev/null 2>&1 || true
                    status_msg "OK" "HTTPS configured: ${G}https://${dom}${N}"
                else
                    status_msg "ERR" "Nginx test failed. Verify certificate paths exist."
                fi
                pause
                ;;
            2)
                [[ ! -d "$PANEL_DIR" ]] && { status_msg "ERR" "Panel not found at ${PANEL_DIR}"; pause; continue; }
                echo ""
                local dom
                ask_input "Panel Domain / IP" "$DOMAIN_DEFAULT" dom
                update_env "APP_URL" "http://${dom}"
                if write_panel_nginx_conf "$dom" "http"; then
                    cd "$PANEL_DIR" && php artisan config:clear >/dev/null 2>&1 && php artisan config:cache >/dev/null 2>&1 || true
                    status_msg "OK" "HTTP configured: ${Y}http://${dom}${N}"
                else
                    status_msg "ERR" "Nginx configuration failed."
                fi
                pause
                ;;
            3)
                echo ""
                local dom email
                ask_input "Domain for Certbot SSL" "$DOMAIN_DEFAULT" dom
                ask_input "Email for Let's Encrypt" "admin@${dom}" email
                run_step 1 2 "Installing Certbot + Nginx plugin" bash -c 'DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq certbot python3-certbot-nginx' || { pause; continue; }
                echo ""
                if certbot --nginx -d "$dom" --non-interactive --agree-tos -m "$email" --redirect; then
                    [[ -f "$PANEL_DIR/.env" ]] && update_env "APP_URL" "https://${dom}"
                    status_msg "OK" "SSL installed & HTTPS redirect active: ${G}https://${dom}${N}"
                else
                    status_msg "ERR" "Certbot failed. Ensure DNS A-record points to ${SYS_IP}."
                fi
                pause
                ;;
            4)
                [[ ! -f "$PANEL_DIR/.env" ]] && { status_msg "ERR" "Panel .env not found."; pause; continue; }
                echo ""
                local new_dom
                ask_input "New Panel Domain" "$DOMAIN_DEFAULT" new_dom
                update_env "APP_URL" "https://${new_dom}"
                if [[ -f /etc/nginx/sites-available/pterodactyl.conf ]]; then
                    sed -i "s|server_name .*;|server_name ${new_dom};|g" /etc/nginx/sites-available/pterodactyl.conf
                    nginx -t && systemctl restart nginx
                fi
                cd "$PANEL_DIR" && php artisan config:clear >/dev/null 2>&1 && php artisan config:cache >/dev/null 2>&1 || true
                status_msg "OK" "Panel URL updated to ${C}https://${new_dom}${N}"
                pause
                ;;
            0|q|Q) return 0 ;;
            *) status_msg "ERR" "Invalid choice."; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# OPTION [5]: SERVICE CONTROL, REPAIR, LOGS & BACKUP
# ==========================================================
service_control() {
    while true; do
        show_sub_header "SERVICE CONTROL, REPAIR & BACKUP" "$V"

        echo -e "  ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Restart All Services${N}       ${D}(Nginx, MariaDB, PHP, Redis, Queue)${N}"
        echo -e "  ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Fix Panel Permissions${N}      ${D}(chown www-data & chmod 775)${N}"
        echo -e "  ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Clear & Rebuild Caches${N}     ${D}(APP_KEY Fix / Config / Queue)${N}"
        echo -e "  ${M}${BOLD}[4]${N} ${M}▸${N} ${W}Live Laravel Logs${N}          ${D}(Ctrl+C returns to menu)${N}"
        echo -e "  ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Create Full Safety Backup${N}  ${D}(Database + .env + Panel Files)${N}"
        echo -e "  ${G}${BOLD}[6]${N} ${G}▸${N} ${W}Quick Diagnostics${N}          ${D}(PHP, Nginx, DB, Redis, Queue)${N}"
        echo -e "  ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Back to Main Menu${N}\n"

        echo -ne " ${C}▸ ${W}Choose option ${D}[0-6]${W}: ${C}"
        read -r s_opt
        printf "${N}"

        case "$s_opt" in
            1)
                echo ""
                run_step 1 1 "Restarting Nginx, DB, PHP, Redis, Queue" bash -c "
                    systemctl daemon-reload 2>/dev/null || true
                    systemctl restart redis-server 2>/dev/null || systemctl restart redis 2>/dev/null || true
                    systemctl restart mariadb 2>/dev/null || systemctl restart mysql 2>/dev/null || true
                    systemctl restart 'php${PHP_VERSION}-fpm' 2>/dev/null || true
                    nginx -t 2>/dev/null && systemctl restart nginx 2>/dev/null || true
                    systemctl restart pteroq.service 2>/dev/null || true
                "
                pause
                ;;
            2)
                echo ""
                chmod -R 775 "$PANEL_DIR/storage" "$PANEL_DIR/bootstrap/cache" 2>/dev/null || true
                chown -R www-data:www-data "$PANEL_DIR" 2>/dev/null || true
                status_msg "OK" "Permissions fixed (www-data:www-data, storage 775)."
                pause
                ;;
            3)
                echo ""
                ensure_app_key
                run_step 1 1 "Refreshing Laravel caches" bash -c "
                    cd '${PANEL_DIR}' &&
                    rm -f bootstrap/cache/config.php bootstrap/cache/services.php &&
                    php artisan view:clear 2>/dev/null || true
                    php artisan config:clear 2>/dev/null || true
                    php artisan cache:clear 2>/dev/null || true
                    php artisan route:clear 2>/dev/null || true
                    php artisan config:cache 2>/dev/null || true
                    php artisan queue:restart 2>/dev/null || true
                "
                pause
                ;;
            4)
                local latest_log
                latest_log=$(ls -t "$PANEL_DIR/storage/logs/laravel-"*.log 2>/dev/null | head -n 1 || true)
                if [[ -n "$latest_log" ]]; then
                    echo -e "\n ${D}Streaming ${latest_log} — press Ctrl+C to return...${N}\n"
                    ( trap 'exit 0' INT; tail -n 40 -f "$latest_log" )
                else
                    status_msg "INFO" "No Laravel log files found yet."
                    pause
                fi
                ;;
            5)
                backup_panel
                pause
                ;;
            6)
                echo ""
                local key_st="${R}Missing${N}"
                if [[ -f "$PANEL_DIR/.env" ]] && grep -qE '^APP_KEY=.{20,}' "$PANEL_DIR/.env" 2>/dev/null; then
                    key_st="${G}Valid${N}"
                fi
                echo -e " ${C}▸${N} ${D}PHP Version :${N} ${W}${PHP_VERSION}${N}"
                echo -e " ${C}▸${N} ${D}APP_KEY     :${N} ${key_st}"
                echo -e " ${C}▸${N} ${D}Nginx Test  :${N} $(nginx -t >/dev/null 2>&1 && echo -e "${G}OK${N}" || echo -e "${R}Error${N}")"
                echo -e " ${C}▸${N} ${D}MariaDB     :${N} $(systemctl is-active mariadb 2>/dev/null || systemctl is-active mysql 2>/dev/null || echo 'inactive')"
                echo -e " ${C}▸${N} ${D}Redis       :${N} $(systemctl is-active redis-server 2>/dev/null || systemctl is-active redis 2>/dev/null || echo 'inactive')"
                echo -e " ${C}▸${N} ${D}pteroq      :${N} $(systemctl is-active pteroq 2>/dev/null || echo 'inactive')"
                echo -e " ${C}▸${N} ${D}Panel Dir   :${N} $([[ -f "$PANEL_DIR/artisan" ]] && echo -e "${G}Valid (${PANEL_VER})${N}" || echo -e "${R}Not Installed${N}")"
                pause
                ;;
            0|q|Q) return 0 ;;
            *) status_msg "ERR" "Invalid choice."; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# OPTION [6]: PHPMYADMIN INSTALLER (BUILT-IN)
# ==========================================================
phpmyadmin_menu() {
    show_sub_header "PHPMYADMIN INSTALLER" "$B"

    local PMA_DIR="/var/www/phpmyadmin"
    local PMA_SSL="/etc/certs/phpMyAdmin"
    local PMA_DOMAIN PMA_DB PMA_USER PMA_PASS

    ask_input "phpMyAdmin Domain" "pma.${DOMAIN_DEFAULT}" PMA_DOMAIN
    ask_input "Database Name" "phpmyadmin" PMA_DB
    ask_input "Database User" "phpmyadmin" PMA_USER
    local def_pma_pw
    def_pma_pw=$(generate_random_password 14)
    ask_input "Database Password" "$def_pma_pw" PMA_PASS

    echo ""
    echo -e " ${Y}╔${HR}╗${N}"
    printf " ${Y}║${N}  ${M}◈${N}  ${W}${BOLD}%-44.44s${N}${D}%24.24s${N}  ${Y}║${N}\n" "REVIEW PHPMYADMIN CONFIG" "[ SPARK TECH | SKA ]"
    echo -e " ${Y}╠${HR}╣${N}"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${Y}║${N}\n" "Domain" "$(ascii_clean "$PMA_DOMAIN")"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${Y}║${N}\n" "Database" "$(ascii_clean "$PMA_DB")"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${G}%-52.52s${N}  ${Y}║${N}\n" "DB User" "$(ascii_clean "$PMA_USER")"
    printf " ${Y}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${Y}%-52.52s${N}  ${Y}║${N}\n" "DB Pass" "$(ascii_clean "$PMA_PASS")"
    echo -e " ${Y}╚${HR}╝${N}\n"

    echo -ne " ${G}▸ ${W}Start phpMyAdmin installation? ${D}(Y/n)${W}: ${G}"
    read -r conf
    printf "${N}"
    conf=${conf:-y}
    if [[ ! "$conf" =~ ^[Yy]$ ]]; then
        status_msg "INFO" "Cancelled."
        pause
        return 0
    fi

    run_step 1 4 "Installing web & PHP dependencies" bash -c '
        DEBIAN_FRONTEND=noninteractive apt-get update -qq &&
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq wget tar nginx openssl php-fpm php-mysql php-mbstring
    ' || { pause; return 1; }

    local blowfish
    blowfish=$(generate_random_password 32)
    run_step 2 4 "Downloading & configuring phpMyAdmin" bash -c "
        mkdir -p '${PMA_DIR}/tmp' && cd '${PMA_DIR}' &&
        wget -q -O phpMyAdmin.tar.gz https://www.phpmyadmin.net/downloads/phpMyAdmin-latest-english.tar.gz &&
        tar -xzf phpMyAdmin.tar.gz &&
        PMA_SUB=\$(find . -maxdepth 1 -type d -name 'phpMyAdmin-*-english' | head -n 1) &&
        cp -rf \"\${PMA_SUB}\"/* . && rm -rf \"\${PMA_SUB}\" phpMyAdmin.tar.gz &&
        cp -f config.sample.inc.php config.inc.php &&
        sed -i \"s|blowfish_secret'\] = ''|blowfish_secret'] = '${blowfish}'|\" config.inc.php &&
        chown -R www-data:www-data '${PMA_DIR}' && chmod -R 755 '${PMA_DIR}' && chmod 775 '${PMA_DIR}/tmp'
    " || { pause; return 1; }

    _setup_pma_db_ssl() {
        local dcmd
        dcmd=$(db_cli)
        local esc_pass="${PMA_PASS//\'/\'\'}"
        "$dcmd" -e "CREATE USER IF NOT EXISTS '${PMA_USER}'@'127.0.0.1' IDENTIFIED BY '${esc_pass}';" || return 1
        "$dcmd" -e "CREATE DATABASE IF NOT EXISTS \`${PMA_DB}\`;" || return 1
        "$dcmd" -e "GRANT ALL PRIVILEGES ON \`${PMA_DB}\`.* TO '${PMA_USER}'@'127.0.0.1' WITH GRANT OPTION;" || return 1
        "$dcmd" -e "FLUSH PRIVILEGES;" || return 1
        mkdir -p "$PMA_SSL"
        openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
            -subj "/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${PMA_DOMAIN}" \
            -keyout "${PMA_SSL}/privkey.pem" -out "${PMA_SSL}/fullchain.pem"
    }
    run_step 3 4 "Creating MariaDB user & SSL cert" _setup_pma_db_ssl || { pause; return 1; }

    local php_sock h2_block
    php_sock=$(detect_php_socket)
    h2_block=$(nginx_http2_lines)

    cat <<EOF > /etc/nginx/sites-available/phpmyadmin.conf
server {
    listen 80;
    server_name ${PMA_DOMAIN};
    return 301 https://\$server_name\$request_uri;
}

server {
    ${h2_block}
    server_name ${PMA_DOMAIN};

    root ${PMA_DIR};
    index index.php;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

    ssl_certificate ${PMA_SSL}/fullchain.pem;
    ssl_certificate_key ${PMA_SSL}/privkey.pem;
    ssl_session_cache shared:SSL:10m;
    ssl_protocols TLSv1.2 TLSv1.3;

    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header X-Robots-Tag none;
    add_header X-Frame-Options DENY;
    add_header Referrer-Policy same-origin;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        fastcgi_split_path_info ^(.+\.php)(/.+)\$;
        fastcgi_pass unix:${php_sock};
        fastcgi_index index.php;
        include fastcgi_params;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param PHP_VALUE "upload_max_filesize=100M \n post_max_size=100M";
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
        fastcgi_intercept_errors off;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF

    ln -sf /etc/nginx/sites-available/phpmyadmin.conf /etc/nginx/sites-enabled/phpmyadmin.conf
    run_step 4 4 "Testing & reloading Nginx" bash -c 'nginx -t && systemctl restart nginx' || { pause; return 1; }

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    printf " ${G}║${N}  ${G}${BOLD}✓  %-45.45s${N}${M}${BOLD}%23.23s${N}  ${G}║${N}\n" "PHPMYADMIN DEPLOYMENT COMPLETE" "SPARK TECH | SKA"
    echo -e " ${G}╠${HR}╣${N}"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${G}${BOLD}%-52.52s${N}  ${G}║${N}\n" "URL" "$(ascii_clean "https://${PMA_DOMAIN}")"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${W}%-52.52s${N}  ${G}║${N}\n" "Database" "$(ascii_clean "$PMA_DB")"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${C}%-52.52s${N}  ${G}║${N}\n" "Username" "$(ascii_clean "$PMA_USER")"
    printf " ${G}║${N}  ${C}▸${N} ${D}%-14.14s :${N} ${Y}%-52.52s${N}  ${G}║${N}\n" "Password" "$(ascii_clean "$PMA_PASS")"
    echo -e " ${G}╚${HR}╝${N}"
    pause
}

# ==========================================================
# OPTION [7]: VIEW SAVED CREDENTIALS
# ==========================================================
view_credentials() {
    show_sub_header "SAVED CREDENTIALS" "$Y"
    if [[ -f "$CRED_FILE" ]]; then
        cat "$CRED_FILE"
    elif [[ -f "$PANEL_DIR/.env" ]]; then
        echo -e " ${C}▸ Extracted from ${PANEL_DIR}/.env:${N}\n"
        grep -E '^(APP_URL|DB_HOST|DB_DATABASE|DB_USERNAME|DB_PASSWORD)=' "$PANEL_DIR/.env" | sed 's/^/   /'
    else
        status_msg "WARN" "No credentials file or .env found."
    fi
    pause
}

# ==========================================================
# OPTION [8]: UNINSTALL PTERODACTYL PANEL (WINGS SAFE)
# ==========================================================
uninstall_ptero() {
    show_sub_header "UNINSTALL PTERODACTYL PANEL" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Removes ${PANEL_DIR} and auto-detected MariaDB database/user${N}"
    echo -e " ${W}▸ Removes pteroq.service, cronjob, Nginx config & /etc/certs/panel${N}"
    echo -e " ${G}▸ Wings daemon & game servers will NOT be touched${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        status_msg "INFO" "Uninstall cancelled."
        pause
        return 0
    fi

    local db_name="panel" db_user="pterodactyl"
    if [[ -f "$PANEL_DIR/.env" ]]; then
        db_name=$(grep '^DB_DATABASE=' "$PANEL_DIR/.env" | head -n 1 | cut -d'=' -f2- | tr -d "\"' ")
        db_user=$(grep '^DB_USERNAME=' "$PANEL_DIR/.env" | head -n 1 | cut -d'=' -f2- | tr -d "\"' ")
        [[ -z "$db_name" ]] && db_name="panel"
        [[ -z "$db_user" ]] && db_user="pterodactyl"
    fi

    echo ""
    run_step 1 4 "Stopping pteroq & removing cronjob" bash -c '
        systemctl stop pteroq.service 2>/dev/null || true
        systemctl disable pteroq.service 2>/dev/null || true
        rm -f /etc/systemd/system/pteroq.service
        systemctl daemon-reload 2>/dev/null || true
        (crontab -l 2>/dev/null | grep -v "pterodactyl/artisan schedule:run") | crontab - 2>/dev/null || true
    '
    run_step 2 4 "Removing panel files & SSL certs" rm -rf "$PANEL_DIR" /etc/certs/panel
    run_step 3 4 "Dropping database (${db_name})" bash -c "
        mariadb -e \"DROP DATABASE IF EXISTS \\\`${db_name}\\\`;\" 2>/dev/null || mysql -e \"DROP DATABASE IF EXISTS \\\`${db_name}\\\`;\" 2>/dev/null || true
        mariadb -e \"DROP USER IF EXISTS '${db_user}'@'127.0.0.1'; DROP USER IF EXISTS '${db_user}'@'localhost'; FLUSH PRIVILEGES;\" 2>/dev/null || true
    "
    run_step 4 4 "Cleaning Nginx panel config" bash -c '
        rm -f /etc/nginx/sites-enabled/pterodactyl.conf /etc/nginx/sites-available/pterodactyl.conf
        nginx -t 2>/dev/null && systemctl reload nginx 2>/dev/null || true
    '

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ UNINSTALL COMPLETE${N} ${D}│${N} ${W}Cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
    pause
}

# Exit Animation (Exact 75-char inner width)
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    echo -e " ${M}║                               ${W}${BOLD}✦  GOODBYE  ✦${N}                               ${M}║${N}"
    echo -e " ${M}╠${HR}╣${N}"
    echo -e " ${M}║              ${C}Thank you for using ${W}${BOLD}PTERO V1 ${M}|${W} SPARK TECH | SKA${N}              ${M}║${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down PTERO V1 Control Center safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# CLI FLAGS & MAIN INTERACTIVE LOOP
# ==========================================================
detect_system

case "${1:-}" in
    --install|install|-i) install_ptero; exit $? ;;
    --update|update|-u) update_panel; exit $? ;;
    --backup|backup|-b) backup_panel; exit $? ;;
    --user|user) create_user; exit $? ;;
esac

startup_animation

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}PTERO V1${N}${C}]═[${D}SELECT 0-8${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r choice
    printf "${N}"

    case "$choice" in
        1) transition_anim "Opening Pterodactyl v1.x Installer"; install_ptero ;;
        2) transition_anim "Opening User Manager"; create_user ;;
        3) transition_anim "Opening Stable v1.x Updater"; update_panel ;;
        4) transition_anim "Opening Domain & SSL Configurator"; domain_ssl_menu ;;
        5) transition_anim "Opening Service Control & Repair"; service_control ;;
        6) transition_anim "Opening phpMyAdmin Installer"; phpmyadmin_menu ;;
        7) transition_anim "Loading Saved Credentials"; view_credentials ;;
        8) transition_anim "Opening Panel Uninstaller"; uninstall_ptero ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-8.${N}"
            sleep 0.9
            ;;
    esac
done
