#!/usr/bin/env bash
# ==============================================================================
#  CONVOY PANEL AUTO INSTALLER & MANAGER — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_convoy_$$.log"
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
BOX_W=75
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
THIN=$(printf '─%.0s' $(seq 1 71))
LINE=$(printf '─%.0s' $(seq 1 "$BOX_W"))

# Global Configuration
PANEL_DIR="/var/www/convoy"
CRED_FILE="/root/convoy_credentials.txt"
RELEASE_URL="https://github.com/ConvoyPanel/panel/releases/latest/download/panel.tar.gz"
APP_URL=""
APP_DOMAIN=""
DB_PASS=""
DB_ROOT_PASS=""
COMPOSE_CMD=()

# Cached Telemetry
SYS_OS=""
SYS_RAM=""
SYS_IP=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

# Exact UTF-8 visual width box row (zero border drift)
box_row() {
    local col="$1"
    local content="$2"
    local plain len pad
    plain=$(printf '%b' "$content" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
    len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m)
    len=${len// /}
    pad=$((BOX_W - 2 - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

# Root Verification
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_row "$R" "${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}Please run as root: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

# Live System Telemetry
get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(ascii_clean "${NAME:-Linux}")
        SYS_OS="${SYS_OS%% *}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS="${SYS_OS} ${VERSION_ID}"
    else
        SYS_OS="Linux"
    fi
    SYS_OS="${SYS_OS:0:14}"

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_RAM="${SYS_RAM:0:12}"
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
    local fbar="" ebar=""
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
        echo -e "\n ${R}▸ Error Details:${N}"
        if [[ -s "$TMP_LOG" ]]; then
            tail -n 18 "$TMP_LOG" | sed "s/^/   /"
        else
            echo "   Command exited with status ${rc} (no output captured)."
        fi
        echo ""
        return "$rc"
    fi
}

print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

# Startup Splash Animation (CONVOY PANEL Logo — Exact 75-char inner box)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_empty "$C"
    box_row "$C" "       ${M}${BOLD}█▀▀╗ █▀█╗ █▄ █╗ █ █╗ █▀█╗ █ █╗${N}   ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}"
    box_row "$C" "       ${V}${BOLD}█╔═╝ █ █║ █ ▀█║ █ █║ █ █║ ▀█╔╝${N}   ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╝ █║  ${N}"
    box_row "$C" "       ${B}${BOLD}▀▀▀╝ ▀▀▀╝ ▀  ▀╝ ▀▄▀╝ ▀▀▀╝  ▀╝ ${N}   ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "      ${M}✦${N}  ${W}${BOLD}CONVOY PANEL MANAGER${N}  ${C}|${N}  ${W}DOCKER SUITE${N}  ${C}|${N}  ${Y}${BOLD}SPARK TECH | SKA${N}  ${M}✦${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    local width=42
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    for ((p=0; p<=100; p+=5)); do
        local filled=$((width * p / 100))
        local empty=$((width - filled))
        local fbar="" ebar=""
        for ((i=0; i<filled; i++)); do fbar+="█"; done
        for ((i=0; i<empty; i++)); do ebar+="░"; done
        local sidx=$(( (p / 5) % ${#spin[@]} ))
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Convoy Panel Manager...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!             ${N}\n" "$(printf '█%.0s' {1..42})"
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
    box_row "$M" "       ${C}${BOLD}█▀▀╗ █▀█╗ █▄ █╗ █ █╗ █▀█╗ █ █╗${N}   ${W}${BOLD}█▀█╗ ▄▀█╗ █▄ █╗ █▀▀╗ █╗  ${N}"
    box_row "$M" "       ${V}${BOLD}█╔═╝ █ █║ █ ▀█║ █ █║ █ █║ ▀█╔╝${N}   ${C}${BOLD}█▀▀╝ █▀█║ █ ▀█║ █▀▀╝ █║  ${N}"
    box_row "$M" "       ${B}${BOLD}▀▀▀╝ ▀▀▀╝ ▀  ▀╝ ▀▄▀╝ ▀▀▀╝  ▀╝ ${N}   ${D}${BOLD}▀╝   ▀ ▀╝ ▀  ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${G}● ONLINE${N} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

# Main Menu
show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'CONVOY PANEL MANAGER')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install Convoy Panel')${N}${D}$(printf '%26.26s' 'Docker + Compose Auto')${N}"
    box_row "$C" " ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Update Convoy Panel')${N}${D}$(printf '%26.26s' 'Backup .env + Migrate')${N}"
    box_row "$C" " ${C}${BOLD}[3]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'Create Admin User')${N}${D}$(printf '%26.26s' 'Artisan User Setup')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Restart & Check Status')${N}${D}$(printf '%26.26s' 'docker compose ps')${N}"
    box_row "$C" " ${V}${BOLD}[5]${N}  ${V}▸${N} ${W}$(printf '%-34.34s' 'View Live Logs')${N}${D}$(printf '%26.26s' 'Ctrl+C returns to menu')${N}"
    box_row "$C" " ${R}${BOLD}[6]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall Convoy Panel')${N}${D}$(printf '%26.26s' 'Containers, Volumes & Dir')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit Convoy Manager')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# Sub-page Breadcrumb Header
show_sub_header() {
    local title
    title=$(ascii_clean "$1")
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    box_row "$border_col" "${M}✦${N} ${C}${BOLD}CONVOY PANEL${N}  ${D}»${N}  ${W}${BOLD}${title:0:50}${N}"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# DOCKER & CONVOY HELPERS
# ==========================================================
detect_compose_cmd() {
    if docker compose version >/dev/null 2>&1; then
        COMPOSE_CMD=(docker compose)
        return 0
    elif command -v docker-compose >/dev/null 2>&1; then
        COMPOSE_CMD=(docker-compose)
        return 0
    fi
    return 1
}

install_base_deps() {
    if command -v apt-get >/dev/null 2>&1; then
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -y || return 1
        apt-get install -y curl tar gzip ca-certificates gnupg openssl || return 1
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y curl tar gzip ca-certificates openssl || return 1
    elif command -v yum >/dev/null 2>&1; then
        yum install -y curl tar gzip ca-certificates openssl || return 1
    fi
}

install_docker_stack() {
    if ! command -v docker >/dev/null 2>&1; then
        curl -fsSL https://get.docker.com | sh || return 1
    fi
    systemctl enable --now docker >/dev/null 2>&1 || true

    if ! detect_compose_cmd; then
        if command -v apt-get >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get update -y && DEBIAN_FRONTEND=noninteractive apt-get install -y docker-compose-plugin || return 1
        elif command -v dnf >/dev/null 2>&1; then
            dnf install -y docker-compose-plugin || return 1
        fi
        detect_compose_cmd || { echo "Docker Compose not available." >&2; return 1; }
    fi
}

download_extract_convoy() {
    local tmp_tar="/tmp/convoy_panel_$$.tar.gz"
    mkdir -p "$PANEL_DIR" || return 1
    curl -fsSL -o "$tmp_tar" "$RELEASE_URL" || { rm -f "$tmp_tar"; return 1; }
    tar -tzf "$tmp_tar" >/dev/null 2>&1 || { rm -f "$tmp_tar"; echo "Downloaded archive is invalid." >&2; return 1; }
    tar -xzf "$tmp_tar" -C "$PANEL_DIR" || { rm -f "$tmp_tar"; return 1; }
    rm -f "$tmp_tar"
}

set_env_kv() {
    local file="$1" key="$2" val="$3"
    if grep -q "^${key}=" "$file" 2>/dev/null; then
        sed -i "s|^${key}=.*|${key}=${val}|" "$file"
    else
        echo "${key}=${val}" >> "$file"
    fi
}

configure_convoy_env() {
    cd "$PANEL_DIR" || return 1

    if [[ ! -f ".env" && -f ".env.example" ]]; then
        cp -f .env.example .env
    fi
    [[ -f ".env" ]] || touch .env

    if [[ ! -f "docker-compose.yml" && ! -f "compose.yaml" ]]; then
        if [[ -f "docker-compose.example.yml" ]]; then
            cp -f docker-compose.example.yml docker-compose.yml
        elif [[ -f "compose.example.yaml" ]]; then
            cp -f compose.example.yaml compose.yaml
        fi
    fi

    # Pre-generate APP_KEY directly on host so PHP containers boot ready immediately
    if ! grep -qE "^APP_KEY=base64:.+" .env 2>/dev/null; then
        local gen_key
        gen_key="base64:$(openssl rand -base64 32)"
        set_env_kv ".env" "APP_KEY" "$gen_key"
    fi

    # Core required Convoy variables (APP_DOMAIN for Caddy, DB/POSTGRES_PASSWORD for DB)
    set_env_kv ".env" "APP_DOMAIN" "$APP_DOMAIN"
    set_env_kv ".env" "APP_URL" "$APP_URL"
    set_env_kv ".env" "DB_PASSWORD" "$DB_PASS"
    set_env_kv ".env" "POSTGRES_PASSWORD" "$DB_PASS"
    set_env_kv ".env" "DB_ROOT_PASSWORD" "$DB_ROOT_PASS"
    grep -q "^MYSQL_PASSWORD=" .env 2>/dev/null && set_env_kv ".env" "MYSQL_PASSWORD" "$DB_PASS"
    grep -q "^MYSQL_ROOT_PASSWORD=" .env 2>/dev/null && set_env_kv ".env" "MYSQL_ROOT_PASSWORD" "$DB_ROOT_PASS"
    grep -q "^MARIADB_PASSWORD=" .env 2>/dev/null && set_env_kv ".env" "MARIADB_PASSWORD" "$DB_PASS"
    grep -q "^MARIADB_ROOT_PASSWORD=" .env 2>/dev/null && set_env_kv ".env" "MARIADB_ROOT_PASSWORD" "$DB_ROOT_PASS"

    # Auto-detect & populate any other required ${VAR:?...} entries in Compose file
    local cmp_file=""
    [[ -f "docker-compose.yml" ]] && cmp_file="docker-compose.yml"
    [[ -z "$cmp_file" && -f "compose.yaml" ]] && cmp_file="compose.yaml"

    if [[ -n "$cmp_file" ]]; then
        local req_vars req_var cur_val
        req_vars=$(grep -oE '\$\{[A-Za-z0-9_]+:\?' "$cmp_file" 2>/dev/null | sed -E 's/^\$\{([A-Za-z0-9_]+):\?$/\1/' | sort -u)
        for req_var in $req_vars; do
            cur_val=$(grep -E "^${req_var}=" .env 2>/dev/null | head -n 1 | cut -d= -f2-)
            if [[ -z "$cur_val" ]]; then
                case "$req_var" in
                    *DOMAIN*|*HOST*) set_env_kv ".env" "$req_var" "$APP_DOMAIN" ;;
                    *URL*) set_env_kv ".env" "$req_var" "$APP_URL" ;;
                    *ROOT*PASS*) set_env_kv ".env" "$req_var" "$DB_ROOT_PASS" ;;
                    *PASS*|*SECRET*) set_env_kv ".env" "$req_var" "$DB_PASS" ;;
                    *USER*) set_env_kv ".env" "$req_var" "convoy" ;;
                    *DB*|*DATABASE*) set_env_kv ".env" "$req_var" "convoy" ;;
                esac
            fi
        done
    fi
    return 0
}

# Sync PostgreSQL user password to match .env DB_PASSWORD (fixes pre-existing volume mismatches)
sync_postgres_password() {
    cd "$PANEL_DIR" || return 0
    detect_compose_cmd || return 0

    "${COMPOSE_CMD[@]}" config --services 2>/dev/null | grep -qx 'postgres' || return 0

    local db_user db_name db_pass
    db_user=$(grep -E '^DB_USERNAME=' .env 2>/dev/null | head -n 1 | cut -d= -f2- | tr -d '"' | tr -d "'")
    db_name=$(grep -E '^DB_DATABASE=' .env 2>/dev/null | head -n 1 | cut -d= -f2- | tr -d '"' | tr -d "'")
    db_pass=$(grep -E '^DB_PASSWORD=' .env 2>/dev/null | head -n 1 | cut -d= -f2- | tr -d '"' | tr -d "'")
    [[ -z "$db_user" ]] && db_user="convoy"
    [[ -z "$db_name" ]] && db_name="convoy"
    [[ -z "$db_pass" ]] && return 0

    # Wait up to 30s for PostgreSQL to accept connections
    local attempt=1
    while ((attempt <= 15)); do
        if "${COMPOSE_CMD[@]}" exec -T postgres pg_isready -U "$db_user" >/dev/null 2>&1 || \
           "${COMPOSE_CMD[@]}" exec -T postgres pg_isready >/dev/null 2>&1; then
            break
        fi
        sleep 2
        ((attempt++))
    done

    local sql_pass="${db_pass//\'/\'\'}"
    "${COMPOSE_CMD[@]}" exec -T postgres psql -U "$db_user" -d "$db_name" -c "ALTER USER \"${db_user}\" WITH PASSWORD '${sql_pass}';" >/dev/null 2>&1 || \
    "${COMPOSE_CMD[@]}" exec -T postgres psql -U "$db_user" -d postgres -c "ALTER USER \"${db_user}\" WITH PASSWORD '${sql_pass}';" >/dev/null 2>&1 || \
    "${COMPOSE_CMD[@]}" exec -T postgres psql -U postgres -d postgres -c "ALTER USER \"${db_user}\" WITH PASSWORD '${sql_pass}';" >/dev/null 2>&1 || true
}

# Probe running Compose services to find the exact container that has php + artisan
detect_app_service() {
    cd "$PANEL_DIR" || return 1
    local svcs svc
    svcs=$("${COMPOSE_CMD[@]}" config --services 2>/dev/null || true)

    for svc in workspace php app php-fpm convoy panel web worker; do
        if grep -qx "$svc" <<< "$svcs"; then
            if "${COMPOSE_CMD[@]}" exec -T "$svc" sh -c 'command -v php >/dev/null 2>&1 && ( [ -f artisan ] || [ -f /var/www/html/artisan ] || [ -f /app/artisan ] )' >/dev/null 2>&1; then
                echo "$svc"
                return 0
            fi
        fi
    done

    for svc in $svcs; do
        if "${COMPOSE_CMD[@]}" exec -T "$svc" sh -c 'command -v php >/dev/null 2>&1 && ( [ -f artisan ] || [ -f /var/www/html/artisan ] || [ -f /app/artisan ] )' >/dev/null 2>&1; then
            echo "$svc"
            return 0
        fi
    done

    return 1
}

detect_artisan_path() {
    local app_svc="$1"
    if "${COMPOSE_CMD[@]}" exec -T "$app_svc" test -f artisan >/dev/null 2>&1; then
        echo "artisan"
    elif "${COMPOSE_CMD[@]}" exec -T "$app_svc" test -f /var/www/html/artisan >/dev/null 2>&1; then
        echo "/var/www/html/artisan"
    elif "${COMPOSE_CMD[@]}" exec -T "$app_svc" test -f /app/artisan >/dev/null 2>&1; then
        echo "/app/artisan"
    else
        echo "artisan"
    fi
}

start_convoy_containers() {
    cd "$PANEL_DIR" || return 1
    detect_compose_cmd || return 1
    "${COMPOSE_CMD[@]}" up -d --remove-orphans || return 1
}

init_convoy_artisan() {
    cd "$PANEL_DIR" || return 1
    detect_compose_cmd || { echo "Docker Compose command not found."; return 1; }

    # Ensure PostgreSQL password matches .env before migrating
    sync_postgres_password

    # Wait up to 30s for the PHP container to finish starting
    local app_svc="" wait_try=1
    while ((wait_try <= 10)); do
        app_svc=$(detect_app_service)
        [[ -n "$app_svc" ]] && break
        sleep 3
        ((wait_try++))
    done

    if [[ -z "$app_svc" ]]; then
        echo "Could not find a running PHP/Artisan container in ${PANEL_DIR}."
        echo "--- Container Status ---"
        "${COMPOSE_CMD[@]}" ps 2>&1 || true
        echo "--- Recent Logs ---"
        "${COMPOSE_CMD[@]}" logs --tail=12 2>&1 || true
        return 1
    fi

    local art_path
    art_path=$(detect_artisan_path "$app_svc")

    # Wait for database container to accept migrations (up to 60s)
    local attempt=1 mig_out=""
    while ((attempt <= 20)); do
        if mig_out=$("${COMPOSE_CMD[@]}" exec -T "$app_svc" php "$art_path" migrate --seed --force 2>&1); then
            "${COMPOSE_CMD[@]}" exec -T "$app_svc" php "$art_path" optimize:clear >/dev/null 2>&1 || true
            return 0
        fi
        # Re-sync password on auth error in case postgres just finished initializing
        if grep -qi "password authentication failed" <<< "$mig_out"; then
            sync_postgres_password
        fi
        sleep 3
        ((attempt++))
    done

    echo "Migration failed in service '${app_svc}' (php ${art_path}):"
    [[ -n "$mig_out" ]] && echo "$mig_out"
    echo "--- Container Status ---"
    "${COMPOSE_CMD[@]}" ps 2>&1 || true
    return 1
}

detect_user_make_cmd() {
    local app_svc="$1"
    local art_path="$2"
    local list_out cmd
    list_out=$("${COMPOSE_CMD[@]}" exec -T "$app_svc" php "$art_path" list 2>/dev/null || true)
    for cmd in "c:user:make" "convoy:user:make" "p:user:make" "user:make" "user:create"; do
        if grep -q "$cmd" <<< "$list_out"; then
            echo "$cmd"
            return 0
        fi
    done
    echo "c:user:make"
}

# ==========================================================
# OPTION [1]: INSTALL CONVOY PANEL
# ==========================================================
install_convoy() {
    show_sub_header "INSTALL CONVOY PANEL (DOCKER SUITE)" "$G"

    echo -e " ${C}▸${N} ${D}Installer   :${N} ${W}${BOLD}Convoy Panel (Latest Release)${N}"
    echo -e " ${C}▸${N} ${D}Install Dir :${N} ${W}${PANEL_DIR}${N}"

    # Domain & Password Setup Loop
    while true; do
        echo -e "\n ${M}${BOLD}◈ DOMAIN & DATABASE PASSWORD SETUP${N}"
        echo -e " ${D}${LINE}${N}"
        echo -e " ${D}  Example: vps.yourdomain.com or http://${SYS_IP}${N}"
        echo -ne " ${C}▸ ${W}Enter Panel Domain / URL : ${C}"
        read -r raw_url
        printf "${N}"

        if [[ -z "$raw_url" ]]; then
            echo -e " ${R}✕ Panel Domain / URL cannot be empty! Try again.${N}"
            continue
        fi

        raw_url=$(ascii_clean "$raw_url" | sed 's|/$||')
        if [[ ! "$raw_url" =~ ^https?:// ]]; then
            APP_URL="https://${raw_url}"
        else
            APP_URL="$raw_url"
        fi

        # Extract bare domain/IP for APP_DOMAIN (no protocol, path, or port)
        APP_DOMAIN="${APP_URL#http://}"
        APP_DOMAIN="${APP_DOMAIN#https://}"
        APP_DOMAIN="${APP_DOMAIN%%/*}"
        APP_DOMAIN="${APP_DOMAIN%%:*}"

        if [[ -z "$APP_DOMAIN" ]]; then
            echo -e " ${R}✕ Invalid domain/URL! Try again.${N}"
            continue
        fi

        local def_pass
        def_pass=$(openssl rand -base64 16 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c 14)
        [[ -z "$def_pass" ]] && def_pass="ConvoyPass2026"

        while true; do
            echo -ne " ${C}▸ ${W}Set Database Password ${D}[Default: ${def_pass}]${W}: ${C}"
            read -r DB_PASS
            printf "${N}"
            [[ -z "$DB_PASS" ]] && DB_PASS="$def_pass"
            if [[ "$DB_PASS" =~ ^[a-zA-Z0-9_@#%+.-]+$ ]]; then
                break
            fi
            echo -e " ${R}✕ Use only letters, numbers, or _@#%+.- (no spaces/quotes).${N}"
        done

        DB_ROOT_PASS=$(openssl rand -base64 18 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c 16)
        [[ -z "$DB_ROOT_PASS" ]] && DB_ROOT_PASS="${DB_PASS}Root"

        echo -e " ${G}✓ ${D}App Domain  ${C}▸ ${W}${BOLD}${APP_DOMAIN}${N}"
        echo -e " ${G}✓ ${D}Panel URL   ${C}▸ ${W}${BOLD}${APP_URL}${N}"
        echo -e " ${G}✓ ${D}DB Password ${C}▸ ${Y}${BOLD}${DB_PASS}${N}"
        echo -ne " ${Y}▸ ${W}Confirm these settings? ${D}(y/n)${W}: ${G}"
        read -r conf
        printf "${N}"
        [[ "$conf" =~ ^[Yy]$ ]] && break
    done

    local TOTAL=6
    print_section "01" "DEPENDENCIES & DOCKER ENGINE"
    run_step 1 $TOTAL "Installing base packages" install_base_deps || return 1
    run_step 2 $TOTAL "Installing Docker & Compose" install_docker_stack || return 1

    print_section "02" "DOWNLOADING & CONFIGURING CONVOY"
    run_step 3 $TOTAL "Downloading Convoy panel.tar.gz" download_extract_convoy || return 1
    run_step 4 $TOTAL "Configuring .env & Compose file" configure_convoy_env || return 1

    print_section "03" "CONTAINERS, KEYGEN & MIGRATIONS"
    run_step 5 $TOTAL "Starting Docker containers" start_convoy_containers || return 1
    run_step 6 $TOTAL "Syncing DB & running migrations" init_convoy_artisan || return 1

    # Interactive Admin Account Setup
    print_section "04" "CREATE CONVOY ADMIN ACCOUNT"
    cd "$PANEL_DIR" || return 1
    detect_compose_cmd || return 1
    local app_svc art_path user_cmd
    app_svc=$(detect_app_service)
    art_path=$(detect_artisan_path "$app_svc")
    user_cmd=$(detect_user_make_cmd "$app_svc" "$art_path")

    echo -e " ${C}▸${N} ${W}Launching ${BOLD}php ${art_path} ${user_cmd}${N}${W} inside container (${app_svc})...${N}\n"
    "${COMPOSE_CMD[@]}" exec "$app_svc" php "$art_path" "$user_cmd"

    # Save Credentials
    cat <<EOF > "$CRED_FILE"
========================================
 CONVOY PANEL INSTALLATION DETAILS
 Date: $(date)
========================================
App Domain:       ${APP_DOMAIN}
Panel URL:        ${APP_URL}
Install Path:     ${PANEL_DIR}
Database Pass:    ${DB_PASS}
DB Root Pass:     ${DB_ROOT_PASS}
========================================
EOF
    chmod 600 "$CRED_FILE"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ CONVOY PANEL SETUP COMPLETE${N}                    ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    box_row "$G" "${C}▸${N} ${D}Panel URL   :${N} ${W}${BOLD}${APP_URL:0:52}${N}"
    box_row "$G" "${C}▸${N} ${D}App Domain  :${N} ${C}${APP_DOMAIN:0:52}${N}"
    box_row "$G" "${C}▸${N} ${D}Credentials :${N} ${C}${CRED_FILE}${N}"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: UPDATE CONVOY PANEL
# ==========================================================
update_convoy() {
    show_sub_header "UPDATE CONVOY PANEL" "$Y"

    if [[ ! -d "$PANEL_DIR" ]]; then
        echo -e " ${R}✕ Convoy Panel directory (${PANEL_DIR}) not found! Run Option [1] first.${N}"
        return 1
    fi

    detect_compose_cmd || { echo -e " ${R}✕ Docker Compose not found.${N}"; return 1; }

    local bak_env="/tmp/.convoy_env_bak_$$"
    local bak_cmp="/tmp/.convoy_cmp_bak_$$"
    [[ -f "${PANEL_DIR}/.env" ]] && cp -f "${PANEL_DIR}/.env" "$bak_env"
    [[ -f "${PANEL_DIR}/docker-compose.yml" ]] && cp -f "${PANEL_DIR}/docker-compose.yml" "$bak_cmp"

    run_step 1 4 "Downloading latest Convoy release" download_extract_convoy || { rm -f "$bak_env" "$bak_cmp"; return 1; }
    run_step 2 4 "Restoring .env & Compose config" bash -c "
        [[ -f '${bak_env}' ]] && cp -f '${bak_env}' '${PANEL_DIR}/.env' && rm -f '${bak_env}'
        [[ -f '${bak_cmp}' ]] && cp -f '${bak_cmp}' '${PANEL_DIR}/docker-compose.yml' && rm -f '${bak_cmp}'
        true
    " || return 1
    run_step 3 4 "Restarting Docker containers" start_convoy_containers || return 1
    run_step 4 4 "Syncing DB & running migrations" init_convoy_artisan || return 1

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ UPDATE COMPLETE${N} ${D}│${N} ${W}Convoy updated by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# ==========================================================
# OPTION [3]: CREATE ADMIN USER
# ==========================================================
create_admin_user() {
    show_sub_header "CREATE CONVOY ADMIN USER" "$C"
    if [[ ! -d "$PANEL_DIR" ]]; then
        echo -e " ${R}✕ Convoy Panel is not installed yet! Run Option [1] first.${N}"
        return 1
    fi
    cd "$PANEL_DIR" || return 1
    detect_compose_cmd || { echo -e " ${R}✕ Docker Compose not found.${N}"; return 1; }

    local app_svc art_path user_cmd
    app_svc=$(detect_app_service)
    if [[ -z "$app_svc" ]]; then
        echo -e " ${R}✕ No running PHP container found. Try Option [4] Restart first.${N}"
        return 1
    fi
    art_path=$(detect_artisan_path "$app_svc")
    user_cmd=$(detect_user_make_cmd "$app_svc" "$art_path")

    echo -e " ${C}▸${N} ${W}Running ${BOLD}php ${art_path} ${user_cmd}${N}${W} inside container (${app_svc})...${N}\n"
    "${COMPOSE_CMD[@]}" exec "$app_svc" php "$art_path" "$user_cmd"
}

# ==========================================================
# OPTION [4]: RESTART & STATUS
# ==========================================================
check_status() {
    show_sub_header "CONVOY CONTAINERS & STATUS" "$B"
    if [[ ! -d "$PANEL_DIR" ]]; then
        echo -e " ${R}✕ Convoy Panel directory (${PANEL_DIR}) not found.${N}"
        return 1
    fi
    cd "$PANEL_DIR" || return 1
    detect_compose_cmd || { echo -e " ${R}✕ Docker Compose not found.${N}"; return 1; }

    echo -e " ${C}▸${N} ${W}Restarting Convoy containers...${N}\n"
    "${COMPOSE_CMD[@]}" up -d --remove-orphans
    echo ""
    "${COMPOSE_CMD[@]}" ps
}

# ==========================================================
# OPTION [5]: LIVE LOGS (CTRL+C SAFE)
# ==========================================================
view_logs() {
    show_sub_header "CONVOY LIVE LOGS" "$V"
    if [[ ! -d "$PANEL_DIR" ]]; then
        echo -e " ${R}✕ Convoy Panel directory (${PANEL_DIR}) not found.${N}"
        return 1
    fi
    cd "$PANEL_DIR" || return 1
    detect_compose_cmd || { echo -e " ${R}✕ Docker Compose not found.${N}"; return 1; }

    echo -e " ${Y}▸${N} ${D}Press ${W}Ctrl+C${D} anytime to exit logs and return to menu.${N}\n"
    trap 'echo ""' INT
    "${COMPOSE_CMD[@]}" logs -f --tail=50 || true
    trap 'cleanup; echo ""; exit 0' INT TERM
}

# ==========================================================
# OPTION [6]: UNINSTALL CONVOY PANEL
# ==========================================================
uninstall_convoy() {
    show_sub_header "UNINSTALL CONVOY PANEL" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & removes all Convoy Docker containers and database volumes${N}"
    echo -e " ${W}▸ Permanently deletes ${PANEL_DIR} and ${CRED_FILE}${N}\n"

    echo -ne " ${R}▸ ${W}Are you absolutely sure? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo -e "\n ${D}○ Uninstall cancelled.${N}"
        return 0
    fi

    echo ""
    if [[ -d "$PANEL_DIR" ]] && detect_compose_cmd; then
        run_step 1 2 "Stopping & removing containers/volumes" bash -c "cd '${PANEL_DIR}' && ${COMPOSE_CMD[*]} down -v --remove-orphans || true"
    else
        run_step 1 2 "Skipping container teardown" true
    fi
    run_step 2 2 "Removing ${PANEL_DIR} & credentials" rm -rf "$PANEL_DIR" "$CRED_FILE"

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ UNINSTALL COMPLETE${N} ${D}│${N} ${W}Server cleaned by ${M}${BOLD}SPARK TECH | SKA${N}"
}

# Exit Animation
exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_row "$M" "                           ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "         ${C}Thank you for using ${W}${BOLD}CONVOY MANAGER ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Convoy Panel Manager safely..." 0.018
    printf " ${G}[OK]${N}\n\n"
    sleep 0.25
    printf "\e[?25h"
}

# ==========================================================
# INITIALIZE & MAIN LOOP
# ==========================================================
check_root
startup_animation

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}CONVOY PANEL${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Opening Convoy Panel Installer"
            install_convoy
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            transition_anim "Opening Convoy Panel Updater"
            update_convoy
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            transition_anim "Opening Admin User Creator"
            create_admin_user
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            transition_anim "Checking Convoy Containers"
            check_status
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            transition_anim "Opening Convoy Live Logs"
            view_logs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            transition_anim "Opening Convoy Uninstaller"
            uninstall_convoy
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
