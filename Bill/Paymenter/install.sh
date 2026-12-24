#!/usr/bin/env bash
# ==============================================================================
#  PAYMENTER BILLING PANEL MANAGER — SPARK TECH | SKA
#  Official Paymenter v1 Installer • Auto Composer & Redis GPG Fix
#  MariaDB utf8mb4_unicode_ci Fix • Cloudflare Tunnel / SSL / 100M Upload
#  White-Screen & 500 Auto-Repair • User Manager • Obsidian Theme • Uninstaller
# ==============================================================================

set -o pipefail
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

TMP_LOG="/tmp/.spark_paymenter_$$.log"
TMP_THEME_DIR="/tmp/.spark_paymenter_thame_$$"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -rf "$TMP_LOG" "$TMP_THEME_DIR"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

# Auto-detect working UTF-8 locale so box borders never break
for _loc in "${LC_ALL:-}" "${LANG:-}" "C.UTF-8" "C.utf8" "en_US.UTF-8" "en_US.utf8"; do
    [[ -z "$_loc" ]] && continue
    if [[ $(LC_ALL="$_loc" bash -c 's="█"; echo ${#s}' 2>/dev/null) == "1" ]]; then
        export LC_ALL="$_loc"
        break
    fi
done
unset _loc

# Neon Cyber Color Palette (SPARK TECH | SKA)
M="\e[95m"
C="\e[96m"
B="\e[94m"
G="\e[92m"
Y="\e[93m"
R="\e[91m"
W="\e[97m"
D="\e[90m"
V="\e[38;5;141m"
BOLD="\e[1m"
N="\e[0m"

# Exact 75-char Inner Box Width
BOX_W=75
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
THIN=$(printf '─%.0s' $(seq 1 71))
LINE=$(printf '─%.0s' $(seq 1 "$BOX_W"))

# Global Configuration (Official Paymenter Release)
PAYMENTER_DIR="/var/www/paymenter"
PAYMENTER_RELEASE_URL="https://github.com/paymenter/paymenter/releases/latest/download/paymenter.tar.gz"
NGINX_CONF="/etc/nginx/sites-available/paymenter.conf"
CERT_DIR="/etc/certs/paymenter"
ADMIN_FILE="/root/paymenter_admin.txt"
PHP_VERSION="8.3"
THEME_REPO="https://github.com/nobita329/Thame.git"

# Cached Telemetry
SYS_OS=""
SYS_OS_ID="linux"
SYS_CODENAME=""
SYS_RAM=""
SYS_IP=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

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

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_row "$R" "${R}${BOLD}✕ ACCESS DENIED${N}  ${D}│${N}  ${W}Please run as root: sudo bash $0${N}"
        echo -e " ${R}╚${HR}╝${N}\n"
        exit 1
    fi
}

get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null || true)
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS_ID="${ID,,}"
        SYS_CODENAME="${VERSION_CODENAME:-}"
        SYS_OS=$(ascii_clean "${NAME:-Linux}")
        SYS_OS="${SYS_OS%% *}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS="${SYS_OS} ${VERSION_ID}"
    else
        SYS_OS="Linux"
        SYS_OS_ID="linux"
        SYS_CODENAME=""
    fi
    [[ -z "$SYS_CODENAME" ]] && command -v lsb_release >/dev/null 2>&1 && SYS_CODENAME=$(lsb_release -cs 2>/dev/null || true)
    SYS_OS="${SYS_OS:0:14}"

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_RAM="${SYS_RAM:0:12}"

    local det_php
    det_php=$(php -v 2>/dev/null | head -n 1 | awk '{print $2}' | cut -d'.' -f1,2)
    if [[ "$det_php" == "8.3" || "$det_php" == "8.2" ]]; then
        PHP_VERSION="$det_php"
    fi
}

type_text() {
    local text="$1"
    local delay="${2:-0.015}"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
}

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
            tail -n 15 "$TMP_LOG" | sed "s/^/   /"
        else
            echo "   Command exited with status ${rc}."
        fi
        echo ""
        return "$rc"
    fi
}

print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

# ==========================================================
# SHARED HELPERS (REDIS GPG, COMPOSER, COLLATION, PROXY, PERMS)
# ==========================================================
generate_random_password() {
    local len="${1:-16}"
    if command -v openssl >/dev/null 2>&1; then
        openssl rand -base64 48 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c "$len"
    else
        head -c 64 /dev/urandom 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c "$len"
    fi
}

update_env_file() {
    local key="$1"
    local val="$2"
    local file="${3:-${PAYMENTER_DIR}/.env}"
    [[ ! -f "$file" ]] && touch "$file"
    local esc_val
    esc_val=$(printf '%s' "$val" | sed -e 's/[\\&|]/\\&/g')
    if grep -qE "^${key}=" "$file" 2>/dev/null; then
        sed -i "s|^${key}=.*|${key}=${esc_val}|" "$file"
    else
        printf '%s=%s\n' "$key" "$val" >> "$file"
    fi
}

fix_broken_redis_repo() {
    # Remove revoked packages.redis.io GPG key/repo (NO_PUBKEY 1DAFBC586C45B649) before apt-get update
    if grep -rqs "packages.redis.io" /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null; then
        local f
        for f in /usr/share/keyrings/* /etc/apt/keyrings/* /etc/apt/trusted.gpg.d/*; do
            [[ -f "$f" ]] && gpg --show-keys "$f" 2>/dev/null | grep -q "54318FA4052D1E61A6B6F7BB5F4349D6BF53AA0C" && rm -f "$f"
        done
        grep -rl "packages.redis.io" /etc/apt/sources.list.d/ 2>/dev/null | xargs -r rm -f
        sed -i '/packages\.redis\.io/d' /etc/apt/sources.list 2>/dev/null || true
    fi
}

fix_mariadb_collation() {
    [[ ! -d "$PAYMENTER_DIR" ]] && return 0
    update_env_file "DB_CHARSET" "utf8mb4" "${PAYMENTER_DIR}/.env"
    update_env_file "DB_COLLATION" "utf8mb4_unicode_ci" "${PAYMENTER_DIR}/.env"
    if [[ -f "${PAYMENTER_DIR}/config/database.php" ]]; then
        sed -i -e "s/utf8mb4_0900_ai_ci/utf8mb4_unicode_ci/g" \
               -e "s/utf8mb4_uca1400_ai_ci/utf8mb4_unicode_ci/g" \
               "${PAYMENTER_DIR}/config/database.php"
    fi
}

ensure_app_key_safe() {
    local env_file="${PAYMENTER_DIR}/.env"
    [[ ! -f "$env_file" ]] && return 0
    local cur_key
    cur_key=$(grep -E '^APP_KEY=' "$env_file" 2>/dev/null | tail -n 1 | cut -d'=' -f2- | tr -d "\"'\r\n ")
    if [[ -n "$cur_key" && "${#cur_key}" -ge 32 ]]; then
        return 0
    fi
    rm -f "${PAYMENTER_DIR}/bootstrap/cache/config.php"
    if ! grep -q '^APP_KEY=' "$env_file" 2>/dev/null; then
        printf 'APP_KEY=\n' >> "$env_file"
    fi
    (cd "$PAYMENTER_DIR" && php artisan key:generate --force --no-interaction >/dev/null 2>&1) || true
    cur_key=$(grep -E '^APP_KEY=' "$env_file" 2>/dev/null | tail -n 1 | cut -d'=' -f2- | tr -d "\"'\r\n ")
    if [[ -z "$cur_key" || "${#cur_key}" -lt 32 ]]; then
        update_env_file "APP_KEY" "base64:$(openssl rand -base64 32 | tr -d '\r\n')" "$env_file"
    fi
}

ensure_composer_installed() {
    export PATH="/usr/local/bin:/usr/bin:/bin:$PATH"
    if command -v composer >/dev/null 2>&1 || [[ -x /usr/local/bin/composer ]]; then
        return 0
    fi
    curl -fsSL https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer || return 1
    chmod +x /usr/local/bin/composer
    command -v composer >/dev/null 2>&1 || [[ -x /usr/local/bin/composer ]]
}

ensure_modern_nodejs() {
    local n_major=0
    if command -v node >/dev/null 2>&1; then
        n_major=$(node -v 2>/dev/null | sed -E 's/^v([0-9]+).*/\1/')
        [[ ! "$n_major" =~ ^[0-9]+$ ]] && n_major=0
    fi
    if (( n_major >= 18 )) && command -v npm >/dev/null 2>&1; then
        return 0
    fi
    export DEBIAN_FRONTEND=noninteractive
    fix_broken_redis_repo
    apt-get remove -y -qq libnode-dev nodejs-doc >/dev/null 2>&1 || true
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && apt-get install -y -qq nodejs
}

get_composer_bin() {
    if [[ -x /usr/local/bin/composer ]]; then
        echo "/usr/local/bin/composer"
    else
        command -v composer 2>/dev/null || echo "composer"
    fi
}

db_cli() {
    command -v mariadb >/dev/null 2>&1 && echo "mariadb" || echo "mysql"
}

detect_php_fpm_sock() {
    local sock
    for sock in /run/php/php8.3-fpm.sock /run/php/php8.2-fpm.sock /run/php/php8.4-fpm.sock /run/php/php8.1-fpm.sock; do
        [[ -S "$sock" ]] && { echo "$sock"; return 0; }
    done
    sock=$(ls /run/php/php*-fpm.sock 2>/dev/null | sort -V | tail -n 1)
    echo "${sock:-/run/php/php${PHP_VERSION}-fpm.sock}"
}

restart_web_php_services() {
    local svc
    for svc in /lib/systemd/system/php*-fpm.service /usr/lib/systemd/system/php*-fpm.service; do
        [[ -f "$svc" ]] && systemctl restart "$(basename "$svc")" 2>/dev/null || true
    done
    nginx -t >/dev/null 2>&1 && systemctl restart nginx 2>/dev/null || true
    systemctl restart paymenter.service 2>/dev/null || true
}

tune_php_upload_limits() {
    local ini
    for ini in /etc/php/*/fpm/php.ini /etc/php/*/cli/php.ini; do
        [[ -f "$ini" ]] || continue
        sed -i -E \
            -e 's/^\s*;?\s*upload_max_filesize\s*=.*/upload_max_filesize = 100M/' \
            -e 's/^\s*;?\s*post_max_size\s*=.*/post_max_size = 100M/' \
            -e 's/^\s*;?\s*memory_limit\s*=.*/memory_limit = 512M/' \
            "$ini"
    done
    mkdir -p /etc/nginx/conf.d
    echo 'client_max_body_size 100M;' > /etc/nginx/conf.d/99-paymenter-upload.conf
}

finalize_paymenter_runtime() {
    # Prevents white-screen, 500 permission errors, missing assets & proxy mixed-content
    cd "$PAYMENTER_DIR" || return 1
    mkdir -p storage/framework/{sessions,views,cache} storage/logs storage/app/public bootstrap/cache
    fix_mariadb_collation
    ensure_app_key_safe
    update_env_file "TRUSTED_PROXIES" "*" "${PAYMENTER_DIR}/.env"

    rm -f bootstrap/cache/*.php
    php artisan storage:link --no-interaction >/dev/null 2>&1 || true
    php artisan filament:assets --no-interaction >/dev/null 2>&1 || true
    php artisan optimize:clear >/dev/null 2>&1 || true
    php artisan view:clear >/dev/null 2>&1 || true
    php artisan config:clear >/dev/null 2>&1 || true
    php artisan cache:clear >/dev/null 2>&1 || true
    php artisan config:cache >/dev/null 2>&1 || true
    php artisan queue:restart >/dev/null 2>&1 || true

    chown -R www-data:www-data "$PAYMENTER_DIR"
    chmod -R 775 "${PAYMENTER_DIR}/storage" "${PAYMENTER_DIR}/bootstrap/cache"
    chmod -R a+rX "${PAYMENTER_DIR}/public" 2>/dev/null || true
    tune_php_upload_limits
    restart_web_php_services
}

create_paymenter_admin_php() {
    local a_email="$1" a_pass="$2" a_first="$3" a_last="$4"
    cd "$PAYMENTER_DIR" || return 1
    P_EMAIL="$a_email" P_PASS="$a_pass" P_FIRST="$a_first" P_LAST="$a_last" php -r '
require "vendor/autoload.php";
$app = require_once "bootstrap/app.php";
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();

$email = getenv("P_EMAIL");
$pass  = getenv("P_PASS");
$first = getenv("P_FIRST") ?: "Admin";
$last  = getenv("P_LAST") ?: "SKA";

$u = App\Models\User::where("email", $email)->first();
if (!$u) {
    $u = new App\Models\User();
    $u->email = $email;
}
$schema = Illuminate\Support\Facades\Schema::class;
if ($schema::hasColumn("users", "first_name")) $u->first_name = $first;
if ($schema::hasColumn("users", "last_name"))  $u->last_name  = $last;
if ($schema::hasColumn("users", "name") && !$schema::hasColumn("users", "first_name")) {
    $u->name = trim($first . " " . $last);
}
$u->password = Illuminate\Support\Facades\Hash::make($pass);

if ($schema::hasColumn("users", "role_id")) {
    $roleId = 1;
    if (class_exists("App\\Models\\Role")) {
        $adminRole = App\Models\Role::where("name", "Admin")->orWhere("id", 1)->first();
        if ($adminRole) $roleId = $adminRole->id;
    }
    $u->role_id = $roleId;
}
if ($schema::hasColumn("users", "is_admin")) {
    $u->is_admin = true;
}
if ($schema::hasColumn("users", "email_verified_at") && empty($u->email_verified_at)) {
    $u->email_verified_at = now();
}
$u->save();
echo "ADMIN_OK\n";
'
}

write_paymenter_nginx() {
    local domain="$1"
    local mode="${2:-tunnel}"   # tunnel | ssl | http
    local cert_full="${3:-${CERT_DIR}/fullchain.pem}"
    local cert_key="${4:-${CERT_DIR}/privkey.pem}"
    local php_sock
    php_sock=$(detect_php_fpm_sock)

    if [[ "$mode" == "tunnel" || "$mode" == "http" ]]; then
        local https_directive=""
        if [[ "$mode" == "tunnel" ]]; then
            # Cloudflare Tunnel / Reverse Proxy terminates HTTPS externally -> pass HTTPS=on to PHP
            https_directive="        fastcgi_param HTTPS on;"
        else
            https_directive='        fastcgi_param HTTPS $fastcgi_https;'
        fi

        local map_block=""
        if [[ "$mode" == "http" ]]; then
            map_block='    set $fastcgi_https "";
    if ($http_x_forwarded_proto = "https") {
        set $fastcgi_https "on";
    }'
        fi

        cat <<EOF > "$NGINX_CONF"
server {
    listen 80;
    server_name ${domain};

    root ${PAYMENTER_DIR}/public;
    index index.php index.html;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

${map_block}

    add_header X-Content-Type-Options nosniff;
    add_header X-Frame-Options SAMEORIGIN;
    add_header Referrer-Policy strict-origin-when-cross-origin;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        include fastcgi_params;
        fastcgi_pass unix:${php_sock};
        fastcgi_index index.php;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
${https_directive}
        fastcgi_param PHP_VALUE "upload_max_filesize=100M \n post_max_size=100M";
        fastcgi_param HTTP_PROXY "";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 16k;
        fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }
}
EOF
    else
        local ssl_line="    listen 443 ssl http2;"
        local http2_line=""
        local nver major minor
        nver=$(nginx -v 2>&1 | sed -n 's/.*nginx\/\([0-9]*\.[0-9]*\).*/\1/p')
        major=${nver%%.*}
        minor=${nver#*.}
        if [[ -n "$major" && -n "$minor" ]] && { (( 10#$major > 1 )) || { (( 10#$major == 1 )) && (( 10#$minor >= 25 )); }; }; then
            ssl_line="    listen 443 ssl;"
            http2_line="    http2 on;"
        fi

        cat <<EOF > "$NGINX_CONF"
server {
    listen 80;
    server_name ${domain};
    return 301 https://\$host\$request_uri;
}

server {
${ssl_line}
${http2_line}
    server_name ${domain};

    root ${PAYMENTER_DIR}/public;
    index index.php index.html;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

    ssl_certificate ${cert_full};
    ssl_certificate_key ${cert_key};
    ssl_session_cache shared:SSL:10m;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    add_header X-Content-Type-Options nosniff;
    add_header X-Frame-Options SAMEORIGIN;
    add_header Referrer-Policy strict-origin-when-cross-origin;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        include fastcgi_params;
        fastcgi_pass unix:${php_sock};
        fastcgi_index index.php;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTPS on;
        fastcgi_param PHP_VALUE "upload_max_filesize=100M \n post_max_size=100M";
        fastcgi_param HTTP_PROXY "";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 16k;
        fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }
}
EOF
    fi

    ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/paymenter.conf
    rm -f /etc/nginx/sites-enabled/default
    nginx -t && systemctl restart nginx
}

# ==========================================================
# NEON CYBER BANNERS & UI (EXACT 75-CHAR INNER BOX)
# ==========================================================
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_empty "$C"
    box_row "$C" "             ${M}${BOLD}█▀█╗ ▄▀█╗ █ █╗ █▄ ▄█╗ █▀▀╗ █▄ █╗ ▀█▀╗ █▀▀╗ █▀█╗${N}"
    box_row "$C" "             ${V}${BOLD}█▀▀╝ █▀█║ ▀█╔╝ █ ▀ █║ █▀▀╝ █ ▀█║  █╔╝ █▀▀╝ █▀▄╝${N}"
    box_row "$C" "             ${B}${BOLD}▀╝   ▀ ▀╝  ▀╝  ▀   ▀╝ ▀▀▀╝ ▀  ▀╝  ▀╝  ▀▀▀╝ ▀ ▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "     ${M}✦${N}  ${W}${BOLD}PAYMENTER MANAGER${N}  ${C}|${N}  ${W}BILLING SUITE${N}  ${C}|${N}  ${Y}${BOLD}SPARK TECH | SKA${N}  ${M}✦${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading Paymenter Manager...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!          ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

show_header() {
    clear
    get_sys_info
    local p_stat
    if [[ -d "$PAYMENTER_DIR" && -f "${PAYMENTER_DIR}/.env" ]]; then
        p_stat="${G}● INSTALLED${N}"
    else
        p_stat="${R}○ NOT INSTALLED${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_row "$M" "             ${C}${BOLD}█▀█╗ ▄▀█╗ █ █╗ █▄ ▄█╗ █▀▀╗ █▄ █╗ ▀█▀╗ █▀▀╗ █▀█╗${N}"
    box_row "$M" "             ${V}${BOLD}█▀▀╝ █▀█║ ▀█╔╝ █ ▀ █║ █▀▀╝ █ ▀█║  █╔╝ █▀▀╝ █▀▄╝${N}"
    box_row "$M" "             ${B}${BOLD}▀╝   ▀ ▀╝  ▀╝  ▀   ▀╝ ▀▀▀╝ ▀  ▀╝  ▀╝  ▀▀▀╝ ▀ ▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${p_stat} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'PAYMENTER CONTROL CENTER')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install Paymenter (Official)')${N}${D}$(printf '%26.26s' 'Stack + Tunnel/SSL + 100M')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'User Management')${N}${D}$(printf '%26.26s' 'Custom / Auto Admin User')${N}"
    box_row "$C" " ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Update Paymenter')${N}${D}$(printf '%26.26s' 'Auto Composer + Safe Upd')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Domain & SSL Manager')${N}${D}$(printf '%26.26s' 'Tunnel / Certbot / SSL')${N}"
    box_row "$C" " ${V}${BOLD}[5]${N}  ${V}▸${N} ${W}$(printf '%-34.34s' 'Theme Manager (Obsidian)')${N}${D}$(printf '%26.26s' 'Install / Uninstall Theme')${N}"
    box_row "$C" " ${M}${BOLD}[6]${N}  ${M}▸${N} ${W}$(printf '%-34.34s' 'Fix White-Screen / 500 Error')${N}${D}$(printf '%26.26s' 'Perms, HTTPS, Theme & Logs')${N}"
    box_row "$C" " ${R}${BOLD}[7]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall Paymenter')${N}${D}$(printf '%26.26s' 'Remove Files, DB & Nginx')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit Paymenter Manager')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

show_sub_header() {
    local title
    title=$(ascii_clean "$1")
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    box_row "$border_col" "${M}✦${N} ${C}${BOLD}PAYMENTER${N}  ${D}»${N}  ${W}${BOLD}${title:0:53}${N}"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# OPTION [1]: OFFICIAL PAYMENTER INSTALLER (NATIVE STACK)
# ==========================================================
install_paymenter_pkgs() {
    export DEBIAN_FRONTEND=noninteractive
    fix_broken_redis_repo
    apt-get update -qq || return 1
    apt-get install -y -qq curl wget apt-transport-https ca-certificates gnupg unzip git tar sudo lsb-release cron openssl || return 1

    local os_fam
    os_fam=$(lsb_release -is 2>/dev/null | tr '[:upper:]' '[:lower:]' || echo "$SYS_OS_ID")
    mkdir -p --mode=0755 /usr/share/keyrings

    if [[ "$os_fam" == *"ubuntu"* ]]; then
        apt-get install -y -qq software-properties-common || true
        LC_ALL=C.UTF-8 add-apt-repository -y ppa:ondrej/php >/dev/null 2>&1 || true
    elif [[ "$os_fam" == *"debian"* ]]; then
        local code="${SYS_CODENAME:-$(lsb_release -cs 2>/dev/null || echo 'bookworm')}"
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

    apt-get install -y -qq "php${PHP_VERSION}-redis" >/dev/null 2>&1 || true

    update-alternatives --set php "/usr/bin/php${PHP_VERSION}" >/dev/null 2>&1 || true
    tune_php_upload_limits

    systemctl enable --now mariadb 2>/dev/null || systemctl enable --now mysql 2>/dev/null || true
    systemctl enable --now redis-server 2>/dev/null || systemctl enable --now redis 2>/dev/null || true
    systemctl enable --now "php${PHP_VERSION}-fpm" nginx cron 2>/dev/null || true

    ensure_composer_installed || return 1
}

install_paymenter() {
    show_sub_header "INSTALL PAYMENTER (OFFICIAL STACK)" "$G"
    get_sys_info

    local domain email first_name last_name admin_pass db_name db_user db_pass ssl_mode proto="https" ng_mode="tunnel" ssl_label="Cloudflare Tunnel (Port 80 + HTTPS)"

    echo -ne " ${C}▸ ${W}Billing Domain / IP ${D}[Default: ${SYS_IP}]${W}: ${C}"
    read -r domain; printf "${N}"
    domain=$(ascii_clean "${domain:-$SYS_IP}" | sed -E 's|^https?://||; s|/.*||')
    [[ -z "$domain" ]] && domain="$SYS_IP"

    echo -ne " ${C}▸ ${W}Admin Email ${D}[Default: admin@${domain}]${W}: ${C}"
    read -r email; printf "${N}"
    email=$(ascii_clean "${email:-admin@${domain}}")

    echo -ne " ${C}▸ ${W}Admin First Name ${D}[Default: Admin]${W}: ${C}"
    read -r first_name; printf "${N}"
    first_name=$(ascii_clean "${first_name:-Admin}")

    echo -ne " ${C}▸ ${W}Admin Last Name ${D}[Default: SKA]${W}: ${C}"
    read -r last_name; printf "${N}"
    last_name=$(ascii_clean "${last_name:-SKA}")

    local def_admin_pw
    def_admin_pw="Adm@$(generate_random_password 10)"
    while true; do
        echo -ne " ${C}▸ ${W}Admin Password (min 8 chars) ${D}[Default: ${def_admin_pw}]${W}: ${C}"
        read -r admin_pass; printf "${N}"
        admin_pass="${admin_pass:-$def_admin_pw}"
        (( ${#admin_pass} >= 8 )) && break
        echo -e " ${R}✕ Password must be at least 8 characters!${N}"
    done

    echo -ne " ${C}▸ ${W}Database Name ${D}[Default: paymenter]${W}: ${C}"
    read -r db_name; printf "${N}"
    db_name=$(ascii_clean "${db_name:-paymenter}" | tr -cd 'A-Za-z0-9_')
    [[ -z "$db_name" ]] && db_name="paymenter"

    echo -ne " ${C}▸ ${W}Database User ${D}[Default: paymenter]${W}: ${C}"
    read -r db_user; printf "${N}"
    db_user=$(ascii_clean "${db_user:-paymenter}" | tr -cd 'A-Za-z0-9_')
    [[ -z "$db_user" ]] && db_user="paymenter"

    local def_db_pw
    def_db_pw=$(generate_random_password 16)
    echo -ne " ${C}▸ ${W}Database Password ${D}[Default: ${def_db_pw}]${W}: ${C}"
    read -r db_pass; printf "${N}"
    db_pass="${db_pass:-$def_db_pw}"

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Cloudflare Tunnel / Proxy (80)')${N}${D}$(printf '%26.26s' 'Zero Redirect & White-Fix')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'Self-Signed HTTPS (Port 443)')${N}${D}$(printf '%26.26s' 'For Cloudflare Full SSL')${N}"
    box_row "$C" " ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' "Let's Encrypt SSL (Certbot)")${N}${D}$(printf '%26.26s' 'Needs Domain DNS A-Record')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Plain HTTP Only (Port 80)')${N}${D}$(printf '%26.26s' 'Direct IP / Local Access')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select Connection / SSL Mode ${D}[Default: 1]${W}: ${G}"
    read -r ssl_mode; printf "${N}"
    case "${ssl_mode:-1}" in
        2) proto="https"; ng_mode="ssl";    ssl_label="Self-Signed HTTPS (443)" ;;
        3) proto="https"; ng_mode="ssl";    ssl_label="Let's Encrypt SSL (Certbot)" ;;
        4) proto="http";  ng_mode="http";   ssl_label="Plain HTTP Only (80)" ;;
        *) ssl_mode="1"; proto="https"; ng_mode="tunnel"; ssl_label="Cloudflare Tunnel (80 + HTTPS)" ;;
    esac

    echo ""
    echo -e " ${Y}╔${HR}╗${N}"
    box_row "$Y" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'REVIEW PAYMENTER INSTALLATION')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${Y}╠${HR}╣${N}"
    box_row "$Y" "${C}▸${N} ${D}Panel URL :${N} ${W}${proto}://${domain}${N}"
    box_row "$Y" "${C}▸${N} ${D}Admin     :${N} ${G}${email}${N} ${D}(${first_name} ${last_name})${N}"
    box_row "$Y" "${C}▸${N} ${D}Database  :${N} ${W}${db_name} / ${db_user}${N}"
    box_row "$Y" "${C}▸${N} ${D}Mode      :${N} ${C}${ssl_label}${N} ${D}│ Limit: 100M${N}"
    echo -e " ${Y}╚${HR}╝${N}\n"

    echo -ne " ${G}▸ ${W}Start Official Paymenter installation? ${D}(Y/n)${W}: ${G}"
    read -r go_inst; printf "${N}\n"
    [[ "$go_inst" =~ ^[Nn]$ ]] && { echo -e " ${D}○ Installation cancelled.${N}"; return 0; }

    print_section "01" "PHP ${PHP_VERSION}, MARIADB, REDIS, NGINX & COMPOSER"
    run_step 1 6 "Installing stack + Composer + 100M limit" install_paymenter_pkgs || return 1

    print_section "02" "DOWNLOADING OFFICIAL PAYMENTER RELEASE"
    _dl_paymenter() {
        mkdir -p "$PAYMENTER_DIR"
        cd "$PAYMENTER_DIR" || return 1
        curl -fsSL -o paymenter.tar.gz "$PAYMENTER_RELEASE_URL" || return 1
        tar -xzf paymenter.tar.gz || return 1
        rm -f paymenter.tar.gz
        mkdir -p storage/framework/{sessions,views,cache} storage/logs storage/app/public bootstrap/cache
        chmod -R 775 storage bootstrap/cache 2>/dev/null || true
    }
    run_step 2 6 "Downloading & extracting Paymenter" _dl_paymenter || return 1

    print_section "03" "DATABASE & .ENV CONFIGURATION"
    _setup_paymenter_db() {
        local dcmd esc_pass
        dcmd=$(db_cli)
        esc_pass="${db_pass//\'/\'\'}"
        "$dcmd" -e "CREATE DATABASE IF NOT EXISTS \`${db_name}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" || return 1
        "$dcmd" -e "CREATE USER IF NOT EXISTS '${db_user}'@'127.0.0.1' IDENTIFIED BY '${esc_pass}';" || return 1
        "$dcmd" -e "ALTER USER '${db_user}'@'127.0.0.1' IDENTIFIED BY '${esc_pass}';" 2>/dev/null || true
        "$dcmd" -e "CREATE USER IF NOT EXISTS '${db_user}'@'localhost' IDENTIFIED BY '${esc_pass}';" 2>/dev/null || true
        "$dcmd" -e "ALTER USER '${db_user}'@'localhost' IDENTIFIED BY '${esc_pass}';" 2>/dev/null || true
        "$dcmd" -e "GRANT ALL PRIVILEGES ON \`${db_name}\`.* TO '${db_user}'@'127.0.0.1' WITH GRANT OPTION;" || return 1
        "$dcmd" -e "GRANT ALL PRIVILEGES ON \`${db_name}\`.* TO '${db_user}'@'localhost' WITH GRANT OPTION;" 2>/dev/null || true
        "$dcmd" -e "FLUSH PRIVILEGES;" || return 1
    }
    run_step 3 6 "Creating MariaDB database & user" _setup_paymenter_db || return 1

    _configure_paymenter_app() {
        cd "$PAYMENTER_DIR" || return 1
        [[ ! -f .env && -f .env.example ]] && cp .env.example .env
        update_env_file "APP_NAME" "\"Paymenter\"" "${PAYMENTER_DIR}/.env"
        update_env_file "APP_ENV" "production" "${PAYMENTER_DIR}/.env"
        update_env_file "APP_DEBUG" "false" "${PAYMENTER_DIR}/.env"
        update_env_file "APP_URL" "${proto}://${domain}" "${PAYMENTER_DIR}/.env"
        update_env_file "TRUSTED_PROXIES" "*" "${PAYMENTER_DIR}/.env"
        update_env_file "DB_CONNECTION" "mysql" "${PAYMENTER_DIR}/.env"
        update_env_file "DB_HOST" "127.0.0.1" "${PAYMENTER_DIR}/.env"
        update_env_file "DB_PORT" "3306" "${PAYMENTER_DIR}/.env"
        update_env_file "DB_DATABASE" "${db_name}" "${PAYMENTER_DIR}/.env"
        update_env_file "DB_USERNAME" "${db_user}" "${PAYMENTER_DIR}/.env"
        update_env_file "DB_PASSWORD" "\"${db_pass}\"" "${PAYMENTER_DIR}/.env"
        fix_mariadb_collation

        ensure_composer_installed || return 1
        local cbin
        cbin=$(get_composer_bin)
        if [[ ! -f vendor/autoload.php ]]; then
            COMPOSER_ALLOW_SUPERUSER=1 "$cbin" install --no-dev --optimize-autoloader --no-interaction || return 1
        fi

        ensure_app_key_safe
        php artisan storage:link --no-interaction >/dev/null 2>&1 || true
        php artisan migrate --force --seed --no-interaction || return 1
        create_paymenter_admin_php "$email" "$admin_pass" "$first_name" "$last_name" | grep -q "ADMIN_OK" || return 1
    }
    run_step 4 6 "Running migrations, APP_KEY & admin user" _configure_paymenter_app || return 1

    print_section "04" "QUEUE WORKER, CRONTAB, NGINX & RUNTIME POLISH"
    _setup_paymenter_worker() {
        local cron_line="* * * * * /usr/bin/php ${PAYMENTER_DIR}/artisan schedule:run >> /dev/null 2>&1"
        (crontab -l 2>/dev/null | grep -v 'paymenter/artisan schedule:run' || true; echo "$cron_line") | crontab -
        cat <<EOF > /etc/systemd/system/paymenter.service
[Unit]
Description=Paymenter Queue Worker
After=network.target mariadb.service redis-server.service

[Service]
User=www-data
Group=www-data
Restart=always
ExecStart=/usr/bin/php ${PAYMENTER_DIR}/artisan queue:work --sleep=3 --tries=3
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF
        systemctl daemon-reload
        systemctl enable --now paymenter.service
        systemctl restart paymenter.service
    }
    run_step 5 6 "Setting up paymenter.service & cronjob" _setup_paymenter_worker || return 1

    local cert_full="${CERT_DIR}/fullchain.pem"
    local cert_key="${CERT_DIR}/privkey.pem"

    _setup_paymenter_web() {
        if [[ "$ssl_mode" == "1" ]]; then
            write_paymenter_nginx "$domain" "tunnel" || return 1
        elif [[ "$ssl_mode" == "4" ]]; then
            write_paymenter_nginx "$domain" "http" || return 1
        elif [[ "$ssl_mode" == "3" ]]; then
            systemctl stop nginx 2>/dev/null || true
            if certbot certonly --standalone --non-interactive --agree-tos --email "$email" -d "$domain" && \
               [[ -f "/etc/letsencrypt/live/${domain}/fullchain.pem" ]]; then
                cert_full="/etc/letsencrypt/live/${domain}/fullchain.pem"
                cert_key="/etc/letsencrypt/live/${domain}/privkey.pem"
                write_paymenter_nginx "$domain" "ssl" "$cert_full" "$cert_key" || return 1
            else
                mkdir -p "$CERT_DIR"
                openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
                    -subj "/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${domain}" \
                    -keyout "$cert_key" -out "$cert_full" || return 1
                write_paymenter_nginx "$domain" "ssl" "$cert_full" "$cert_key" || return 1
            fi
        else
            mkdir -p "$CERT_DIR"
            openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
                -subj "/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${domain}" \
                -keyout "$cert_key" -out "$cert_full" || return 1
            write_paymenter_nginx "$domain" "ssl" "$cert_full" "$cert_key" || return 1
        fi
        finalize_paymenter_runtime
    }
    run_step 6 6 "Configuring Nginx, assets & permissions" _setup_paymenter_web || return 1

    cat <<EOF > "$ADMIN_FILE"
========================================
 PAYMENTER OFFICIAL INSTALLATION DETAILS
 Date: $(date)
========================================
Panel URL : ${proto}://${domain}
Admin URL : ${proto}://${domain}/admin
Email     : ${email}
Password  : ${admin_pass}
Name      : ${first_name} ${last_name}

Database  : ${db_name}
DB User   : ${db_user}
DB Pass   : ${db_pass}
========================================
EOF
    chmod 600 "$ADMIN_FILE"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ PAYMENTER INSTALLATION COMPLETE${N}                ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    box_row "$G" "${C}▸${N} ${D}Panel URL :${N} ${G}${BOLD}${proto}://${domain}${N}"
    box_row "$G" "${C}▸${N} ${D}Admin URL :${N} ${C}${proto}://${domain}/admin${N}"
    box_row "$G" "${C}▸${N} ${D}Admin     :${N} ${W}${email}${N}"
    box_row "$G" "${C}▸${N} ${D}Password  :${N} ${Y}${BOLD}${admin_pass}${N}"
    box_row "$G" "${C}▸${N} ${D}Saved To  :${N} ${C}${ADMIN_FILE}${N}"
    if [[ "$ssl_mode" == "1" ]]; then
        box_row "$G" "${Y}▸${N} ${D}Tunnel Tip:${N} ${W}Point Cloudflare Tunnel Service to ${G}http://localhost:80${N}"
    fi
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: USER MANAGEMENT (CUSTOM & AUTO ADMIN)
# ==========================================================
create_user() {
    show_sub_header "PAYMENTER USER MANAGEMENT" "$C"

    if [[ ! -d "$PAYMENTER_DIR" ]]; then
        echo -e " ${R}✕ Panel directory not found (${PAYMENTER_DIR}). Install Paymenter first!${N}"
        return 1
    fi

    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Custom User Create')${N}${D}$(printf '%26.26s' 'php artisan app:user:create')${N}"
    box_row "$C" " ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Auto Create Admin User')${N}${D}$(printf '%26.26s' 'Instant Random Credentials')${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Back to Main Menu')${N}${D}$(printf '%26.26s' 'Cancel')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Choose option ${D}(0-2)${W}: ${G}"
    read -r u_choice
    printf "${N}\n"

    cd "$PAYMENTER_DIR" || return 1

    case "$u_choice" in
        1)
            echo -e " ${C}▸${N} ${W}Launching interactive user creation...${N}\n"
            php artisan app:user:create
            ;;
        2)
            local rand_hex pass_str email_str first_str last_str
            rand_hex=$(openssl rand -hex 3)
            pass_str="Adm@$(generate_random_password 10)"
            email_str="admin_${rand_hex}@sparktech.local"
            first_str="Admin"
            last_str="SKA${rand_hex:0:3}"

            if create_paymenter_admin_php "$email_str" "$pass_str" "$first_str" "$last_str" 2>/dev/null | grep -q "ADMIN_OK"; then
                cat <<EOF > "$ADMIN_FILE"
========================================
 PAYMENTER AUTO ADMIN CREDENTIALS
 Date: $(date)
========================================
Email    : ${email_str}
Password : ${pass_str}
Name     : ${first_str} ${last_str}
========================================
EOF
                chmod 600 "$ADMIN_FILE"
                echo -e " ${G}╔${HR}╗${N}"
                box_row "$G" "${G}${BOLD}✓ AUTO ADMIN USER CREATED${N}                        ${M}${BOLD}SPARK TECH | SKA${N}"
                echo -e " ${G}╠${HR}╣${N}"
                box_empty "$G"
                box_row "$G" "${C}▸${N} ${D}Email    :${N} ${W}${BOLD}${email_str}${N}"
                box_row "$G" "${C}▸${N} ${D}Password :${N} ${Y}${BOLD}${pass_str}${N}"
                box_row "$G" "${C}▸${N} ${D}Saved To :${N} ${C}${ADMIN_FILE}${N}"
                box_empty "$G"
                echo -e " ${G}╚${HR}╝${N}"
            else
                echo -e " ${R}✕ Auto user creation failed! Try Option [1] Custom User Create instead.${N}"
                return 1
            fi
            ;;
        0|"")
            return 0
            ;;
        *)
            echo -e " ${R}✕ Invalid option.${N}"
            ;;
    esac
}

# ==========================================================
# OPTION [3]: UPDATE PAYMENTER (AUTO-COMPOSER + ZERO-500 FIX)
# ==========================================================
update_paymenter() {
    show_sub_header "UPDATE PAYMENTER PANEL" "$Y"

    if [[ ! -d "$PAYMENTER_DIR" ]]; then
        echo -e " ${R}✕ Paymenter not found in ${PAYMENTER_DIR}!${N}"
        return 1
    fi

    _recover_up() {
        (
            cd "$PAYMENTER_DIR" || exit 0
            php artisan up >/dev/null 2>&1 || rm -f storage/framework/down 2>/dev/null || true
            chown -R www-data:www-data "$PAYMENTER_DIR" 2>/dev/null || true
            chmod -R 775 "${PAYMENTER_DIR}/storage" "${PAYMENTER_DIR}/bootstrap/cache" 2>/dev/null || true
        )
    }

    _upd_step1() {
        cd "$PAYMENTER_DIR" || return 1
        php artisan down >/dev/null 2>&1 || true
        curl -fsSL "$PAYMENTER_RELEASE_URL" -o /tmp/paymenter_latest.tar.gz || return 1
        tar -xzf /tmp/paymenter_latest.tar.gz -C "$PAYMENTER_DIR" || { rm -f /tmp/paymenter_latest.tar.gz; return 1; }
        rm -f /tmp/paymenter_latest.tar.gz
        mkdir -p storage/framework/{sessions,views,cache} storage/logs storage/app/public bootstrap/cache
        chmod -R 775 "${PAYMENTER_DIR}/storage" "${PAYMENTER_DIR}/bootstrap/cache" 2>/dev/null || true
    }

    _upd_step2() {
        cd "$PAYMENTER_DIR" || return 1
        ensure_composer_installed || return 1
        local cbin
        cbin=$(get_composer_bin)
        COMPOSER_ALLOW_SUPERUSER=1 "$cbin" install --no-dev --optimize-autoloader --no-interaction
    }

    _upd_step3() {
        cd "$PAYMENTER_DIR" || return 1
        rm -f bootstrap/cache/*.php
        fix_mariadb_collation
        php artisan storage:link --no-interaction >/dev/null 2>&1 || true
        php artisan migrate --force --seed --no-interaction || return 1
    }

    _upd_step4() {
        cd "$PAYMENTER_DIR" || return 1
        php artisan up >/dev/null 2>&1 || rm -f storage/framework/down 2>/dev/null || true
        finalize_paymenter_runtime
    }

    run_step 1 4 "Enabling maintenance & downloading" _upd_step1 || { _recover_up; return 1; }
    run_step 2 4 "Auto-Composer & dependencies" _upd_step2 || { _recover_up; return 1; }
    run_step 3 4 "Running migrations & collation fix" _upd_step3 || { _recover_up; return 1; }
    run_step 4 4 "Assets, perms, workers & bringing UP" _upd_step4 || { _recover_up; return 1; }

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ PAYMENTER UPDATED SUCCESSFULLY${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
}

# ==========================================================
# OPTION [4]: BUILT-IN DOMAIN & SSL MANAGER FOR PAYMENTER
# ==========================================================
domain_ssl_manager() {
    show_sub_header "DOMAIN & SSL MANAGER" "$B"

    if [[ ! -d "$PAYMENTER_DIR" ]]; then
        echo -e " ${R}✕ Paymenter not found in ${PAYMENTER_DIR}! Install it first.${N}"
        return 1
    fi

    echo -ne " ${C}▸ ${W}Enter New Domain ${D}(e.g. billing.yourdomain.com)${W}: ${C}"
    read -r new_domain
    printf "${N}"
    new_domain=$(ascii_clean "$new_domain" | sed -E 's|^https?://||; s|/.*||')
    if [[ -z "$new_domain" ]]; then
        echo -e " ${R}✕ Domain cannot be empty!${N}"
        return 1
    fi

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Cloudflare Tunnel / Proxy (80)')${N}${D}$(printf '%26.26s' 'Port 80 + HTTPS APP_URL')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' "Let's Encrypt SSL (Certbot)")${N}${D}$(printf '%26.26s' 'Auto Free Trusted SSL')${N}"
    box_row "$C" " ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Self-Signed SSL (Port 443)')${N}${D}$(printf '%26.26s' 'For Cloudflare Full SSL')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Plain HTTP Only (Port 80)')${N}${D}$(printf '%26.26s' 'Direct IP / No SSL')${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Cancel')${N}${D}$(printf '%26.26s' 'Back to Menu')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select SSL Mode ${D}(0-4)${W}: ${G}"
    read -r ssl_mode
    printf "${N}\n"

    local cert_full="" cert_key="" proto="https" ng_mode="tunnel"
    case "$ssl_mode" in
        1)
            proto="https"
            ng_mode="tunnel"
            ;;
        2)
            proto="https"
            ng_mode="ssl"
            echo -ne " ${C}▸ ${W}Admin Email for Let's Encrypt ${D}[Default: admin@${new_domain}]${W}: ${C}"
            read -r le_email
            printf "${N}"
            le_email=$(ascii_clean "${le_email:-admin@${new_domain}}")

            _issue_le_cert() {
                export DEBIAN_FRONTEND=noninteractive
                fix_broken_redis_repo
                command -v certbot >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq certbot)
                systemctl stop nginx 2>/dev/null || true
                certbot certonly --standalone --non-interactive --agree-tos --email "$le_email" -d "$new_domain"
            }
            run_step 1 3 "Installing Certbot & issuing SSL" _issue_le_cert || { systemctl start nginx 2>/dev/null || true; return 1; }

            cert_full="/etc/letsencrypt/live/${new_domain}/fullchain.pem"
            cert_key="/etc/letsencrypt/live/${new_domain}/privkey.pem"
            ;;
        3)
            proto="https"
            ng_mode="ssl"
            run_step 1 3 "Generating Self-Signed SSL cert" bash -c "
                mkdir -p '${CERT_DIR}' &&
                openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
                    -subj '/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${new_domain}' \
                    -keyout '${CERT_DIR}/privkey.pem' -out '${CERT_DIR}/fullchain.pem'
            " || return 1

            cert_full="${CERT_DIR}/fullchain.pem"
            cert_key="${CERT_DIR}/privkey.pem"
            ;;
        4)
            proto="http"
            ng_mode="http"
            ;;
        0|"")
            return 0
            ;;
        *)
            echo -e " ${R}✕ Invalid SSL mode.${N}"
            return 1
            ;;
    esac

    _upd_domain_env() {
        cd "$PAYMENTER_DIR" || return 1
        update_env_file "APP_URL" "${proto}://${new_domain}" "${PAYMENTER_DIR}/.env"
        finalize_paymenter_runtime
    }

    run_step 2 3 "Updating .env APP_URL & runtime" _upd_domain_env || return 1
    run_step 3 3 "Updating Nginx config & restarting" write_paymenter_nginx "$new_domain" "$ng_mode" "$cert_full" "$cert_key" || return 1

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ DOMAIN & SSL UPDATED${N}                           ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" "${C}▸${N} ${D}Live Panel URL :${N} ${W}${BOLD}${proto}://${new_domain}${N}"
    if [[ "$ng_mode" == "tunnel" ]]; then
        box_row "$G" "${Y}▸${N} ${D}Tunnel Service :${N} ${G}http://localhost:80${N} ${D}(HTTPS header auto-enabled)${N}"
    fi
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [5]: THEME MANAGER (OBSIDIAN / THAME)
# ==========================================================
install_theme_obsidian() {
    show_sub_header "INSTALL OBSIDIAN / THAME THEME" "$V"

    if [[ ! -d "$PAYMENTER_DIR" ]]; then
        echo -e " ${R}✕ Paymenter not found in ${PAYMENTER_DIR}! Install it first.${N}"
        return 1
    fi

    _theme_deps() {
        export DEBIAN_FRONTEND=noninteractive
        fix_broken_redis_repo
        apt-get update -qq && apt-get install -y -qq git unzip curl || return 1
        ensure_modern_nodejs || return 1
    }
    run_step 1 4 "Installing git, unzip & Node.js 20" _theme_deps || return 1

    run_step 2 4 "Cloning theme repo & extracting files" bash -c "
        rm -rf '${TMP_THEME_DIR}' &&
        git clone --depth=1 '${THEME_REPO}' '${TMP_THEME_DIR}' &&
        mkdir -p '${PAYMENTER_DIR}/themes' '${PAYMENTER_DIR}/extensions/Others' &&
        if [[ -f '${TMP_THEME_DIR}/files.zip' ]]; then
            cp -f '${TMP_THEME_DIR}/files.zip' '${PAYMENTER_DIR}/' &&
            (cd '${PAYMENTER_DIR}' && unzip -o files.zip && rm -f files.zip)
        fi
        if [[ -f '${TMP_THEME_DIR}/thame.zip' ]]; then
            cp -f '${TMP_THEME_DIR}/thame.zip' '${PAYMENTER_DIR}/themes/' &&
            (cd '${PAYMENTER_DIR}/themes' && unzip -o thame.zip && rm -f thame.zip)
        fi
        if [[ -f '${TMP_THEME_DIR}/pages.zip' ]]; then
            cp -f '${TMP_THEME_DIR}/pages.zip' '${PAYMENTER_DIR}/extensions/Others/' &&
            (cd '${PAYMENTER_DIR}/extensions/Others' && unzip -o pages.zip && rm -f pages.zip)
        fi
        if [[ -f '${TMP_THEME_DIR}/Extras.zip' ]]; then
            cp -f '${TMP_THEME_DIR}/Extras.zip' '${PAYMENTER_DIR}/extensions/Others/' &&
            (cd '${PAYMENTER_DIR}/extensions/Others' && unzip -o Extras.zip && rm -f Extras.zip)
        fi
        rm -rf '${TMP_THEME_DIR}'
    " || return 1

    run_step 3 4 "Building UI assets (npm run build)" bash -c "
        cd '${PAYMENTER_DIR}' &&
        npm install &&
        (npm run build obsidian || npm run build)
    " || return 1

    _theme_finalize() {
        cd "$PAYMENTER_DIR" || return 1
        fix_mariadb_collation
        php artisan migrate --force --no-interaction || return 1
        finalize_paymenter_runtime
    }
    run_step 4 4 "Migrating DB, clearing cache & perms" _theme_finalize || return 1

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ OBSIDIAN / THAME THEME INSTALLED${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
}

uninstall_theme_obsidian() {
    show_sub_header "UNINSTALL OBSIDIAN / THAME THEME" "$R"

    if [[ ! -d "$PAYMENTER_DIR" ]]; then
        echo -e " ${R}✕ Paymenter not found in ${PAYMENTER_DIR}!${N}"
        return 1
    fi

    echo -ne " ${R}▸ ${W}Remove Thame/Obsidian theme & revert to default UI? ${D}(y/N)${W}: ${R}"
    read -r conf_t
    printf "${N}"
    [[ ! "$conf_t" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    echo ""
    run_step 1 3 "Removing theme & extension files" bash -c "
        rm -rf '${PAYMENTER_DIR}/themes/thame' '${PAYMENTER_DIR}/themes/obsidian' '${PAYMENTER_DIR}/extensions/Others/pages'
    " || return 1

    _rebuild_default_theme() {
        cd "$PAYMENTER_DIR" || return 1
        ensure_modern_nodejs || return 1
        npm install && npm run build
    }
    run_step 2 3 "Rebuilding default Paymenter assets" _rebuild_default_theme || return 1

    _reset_theme_db() {
        cd "$PAYMENTER_DIR" || return 1
        php -r '
require "vendor/autoload.php";
$app = require_once "bootstrap/app.php";
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();
if (Illuminate\Support\Facades\Schema::hasTable("settings")) {
    Illuminate\Support\Facades\DB::table("settings")->where("key", "theme")->update(["value" => "default"]);
}
' >/dev/null 2>&1 || true
        finalize_paymenter_runtime
    }
    run_step 3 3 "Resetting default theme, caches & perms" _reset_theme_db || return 1

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ THEME UNINSTALLED (DEFAULT RESTORED)${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
}

theme_manager_menu() {
    while true; do
        show_sub_header "PAYMENTER THEME MANAGER (OBSIDIAN)" "$V"

        echo -e " ${V}╔${HR}╗${N}"
        box_row "$V" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'OBSIDIAN / THAME THEME SUITE')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
        echo -e " ${V}╠${HR}╣${N}"
        box_empty "$V"
        box_row "$V" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install Theme (Obsidian)')${N}${D}$(printf '%26.26s' 'Clone, Extract & Build')${N}"
        box_row "$V" " ${R}${BOLD}[2]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall Theme')${N}${D}$(printf '%26.26s' 'Revert to Default Build')${N}"
        box_empty "$V"
        echo -e " ${V}║  ${D}${THIN}${V}  ║${N}"
        box_row "$V" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Back to Main Menu')${N}${D}$(printf '%26.26s' 'Return')${N}"
        echo -e " ${V}╚${HR}╝${N}\n"

        echo -e " ${V}╔═[${M}${BOLD}THEME MANAGER${N}${V}]═[${D}SELECT 0-2${V}]${N}"
        echo -ne " ${V}╚═${M}❯ ${W}"
        read -r t_opt
        printf "${N}"

        case "$t_opt" in
            1)
                transition_anim "Starting Obsidian Theme Installer"
                install_theme_obsidian
                echo ""
                read -rp " Press Enter to return to Theme Manager..."
                ;;
            2)
                transition_anim "Starting Theme Uninstaller"
                uninstall_theme_obsidian
                echo ""
                read -rp " Press Enter to return to Theme Manager..."
                ;;
            0|b|B)
                return 0
                ;;
            *)
                echo -e "\n ${R}✕ Invalid selection! Please choose 0-2.${N}"
                sleep 0.9
                ;;
        esac
    done
}

# ==========================================================
# OPTION [6]: ONE-CLICK WHITE-SCREEN & 500 ERROR AUTO-REPAIR
# ==========================================================
repair_paymenter() {
    show_sub_header "FIX WHITE-SCREEN & 500 ERROR" "$M"

    if [[ ! -d "$PAYMENTER_DIR" ]]; then
        echo -e " ${R}✕ Paymenter not found in ${PAYMENTER_DIR}!${N}"
        return 1
    fi

    local cur_url=""
    cur_url=$(grep -E '^APP_URL=' "${PAYMENTER_DIR}/.env" 2>/dev/null | tail -n 1 | cut -d'=' -f2- | tr -d "\"' \r")
    echo -e " ${C}▸${N} ${D}Current APP_URL :${N} ${W}${cur_url:-Not Set}${N}\n"

    echo -ne " ${C}▸ ${W}Confirm HTTPS URL ${D}[Enter to keep/upgrade to https://]${W}: ${C}"
    read -r fix_url; printf "${N}"
    if [[ -n "$fix_url" ]]; then
        fix_url=$(ascii_clean "$fix_url")
        [[ "$fix_url" != http://* && "$fix_url" != https://* ]] && fix_url="https://${fix_url}"
    elif [[ "$cur_url" == http://* ]]; then
        echo -ne " ${Y}▸ ${W}Upgrade APP_URL from http:// to https:// (fixes Cloudflare white screen)? ${D}(Y/n)${W}: ${G}"
        read -r up_https; printf "${N}"
        if [[ ! "$up_https" =~ ^[Nn]$ ]]; then
            fix_url="${cur_url/http:\/\//https:\/\/}"
        else
            fix_url="$cur_url"
        fi
    else
        fix_url="$cur_url"
    fi

    echo -ne " ${C}▸ ${W}Also reset active theme back to 'default' (if custom theme broke)? ${D}(y/N)${W}: ${C}"
    read -r rst_theme; printf "${N}\n"

    _rep_step1() {
        cd "$PAYMENTER_DIR" || return 1
        [[ -n "$fix_url" ]] && update_env_file "APP_URL" "$fix_url" "${PAYMENTER_DIR}/.env"
        fix_mariadb_collation
        if [[ -f "$NGINX_CONF" ]] && [[ "$fix_url" == https://* ]]; then
            grep -q 'fastcgi_param HTTPS' "$NGINX_CONF" || \
                sed -i '/fastcgi_param SCRIPT_FILENAME/a \        fastcgi_param HTTPS on;' "$NGINX_CONF"
        fi
    }

    _rep_step2() {
        cd "$PAYMENTER_DIR" || return 1
        ensure_composer_installed || true
        if [[ ! -f vendor/autoload.php ]]; then
            local cbin
            cbin=$(get_composer_bin)
            COMPOSER_ALLOW_SUPERUSER=1 "$cbin" install --no-dev --optimize-autoloader --no-interaction || return 1
        fi
        php artisan migrate --force --no-interaction || return 1
        if [[ "$rst_theme" =~ ^[Yy]$ ]]; then
            php -r '
require "vendor/autoload.php";
$app = require_once "bootstrap/app.php";
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();
if (Illuminate\Support\Facades\Schema::hasTable("settings")) {
    Illuminate\Support\Facades\DB::table("settings")->where("key", "theme")->update(["value" => "default"]);
}
' >/dev/null 2>&1 || true
        fi
    }

    _rep_step3() {
        cd "$PAYMENTER_DIR" || return 1
        php artisan up >/dev/null 2>&1 || rm -f storage/framework/down 2>/dev/null || true
        finalize_paymenter_runtime
    }

    run_step 1 3 "Fixing APP_URL, HTTPS proxy & collation" _rep_step1 || return 1
    run_step 2 3 "Verifying vendor, migrations & theme" _rep_step2 || return 1
    run_step 3 3 "Fixing assets, storage perms & restart" _rep_step3 || return 1

    echo -e "\n ${G}${BOLD}✓ REPAIR COMPLETE${N} ${D}│${N} ${W}Test in Incognito: ${C}${fix_url:-your domain}${N}"
    if [[ -f "${PAYMENTER_DIR}/storage/logs/laravel.log" ]] && grep -q 'ERROR:' "${PAYMENTER_DIR}/storage/logs/laravel.log" 2>/dev/null; then
        echo -e "\n ${Y}▸ Latest Laravel Error Entry (for reference):${N}"
        grep 'ERROR:' "${PAYMENTER_DIR}/storage/logs/laravel.log" | tail -n 3 | sed 's/^/   /'
    fi
}

# ==========================================================
# OPTION [7]: UNINSTALL PAYMENTER
# ==========================================================
uninstall_paymenter() {
    show_sub_header "UNINSTALL PAYMENTER PANEL" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & deletes paymenter.service and scheduled cronjob${N}"
    echo -e " ${W}▸ Deletes ${PAYMENTER_DIR}, Nginx config & drops Paymenter database${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to uninstall Paymenter? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Uninstallation cancelled.${N}"; return 0; }

    local db_name="paymenter" db_user="paymenter"
    if [[ -f "${PAYMENTER_DIR}/.env" ]]; then
        db_name=$(grep -E '^DB_DATABASE=' "${PAYMENTER_DIR}/.env" | head -n 1 | cut -d'=' -f2- | tr -d "\"' \r")
        db_user=$(grep -E '^DB_USERNAME=' "${PAYMENTER_DIR}/.env" | head -n 1 | cut -d'=' -f2- | tr -d "\"' \r")
        [[ -z "$db_name" ]] && db_name="paymenter"
        [[ -z "$db_user" ]] && db_user="paymenter"
    fi

    echo ""
    run_step 1 4 "Stopping service & cleaning cronjob" bash -c "
        systemctl stop paymenter.service 2>/dev/null || true
        systemctl disable paymenter.service 2>/dev/null || true
        rm -f /etc/systemd/system/paymenter.service
        systemctl daemon-reload
        (crontab -l 2>/dev/null | grep -v 'paymenter/artisan schedule:run' || true) | crontab - 2>/dev/null || true
    "

    run_step 2 4 "Deleting panel files & saved creds" rm -rf "$PAYMENTER_DIR" "$ADMIN_FILE" "$CERT_DIR"

    run_step 3 4 "Dropping Paymenter database (${db_name})" bash -c "
        SQL_BIN=\$(command -v mariadb || command -v mysql || true)
        if [[ -n \"\$SQL_BIN\" ]]; then
            \"\$SQL_BIN\" -u root -e \"DROP DATABASE IF EXISTS \\\`${db_name}\\\`;\" 2>/dev/null || true
            \"\$SQL_BIN\" -u root -e \"DROP USER IF EXISTS '${db_user}'@'127.0.0.1';\" 2>/dev/null || true
            \"\$SQL_BIN\" -u root -e \"DROP USER IF EXISTS '${db_user}'@'localhost';\" 2>/dev/null || true
            \"\$SQL_BIN\" -u root -e \"FLUSH PRIVILEGES;\" 2>/dev/null || true
        fi
    "

    run_step 4 4 "Removing Nginx config & reloading" bash -c "
        rm -f /etc/nginx/sites-enabled/paymenter.conf /etc/nginx/sites-available/paymenter.conf /etc/nginx/conf.d/99-paymenter-upload.conf
        nginx -t 2>/dev/null && systemctl reload nginx 2>/dev/null || true
    "

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ PAYMENTER REMOVED (WINGS UNTOUCHED)${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
}

exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_row "$M" "                           ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "        ${C}Thank you for using ${W}${BOLD}PAYMENTER MANAGER ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down Paymenter Manager safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}PAYMENTER${N}${C}]═[${D}SELECT 0-7${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r choice
    printf "${N}"

    case "$choice" in
        1)
            transition_anim "Launching Official Paymenter Installer"
            install_paymenter
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            transition_anim "Opening User Management"
            create_user
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            transition_anim "Starting Paymenter Updater"
            update_paymenter
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            transition_anim "Opening Domain & SSL Manager"
            domain_ssl_manager
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            transition_anim "Opening Obsidian Theme Manager"
            theme_manager_menu
            ;;
        6)
            transition_anim "Launching White-Screen & 500 Repair"
            repair_paymenter
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        7)
            transition_anim "Opening Paymenter Uninstaller"
            uninstall_paymenter
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            exit_animation
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-7.${N}"
            sleep 0.9
            ;;
    esac
done
