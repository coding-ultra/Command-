#!/usr/bin/env bash
# ==============================================================================
#  WHMCS AUTO INSTALLER & MANAGER (Nginx + PHP 8.4 + ionCube) — SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_whmcs_$$.log"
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
WEBROOT="/var/www/whmcs"
NGINX_CONF="/etc/nginx/sites-available/whmcs.conf"
CERT_DIR="/etc/certs/whmcs"
CRED_FILE="/root/whmcs_credentials.txt"
WHMCS_ZIP_URL="https://files.catbox.moe/2ba11q.zip"

DOMAIN=""
DB_NAME="whmcs"
DB_USER="whmcsuser"
DB_PASS=""

# Cached Telemetry
OS_ID=""
OS_CODENAME=""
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
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-localhost}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        OS_ID="${ID,,}"
        OS_CODENAME="${VERSION_CODENAME:-}"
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

# Startup Splash Animation (WHMCS Logo — Exact 75-char inner box)
startup_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_empty "$C"
    box_row "$C" "                      ${M}${BOLD}█   █╗ █ █╗ █▄ ▄█╗ █▀▀╗ █▀▀╗${N}"
    box_row "$C" "                      ${V}${BOLD}█ █ █║ █▀█║ █ ▀ █║ █╔═╝ ▀▀█╗${N}"
    box_row "$C" "                      ${B}${BOLD} ▀ ▀╝  ▀ ▀╝ ▀   ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$C"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" "      ${M}✦${N}  ${W}${BOLD}WHMCS MANAGER${N}  ${C}|${N}  ${W}NGINX + PHP 8.4${N}  ${C}|${N}  ${Y}${BOLD}SPARK TECH | SKA${N}  ${M}✦${N}"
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
        printf "\r ${M}${spin[$sidx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${W}%3d%% ${D}Loading WHMCS Manager...${N}" "$p"
        sleep 0.025
    done
    printf "\r ${G}✓ ${C}[${G}%s${C}] ${G}100%% ${W}SPARK TECH | SKA!      ${N}\n" "$(printf '█%.0s' {1..42})"
    sleep 0.3
    printf "\e[?25h"
}

show_header() {
    clear
    get_sys_info
    local w_stat
    if [[ -d "$WEBROOT" ]]; then
        w_stat="${G}● INSTALLED${N}"
    else
        w_stat="${R}○ NOT INSTALLED${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    box_row "$M" "                      ${C}${BOLD}█   █╗ █ █╗ █▄ ▄█╗ █▀▀╗ █▀▀╗${N}"
    box_row "$M" "                      ${V}${BOLD}█ █ █║ █▀█║ █ ▀ █║ █╔═╝ ▀▀█╗${N}"
    box_row "$M" "                      ${B}${BOLD} ▀ ▀╝  ▀ ▀╝ ▀   ▀╝ ▀▀▀╝ ▀▀▀╝${N}"
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "${w_stat} ${D}│${N} ${D}OS:${N} ${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${N} ${C}${SYS_RAM}${N} ${D}│${N} ${D}IP:${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" "${M}◈${N}  ${W}${BOLD}$(printf '%-42.42s' 'WHMCS AUTO INSTALLER & MANAGER')${N}${D}$(printf '%24.24s' '[ SPARK TECH | SKA ]')${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install WHMCS')${N}${D}$(printf '%26.26s' 'Nginx + PHP 8.4 + ionCube')${N}"
    box_row "$C" " ${B}${BOLD}[2]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Domain & SSL Manager')${N}${D}$(printf '%26.26s' 'Certbot / Self-Signed SSL')${N}"
    box_row "$C" " ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Restart & Check Services')${N}${D}$(printf '%26.26s' 'Nginx, PHP 8.4 & MariaDB')${N}"
    box_row "$C" " ${R}${BOLD}[4]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall WHMCS')${N}${D}$(printf '%26.26s' 'Files, DB, Cron & Nginx')${N}"
    box_empty "$C"
    echo -e " ${C}║  ${D}${THIN}${C}  ║${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Exit WHMCS Manager')${N}${D}$(printf '%26.26s' 'Close Session')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

show_sub_header() {
    local title
    title=$(ascii_clean "$1")
    local border_col="${2:-$C}"
    clear
    echo ""
    echo -e " ${border_col}╔${HR}╗${N}"
    box_row "$border_col" "${M}✦${N} ${C}${BOLD}WHMCS${N}  ${D}»${N}  ${W}${BOLD}${title:0:56}${N}"
    echo -e " ${border_col}╚${HR}╝${N}\n"
}

# ==========================================================
# INSTALLATION STEP HELPERS
# ==========================================================
install_php84_stack() {
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y || return 1
    apt-get install -y wget curl unzip openssl ca-certificates gnupg lsb-release cron || return 1

    if [[ "$OS_ID" == "ubuntu" ]]; then
        apt-get install -y software-properties-common || return 1
        LC_ALL=C.UTF-8 add-apt-repository -y ppa:ondrej/php || return 1
    else
        local code="${OS_CODENAME:-$(lsb_release -cs 2>/dev/null || echo 'bookworm')}"
        mkdir -p /usr/share/keyrings
        curl -fsSL https://packages.sury.org/php/apt.gpg | gpg --dearmor --yes -o /usr/share/keyrings/sury-php.gpg
        echo "deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ ${code} main" > /etc/apt/sources.list.d/sury-php.list
    fi

    apt-get update -y || return 1
    apt-get install -y \
        nginx mariadb-server \
        php8.4 php8.4-fpm php8.4-cli php8.4-common \
        php8.4-mysql php8.4-curl php8.4-xml \
        php8.4-mbstring php8.4-gd php8.4-zip \
        php8.4-intl php8.4-bcmath php8.4-soap || return 1

    systemctl enable --now nginx mariadb php8.4-fpm cron || return 1
}

install_ioncube_loader() {
    local php_ext_dir arch_url
    php_ext_dir=$(php8.4 -i | awk -F'=> ' '/^extension_dir/ {print $2; exit}')
    [[ -z "$php_ext_dir" ]] && php_ext_dir=$(php8.4 -i | grep "^extension_dir" | awk '{print $NF}')

    if [[ "$(uname -m)" == "aarch64" ]]; then
        arch_url="https://downloads.ioncube.com/loader_downloads/ioncube_loaders_lin_aarch64.tar.gz"
    else
        arch_url="https://downloads.ioncube.com/loader_downloads/ioncube_loaders_lin_x86-64.tar.gz"
    fi

    rm -rf /tmp/ioncube /tmp/ioncube.tar.gz
    curl -fsSL -o /tmp/ioncube.tar.gz "$arch_url" || return 1
    tar -xzf /tmp/ioncube.tar.gz -C /tmp || return 1

    if [[ ! -f "/tmp/ioncube/ioncube_loader_lin_8.4.so" ]]; then
        echo "ioncube_loader_lin_8.4.so not found in archive." >&2
        rm -rf /tmp/ioncube /tmp/ioncube.tar.gz
        return 1
    fi

    cp -f "/tmp/ioncube/ioncube_loader_lin_8.4.so" "${php_ext_dir}/" || return 1
    printf "; priority=00\nzend_extension=ioncube_loader_lin_8.4.so\n" > /etc/php/8.4/mods-available/ioncube.ini
    phpenmod -v 8.4 ioncube || true

    ln -sf /etc/php/8.4/mods-available/ioncube.ini /etc/php/8.4/fpm/conf.d/00-ioncube.ini
    ln -sf /etc/php/8.4/mods-available/ioncube.ini /etc/php/8.4/cli/conf.d/00-ioncube.ini
    rm -f /etc/php/8.4/fpm/conf.d/20-ioncube.ini /etc/php/8.4/cli/conf.d/20-ioncube.ini

    systemctl restart php8.4-fpm || return 1
    rm -rf /tmp/ioncube /tmp/ioncube.tar.gz
}

setup_whmcs_db_and_cron() {
    local sql_bin
    sql_bin=$(command -v mariadb || command -v mysql)
    [[ -z "$sql_bin" ]] && { echo "MariaDB/MySQL binary not found." >&2; return 1; }

    "$sql_bin" -e "CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`;" || return 1
    "$sql_bin" -e "CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASS}';" || return 1
    "$sql_bin" -e "ALTER USER '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASS}';" || return 1
    "$sql_bin" -e "CREATE USER IF NOT EXISTS '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${DB_PASS}';" || return 1
    "$sql_bin" -e "ALTER USER '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${DB_PASS}';" || return 1
    "$sql_bin" -e "GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'localhost';" || return 1
    "$sql_bin" -e "GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'127.0.0.1';" || return 1
    "$sql_bin" -e "FLUSH PRIVILEGES;" || return 1

    local cron_line="*/5 * * * * /usr/bin/php8.4 -q ${WEBROOT}/crons/cron.php"
    (crontab -l 2>/dev/null | grep -v "${WEBROOT}/crons/cron.php" || true; echo "$cron_line") | crontab -
}

download_extract_whmcs() {
    mkdir -p "$WEBROOT" || return 1
    rm -f /tmp/whmcs.zip
    curl -fsSL -o /tmp/whmcs.zip "$WHMCS_ZIP_URL" || return 1
    unzip -qo /tmp/whmcs.zip -d "$WEBROOT" || { rm -f /tmp/whmcs.zip; return 1; }
    rm -f /tmp/whmcs.zip

    chown -R www-data:www-data "$WEBROOT"
    find "$WEBROOT" -type d -exec chmod 755 {} \;
    find "$WEBROOT" -type f -exec chmod 644 {} \;
}

write_whmcs_nginx_http() {
    local domain="$1"
    cat > "$NGINX_CONF" <<EOF
server {
    listen 80;
    server_name ${domain};

    root ${WEBROOT};
    index index.php index.html;

    client_max_body_size 100M;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.4-fpm.sock;
        fastcgi_read_timeout 300;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF
    ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/whmcs.conf
    rm -f /etc/nginx/sites-enabled/default /etc/nginx/sites-enabled/whmcs
    nginx -t && systemctl restart nginx
}

write_whmcs_nginx_https() {
    local domain="$1"
    local cert_full="$2"
    local cert_key="$3"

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

    cat > "$NGINX_CONF" <<EOF
server {
    listen 80;
    server_name ${domain};
    return 301 https://\$host\$request_uri;
}

server {
${ssl_line}
${http2_line}
    server_name ${domain};

    root ${WEBROOT};
    index index.php index.html;

    client_max_body_size 100M;

    ssl_certificate ${cert_full};
    ssl_certificate_key ${cert_key};
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.4-fpm.sock;
        fastcgi_read_timeout 300;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF
    ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/whmcs.conf
    rm -f /etc/nginx/sites-enabled/default /etc/nginx/sites-enabled/whmcs
    nginx -t && systemctl restart nginx
}

# ==========================================================
# OPTION [1]: INSTALL WHMCS
# ==========================================================
install_whmcs() {
    show_sub_header "INSTALL WHMCS (NGINX + PHP 8.4 + IONCUBE)" "$G"
    get_sys_info

    while true; do
        echo -e " ${M}${BOLD}◈ DOMAIN & DATABASE SETUP${N}"
        echo -e " ${D}${LINE}${N}"
        echo -ne " ${C}▸ ${W}Enter Domain ${D}(e.g. billing.example.com)${W}: ${C}"
        read -r DOMAIN
        printf "${N}"
        DOMAIN=$(ascii_clean "$DOMAIN" | sed -E 's|^https?://||; s|/.*||')
        if [[ -z "$DOMAIN" ]]; then
            echo -e " ${R}✕ Domain cannot be empty!${N}\n"
            continue
        fi

        local def_pass
        def_pass=$(openssl rand -base64 16 2>/dev/null | tr -dc 'A-Za-z0-9' | head -c 14)
        [[ -z "$def_pass" ]] && def_pass="WhmcsPass2026"

        echo -ne " ${C}▸ ${W}Set DB Password ${D}[Default: ${def_pass}]${W}: ${C}"
        read -r DB_PASS
        printf "${N}"
        DB_PASS=$(ascii_clean "${DB_PASS:-$def_pass}")

        echo -e "\n ${G}✓ ${D}Domain   ${C}▸ ${W}${BOLD}${DOMAIN}${N}"
        echo -e " ${G}✓ ${D}Database ${C}▸ ${W}${DB_NAME} / ${DB_USER}${N}"
        echo -e " ${G}✓ ${D}DB Pass  ${C}▸ ${Y}${BOLD}${DB_PASS}${N}"
        echo -ne " ${Y}▸ ${W}Confirm installation? ${D}(y/n)${W}: ${G}"
        read -r conf
        printf "${N}"
        [[ "$conf" =~ ^[Yy]$ ]] && break
        echo ""
    done

    print_section "01" "NGINX, MARIADB & PHP 8.4 + IONCUBE"
    run_step 1 5 "Installing Nginx, MariaDB & PHP 8.4" install_php84_stack || return 1
    run_step 2 5 "Installing ionCube Loader (PHP 8.4)" install_ioncube_loader || return 1

    print_section "02" "DATABASE, CRON & WHMCS FILES"
    run_step 3 5 "Creating WHMCS database & cronjob" setup_whmcs_db_and_cron || return 1
    run_step 4 5 "Downloading & extracting WHMCS" download_extract_whmcs || return 1

    print_section "03" "NGINX VIRTUAL HOST"
    run_step 5 5 "Configuring Nginx for ${DOMAIN}" write_whmcs_nginx_http "$DOMAIN" || return 1

    cat <<EOF > "$CRED_FILE"
========================================
 WHMCS INSTALLATION DETAILS
 Date: $(date)
========================================
Domain      : http://${DOMAIN}
Fallback IP : http://${SYS_IP}
Webroot     : ${WEBROOT}
DB Host     : localhost
DB Name     : ${DB_NAME}
DB User     : ${DB_USER}
DB Pass     : ${DB_PASS}
========================================
EOF
    chmod 600 "$CRED_FILE"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ WHMCS INSTALL COMPLETE${N}                         ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_empty "$G"
    box_row "$G" "${C}▸${N} ${D}Setup URL   :${N} ${W}${BOLD}http://${DOMAIN}/install${N}"
    box_row "$G" "${C}▸${N} ${D}Fallback IP :${N} ${C}http://${SYS_IP}/install${N}"
    box_row "$G" "${C}▸${N} ${D}DB Details  :${N} ${Y}${DB_NAME} / ${DB_USER} / ${DB_PASS}${N}"
    box_row "$G" "${C}▸${N} ${D}Credentials :${N} ${W}${CRED_FILE}${N}"
    box_empty "$G"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# OPTION [2]: DOMAIN & SSL MANAGER
# ==========================================================
domain_ssl_manager() {
    show_sub_header "WHMCS DOMAIN & SSL MANAGER" "$B"

    if [[ ! -d "$WEBROOT" ]]; then
        echo -e " ${R}✕ WHMCS not found in ${WEBROOT}! Install WHMCS first.${N}"
        return 1
    fi

    echo -ne " ${C}▸ ${W}Enter Domain ${D}(e.g. billing.example.com)${W}: ${C}"
    read -r ssl_dom
    printf "${N}"
    ssl_dom=$(ascii_clean "$ssl_dom" | sed -E 's|^https?://||; s|/.*||')
    [[ -z "$ssl_dom" ]] && { echo -e " ${R}✕ Domain cannot be empty!${N}"; return 1; }

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' "Let's Encrypt SSL (Certbot)")${N}${D}$(printf '%26.26s' 'Auto Free Trusted SSL')${N}"
    box_row "$C" " ${Y}${BOLD}[2]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Self-Signed SSL Certificate')${N}${D}$(printf '%26.26s' 'For Cloudflare Full/Tunnel')${N}"
    box_row "$C" " ${D}${BOLD}[0]${N}  ${D}▸${N} ${D}$(printf '%-34.34s' 'Cancel')${N}${D}$(printf '%26.26s' 'Back to Menu')${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select SSL Mode ${D}(0-2)${W}: ${G}"
    read -r ssl_mode
    printf "${N}\n"

    local cert_full="" cert_key=""
    case "$ssl_mode" in
        1)
            echo -ne " ${C}▸ ${W}Admin Email ${D}[Default: admin@${ssl_dom}]${W}: ${C}"
            read -r le_email
            printf "${N}"
            le_email=$(ascii_clean "${le_email:-admin@${ssl_dom}}")

            run_step 1 2 "Installing Certbot & issuing SSL" bash -c "
                export DEBIAN_FRONTEND=noninteractive
                command -v certbot >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq certbot)
                systemctl stop nginx 2>/dev/null || true
                certbot certonly --standalone --non-interactive --agree-tos --email '${le_email}' -d '${ssl_dom}'
            " || { systemctl start nginx 2>/dev/null || true; return 1; }

            cert_full="/etc/letsencrypt/live/${ssl_dom}/fullchain.pem"
            cert_key="/etc/letsencrypt/live/${ssl_dom}/privkey.pem"
            ;;
        2)
            run_step 1 2 "Generating Self-Signed SSL cert" bash -c "
                mkdir -p '${CERT_DIR}' &&
                openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
                    -subj '/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${ssl_dom}' \
                    -keyout '${CERT_DIR}/privkey.pem' -out '${CERT_DIR}/fullchain.pem'
            " || return 1

            cert_full="${CERT_DIR}/fullchain.pem"
            cert_key="${CERT_DIR}/privkey.pem"
            ;;
        0|"") return 0 ;;
        *) echo -e " ${R}✕ Invalid SSL mode.${N}"; return 1 ;;
    esac

    run_step 2 2 "Updating Nginx HTTPS config" write_whmcs_nginx_https "$ssl_dom" "$cert_full" "$cert_key" || return 1

    echo -e "\n ${G}${BOLD}✓ HTTPS ACTIVE${N} ${D}│${N} ${W}https://${ssl_dom}${N}"
}

# ==========================================================
# OPTION [3]: RESTART & CHECK SERVICES
# ==========================================================
check_services() {
    show_sub_header "WHMCS SERVICE STATUS" "$Y"
    systemctl restart nginx php8.4-fpm mariadb 2>/dev/null || true
    for svc in nginx php8.4-fpm mariadb; do
        if systemctl is-active --quiet "$svc"; then
            echo -e " ${G}●${N} ${W}$(printf '%-16s' "$svc")${N} ${G}ACTIVE${N}"
        else
            echo -e " ${R}●${N} ${W}$(printf '%-16s' "$svc")${N} ${R}INACTIVE${N}"
        fi
    done
    echo -e "\n ${C}▸${N} ${D}PHP & ionCube Check:${N}"
    php8.4 -v 2>/dev/null | sed 's/^/   /'
}

# ==========================================================
# OPTION [4]: UNINSTALL WHMCS
# ==========================================================
uninstall_whmcs() {
    show_sub_header "UNINSTALL WHMCS" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Removes ${WEBROOT}, Nginx config, WHMCS cronjob & ${CRED_FILE}${N}"
    echo -e " ${W}▸ Drops '${DB_NAME}' database and '${DB_USER}' user${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to uninstall WHMCS? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    echo ""
    run_step 1 3 "Removing files, cron & credentials" bash -c "
        rm -rf '${WEBROOT}' '${CRED_FILE}' '${CERT_DIR}'
        (crontab -l 2>/dev/null | grep -v '${WEBROOT}/crons/cron.php' || true) | crontab - 2>/dev/null || true
    "
    run_step 2 3 "Dropping WHMCS database & user" bash -c "
        SQL_BIN=\$(command -v mariadb || command -v mysql || true)
        if [[ -n \"\$SQL_BIN\" ]]; then
            \"\$SQL_BIN\" -e \"DROP DATABASE IF EXISTS \`${DB_NAME}\`;\" 2>/dev/null || true
            \"\$SQL_BIN\" -e \"DROP USER IF EXISTS '${DB_USER}'@'localhost';\" 2>/dev/null || true
            \"\$SQL_BIN\" -e \"DROP USER IF EXISTS '${DB_USER}'@'127.0.0.1';\" 2>/dev/null || true
            \"\$SQL_BIN\" -e \"FLUSH PRIVILEGES;\" 2>/dev/null || true
        fi
    "
    run_step 3 3 "Cleaning Nginx config & reloading" bash -c "
        rm -f /etc/nginx/sites-enabled/whmcs.conf /etc/nginx/sites-available/whmcs.conf /etc/nginx/sites-enabled/whmcs /etc/nginx/sites-available/whmcs
        nginx -t 2>/dev/null && systemctl reload nginx 2>/dev/null || true
    "

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ WHMCS UNINSTALLED${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
}

exit_animation() {
    clear
    printf "\e[?25l"
    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_row "$M" "                           ${W}${BOLD}✦  GOODBYE  ✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_row "$M" "          ${C}Thank you for using ${W}${BOLD}WHMCS MANAGER ${M}|${W} SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
    printf " ${D}▸ "
    type_text "Shutting down WHMCS Manager safely..." 0.018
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

    echo -e " ${C}╔═[${M}${BOLD}WHMCS${N}${C}]═[${D}SELECT 0-4${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r option
    printf "${N}"

    case "$option" in
        1)
            transition_anim "Launching WHMCS Installer"
            install_whmcs
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            transition_anim "Opening Domain & SSL Manager"
            domain_ssl_manager
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            transition_anim "Checking WHMCS Services"
            check_services
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            transition_anim "Opening WHMCS Uninstaller"
            uninstall_whmcs
            echo ""
            read -rp " Press Enter to return to menu..."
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
