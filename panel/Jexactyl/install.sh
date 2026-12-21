#!/usr/bin/env bash
# ==============================================================================
#  JEXACTYL AUTO-DEPLOY v11.0 — SPARK TECH | SKA
# ==============================================================================

set -o pipefail

TMP_LOG="/tmp/.spark_jexactyl_$$.log"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

if [[ "$EUID" -ne 0 ]]; then
    echo -e "\e[91m ✕ Run as root: sudo bash $0\e[0m"
    exit 1
fi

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

BOX_W=75
HR=$(printf '═%.0s' $(seq 1 "$BOX_W"))
LINE=$(printf '─%.0s' $(seq 1 "$BOX_W"))

PANEL_DIR="/var/www/jexactyl"
CERT_DIR="/etc/certs/jx"
NGINX_CONF="/etc/nginx/sites-available/panel.conf"
CRED_FILE="/root/jexactyl_credentials.txt"
DB_NAME="jexactyl"
DB_USER="jexactyl"
DB_PASS=""

DOMAIN=""
USERNAME=""
PASSWORD=""
OS_ID=""
OS_VER=""
OS_CODENAME=""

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
    pad=$((BOX_W - 1 - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s${col}║${N}\n" "$content" "$pad" ""
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

type_write() {
    local text="$1"
    local delay="${2:-0.012}"
    printf "\e[?25l"
    for ((i=0; i<${#text}; i++)); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
    echo ""
    printf "\e[?25h"
}

loading_bar() {
    printf "\e[?25l"
    printf "  ${D}[${N}"
    for ((i=1; i<=25; i++)); do
        printf "${C}#${N}"
        sleep 0.018
    done
    printf "${D}]${N} ${G}COMPLETE${N}\n"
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
        tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        echo ""
        return "$rc"
    fi
}

print_section() {
    echo -e "\n ${M}${BOLD}◈ STEP $1 ${D}─ ${W}$2${N}"
    echo -e " ${D}${LINE}${N}"
}

# Exact 75-char inner box width: 4 left + 66 art + 5 right = 75
show_header() {
    clear
    local now_hm
    now_hm=$(date +"%H:%M")
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    echo -e " ${M}║${N}    ${C}${BOLD}     ██╗███████╗██╗  ██╗ █████╗  ██████╗████████╗██╗   ██╗██╗     ${N}     ${M}║${N}"
    echo -e " ${M}║${N}    ${C}${BOLD}     ██║██╔════╝╚██╗██╔╝██╔══██╗██╔════╝╚══██╔══╝╚██╗ ██╔╝██║     ${N}     ${M}║${N}"
    echo -e " ${M}║${N}    ${V}${BOLD}     ██║█████╗   ╚███╔╝ ███████║██║        ██║    ╚████╔╝ ██║     ${N}     ${M}║${N}"
    echo -e " ${M}║${N}    ${V}${BOLD}██   ██║██╔══╝   ██╔██╗ ██╔══██║██║        ██║     ╚██╔╝  ██║     ${N}     ${M}║${N}"
    echo -e " ${M}║${N}    ${B}${BOLD}╚█████╔╝███████╗██╔╝ ██╗██║  ██║╚██████╗   ██║      ██║   ███████╗${N}     ${M}║${N}"
    echo -e " ${M}║${N}    ${D}${BOLD} ╚════╝ ╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝   ╚═╝      ╚═╝   ╚══════╝${N}     ${M}║${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    printf " ${M}║${N}     ${G}● ONLINE${N}   ${D}│${N}   ${W}${BOLD}JEXACTYL v1.0.0${N}   ${D}│${N}   ${Y}${BOLD}SPARK TECH | SKA${N}   ${D}│${N}   ${C}%-5.5s${N}      ${M}║${N}\n" "$now_hm"
    echo -e " ${M}╚${HR}╝${N}\n"
}

detect_os() {
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        OS_ID="${ID,,}"
        OS_VER="${VERSION_ID:-}"
        OS_CODENAME="${VERSION_CODENAME:-}"
        return 0
    fi
    echo -e " ${R}✕ OS detect failed${N}"
    return 1
}

ver_ge_2204() {
    local major minor
    major=$(cut -d. -f1 <<< "${OS_VER:-0}")
    minor=$(cut -d. -f2 <<< "${OS_VER:-0}")
    [[ "${major:-0}" -gt 22 ]] || { [[ "${major:-0}" -eq 22 && "${minor:-0}" -ge 4 ]]; }
}

install_stack() {
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y || return 1

    if [[ "$OS_ID" == "ubuntu" ]]; then
        apt-get install -y software-properties-common curl apt-transport-https ca-certificates gnupg lsb-release openssl cron || return 1
        LC_ALL=C.UTF-8 add-apt-repository -y ppa:ondrej/php || return 1
    else
        apt-get install -y curl apt-transport-https ca-certificates gnupg lsb-release openssl cron || return 1
        local code="${OS_CODENAME:-$(lsb_release -cs 2>/dev/null || echo 'bookworm')}"
        mkdir -p /usr/share/keyrings
        curl -fsSL https://packages.sury.org/php/apt.gpg | gpg --dearmor --yes -o /usr/share/keyrings/sury-php.gpg
        echo "deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ ${code} main" > /etc/apt/sources.list.d/sury-php.list
    fi

    mkdir -p /usr/share/keyrings
    curl -fsSL https://packages.redis.io/gpg | gpg --dearmor --yes -o /usr/share/keyrings/redis-archive-keyring.gpg
    local rcode="${OS_CODENAME:-$(lsb_release -cs 2>/dev/null || echo '')}"
    [[ -n "$rcode" ]] && echo "deb [signed-by=/usr/share/keyrings/redis-archive-keyring.gpg] https://packages.redis.io/deb ${rcode} main" > /etc/apt/sources.list.d/redis.list

    if [[ "$OS_ID" == "ubuntu" ]] && ver_ge_2204; then
        true
    else
        curl -LsS https://r.mariadb.com/downloads/mariadb_repo_setup | bash || true
    fi

    apt-get update -y || return 1
    apt-get install -y \
        php8.1 php8.1-{cli,gd,mysql,pdo,mbstring,tokenizer,bcmath,xml,fpm,curl,zip} \
        mariadb-server nginx tar unzip git redis-server || return 1

    if ! command -v composer >/dev/null 2>&1; then
        curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer || return 1
    fi

    systemctl enable --now nginx mariadb redis-server php8.1-fpm cron || return 1
}

setup_nginx_conf() {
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

    tee "$NGINX_CONF" > /dev/null <<EOF
server {
    listen 80;
    server_name ${DOMAIN};
    return 301 https://\$host\$request_uri;
}

server {
${ssl_line}
${http2_line}
    server_name ${DOMAIN};

    root ${PANEL_DIR}/public;
    index index.php index.html;

    access_log /var/log/nginx/jexactyl.app-access.log;
    error_log  /var/log/nginx/jexactyl.app-error.log warn;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

    ssl_certificate ${CERT_DIR}/fullchain.pem;
    ssl_certificate_key ${CERT_DIR}/privkey.pem;
    ssl_session_cache shared:SSL:10m;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;
    ssl_session_timeout 1d;
    ssl_session_tickets off;

    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header X-Robots-Tag none;
    add_header X-Frame-Options DENY;
    add_header Referrer-Policy strict-origin-when-cross-origin;
    add_header Content-Security-Policy "frame-ancestors 'self'";

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        include fastcgi_params;
        fastcgi_pass unix:/run/php/php8.1-fpm.sock;
        fastcgi_index index.php;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTP_PROXY "";
        fastcgi_param PHP_VALUE "upload_max_filesize=100M post_max_size=100M memory_limit=512M max_execution_time=300";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 32k;
        fastcgi_buffers 8 32k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }

    location ~* \.(css|js|jpg|jpeg|png|gif|ico|svg|woff|woff2|ttf|eot)\$ {
        expires 30d;
        access_log off;
        add_header Cache-Control "public, no-transform";
    }
}
EOF

    ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/panel.conf
    rm -f /etc/nginx/sites-enabled/default
    nginx -t && systemctl restart nginx
}

# --- BOOT SEQUENCE ---
show_header
echo -e "  ${C}BOOT PROTOCOLS${N}"
printf "  ${D}├─ KERNEL :${N} "; type_write "Initializing core deployment modules..."
printf "  ${D}├─ MEMORY :${N} "; type_write "Allocating virtual server resources..."
printf "  ${D}└─ STATUS :${N} "; loading_bar
echo -e "${D}${LINE}${N}"

detect_os || exit 1
echo -e "  ${G}✓ Detected OS:${N} ${W}${OS_ID} ${OS_VER}${N}"

# --- CONFIG INPUT ---
while true; do
    echo -e "\n  ${Y}CONFIGURATION REQUIRED${N}"
    echo -ne "  ${W}Enter Target Domain${N} ${D}(panel.example.com):${N} "
    read -r DOMAIN
    DOMAIN=${DOMAIN:-panel.example.com}
    DOMAIN=$(ascii_clean "$DOMAIN")

    echo -e "  ${D}Target Locked :${N} ${W}${DOMAIN}${N}"
    echo -ne "  ${C}Confirm deployment? (y/n):${N} "
    read -r CONFIRM
    [[ "$CONFIRM" =~ ^[Yy]$ ]] && { echo -e "  ${G}✔ Identity Confirmed.${N}"; break; }
    echo -e "  ${R}⚠ Re-initializing input...${N}"
done

echo -e "\n  ${M}CREDENTIAL SETUP${N}"
echo -ne "  ${D}├─ Username${N} ${W}(default: admin)${D}:${N} "
read -r USERNAME
USERNAME=${USERNAME:-admin}

echo -ne "  ${D}└─ Password${N} ${W}(default: admin)${D}:${N} "
read -r PASSWORD
PASSWORD=${PASSWORD:-admin}

DB_PASS=$(openssl rand -base64 16 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c 16)
[[ -z "$DB_PASS" ]] && DB_PASS="Jx_$(date +%s)"

echo -e "\n ${M}╔${HR}╗${N}"
box_row "$M" "  ${C}DEPLOYMENT MANIFEST${N}  ${D}│${N}  ${Y}SPARK TECH | SKA${N}"
echo -e " ${M}╠${HR}╣${N}"
box_row "$M" "  ${D}DOMAIN   :${N} ${W}${DOMAIN}${N}"
box_row "$M" "  ${D}USER     :${N} ${W}${USERNAME}${N}"
box_row "$M" "  ${D}DB NAME  :${N} ${W}${DB_NAME} / ${DB_USER}${N}"
echo -e " ${M}╚${HR}╝${N}"

# --- EXECUTION ---
print_section "01" "PACKAGES, PHP 8.1, MARIADB, REDIS & NGINX"
run_step 1 4 "Installing OS stack & Composer" install_stack || exit 1

print_section "02" "DOWNLOADING & CONFIGURING JEXACTYL"
run_step 2 4 "Downloading & extracting panel" bash -c "
    mkdir -p '${PANEL_DIR}' && cd '${PANEL_DIR}' &&
    curl -fsSL -o panel.tar.gz https://github.com/jexactyl/jexactyl/releases/latest/download/panel.tar.gz &&
    tar -xzf panel.tar.gz && rm -f panel.tar.gz &&
    chmod -R 755 storage/* bootstrap/cache/
" || exit 1

run_step 3 4 "Creating DB, .env & migrations" bash -c "
    mariadb -e \"CREATE DATABASE IF NOT EXISTS \\\`${DB_NAME}\\\`;\" &&
    mariadb -e \"CREATE USER IF NOT EXISTS '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${DB_PASS}';\" &&
    mariadb -e \"ALTER USER '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${DB_PASS}';\" &&
    mariadb -e \"GRANT ALL PRIVILEGES ON \\\`${DB_NAME}\\\`.* TO '${DB_USER}'@'127.0.0.1' WITH GRANT OPTION;\" &&
    mariadb -e \"FLUSH PRIVILEGES;\" &&
    cd '${PANEL_DIR}' &&
    cp -f .env.example .env &&
    APP_KEY_VAL=\"base64:\$(openssl rand -base64 32)\" &&
    sed -i \"s|APP_URL=.*|APP_URL=https://${DOMAIN}|g\" .env &&
    sed -i \"s|DB_DATABASE=.*|DB_DATABASE=${DB_NAME}|g\" .env &&
    sed -i \"s|DB_USERNAME=.*|DB_USERNAME=${DB_USER}|g\" .env &&
    sed -i \"s|DB_PASSWORD=.*|DB_PASSWORD=${DB_PASS}|g\" .env &&
    sed -i \"s|APP_KEY=.*|APP_KEY=\${APP_KEY_VAL}|g\" .env &&
    grep -q '^APP_ENVIRONMENT_ONLY=' .env || echo 'APP_ENVIRONMENT_ONLY=false' >> .env &&
    COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction &&
    php artisan migrate --seed --force &&
    chown -R www-data:www-data '${PANEL_DIR}'
" || exit 1

print_section "03" "CRON, SSL, NGINX & QUEUE WORKER"
run_step 4 4 "Configuring SSL, Nginx & panel.service" bash -c "
    CRON_LINE='* * * * * php ${PANEL_DIR}/artisan schedule:run >> /dev/null 2>&1'
    (crontab -l 2>/dev/null | grep -v 'jexactyl/artisan schedule:run'; echo \"\$CRON_LINE\") | crontab - &&
    mkdir -p '${CERT_DIR}' &&
    openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
        -subj '/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${DOMAIN}' \
        -keyout '${CERT_DIR}/privkey.pem' -out '${CERT_DIR}/fullchain.pem' &&
    tee /etc/systemd/system/panel.service > /dev/null <<'SVC'
[Unit]
Description=Jexactyl Queue Worker
After=redis-server.service

[Service]
User=www-data
Group=www-data
Restart=always
ExecStart=/usr/bin/php /var/www/jexactyl/artisan queue:work --queue=high,standard,low --sleep=3 --tries=3
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
SVC
    systemctl daemon-reload && systemctl enable --now redis-server panel.service
" && setup_nginx_conf || exit 1

print_section "04" "FINALIZING ENV & ADMIN USER"
cd "$PANEL_DIR" || exit 1
TZ_VAL=$(timedatectl show --property=Timezone --value 2>/dev/null || echo "UTC")
sed -i '/^APP_ENVIRONMENT_ONLY=/d' .env
echo "APP_ENVIRONMENT_ONLY=false" >> .env
sed -i "s|APP_TIMEZONE=.*|APP_TIMEZONE=${TZ_VAL}|g" .env
sed -i '/^RECAPTCHA_ENABLED=/d' .env && echo 'RECAPTCHA_ENABLED=false' >> .env
sed -i '/^APP_NAME=/d' .env && echo 'APP_NAME="SPARK TECH"' >> .env
php artisan config:clear && php artisan cache:clear && php artisan view:clear && php artisan config:cache
chown -R www-data:www-data "$PANEL_DIR"
php artisan p:location:make --short=IN --long="India" 2>/dev/null || true
php artisan p:user:make -n --email="admin@gmail.com" --username="${USERNAME}" --password="${PASSWORD}" --admin=1 --name-first=My --name-last=Admin 2>/dev/null || true
systemctl restart panel.service nginx

cat <<EOF > "$CRED_FILE"
Panel URL: https://${DOMAIN}
Admin User: ${USERNAME}
Admin Pass: ${PASSWORD}
DB Name: ${DB_NAME}
DB User: ${DB_USER}
DB Pass: ${DB_PASS}
EOF
chmod 600 "$CRED_FILE"

echo ""
echo -e " ${G}╔${HR}╗${N}"
box_row "$G" "  ${G}${BOLD}✔ SYSTEM DEPLOYED SUCCESSFULLY${N}  ${D}│${N}  ${Y}${BOLD}SPARK TECH | SKA${N}"
echo -e " ${G}╠${HR}╣${N}"
box_row "$G" "  ${D}Panel URL   :${N} ${C}https://${DOMAIN}${N}"
box_row "$G" "  ${D}Credentials :${N} ${W}${CRED_FILE}${N}"
echo -e " ${G}╚${HR}╝${N}"
