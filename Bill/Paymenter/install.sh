#!/usr/bin/env bash
# ==============================================================================
#  PAYMENTER BILLING PANEL MANAGER — SPARK TECH | SKA
# ==============================================================================

export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

TMP_LOG="/tmp/.spark_paymenter_$$.log"
TMP_THEME_DIR="/tmp/.spark_paymenter_thame_$$"
cleanup() {
    printf "\e[?25h\e[0m"
    rm -rf "$TMP_LOG" "$TMP_THEME_DIR"
}
trap 'cleanup; echo ""; exit 0' INT TERM
trap 'cleanup' EXIT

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

# Global Configuration
PAYMENTER_DIR="/var/www/paymenter"
NGINX_CONF="/etc/nginx/sites-available/paymenter.conf"
CERT_DIR="/etc/certs/paymenter"
ADMIN_FILE="/root/paymenter_admin.txt"
INSTALL_URL="https://raw.githubusercontent.com/nobita329/Nobita-Cloud/refs/heads/main/panel/paymenter/install.sh"
THEME_REPO="https://github.com/nobita329/Thame.git"

# Cached Telemetry
SYS_OS=""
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

ensure_composer() {
    export PATH="/usr/local/bin:/usr/bin:/bin:$PATH"
    if command -v composer >/dev/null 2>&1 || [[ -x /usr/local/bin/composer ]]; then
        return 0
    fi
    curl -fsSL https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer || return 1
    chmod +x /usr/local/bin/composer
    command -v composer >/dev/null 2>&1 || [[ -x /usr/local/bin/composer ]]
}

rebrand_installer_to_paymenter() {
    local target_file="$1"
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$target_file" <<'PYEOF'
import re, sys
path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    text = f.read()

# Protect URLs so download links never break while replacing all branding text
url_re = re.compile(r'https?://[^\s"\'<>`]+')
parts = []
last = 0
for m in url_re.finditer(text):
    chunk = text[last:m.start()]
    chunk = re.sub(r'NOBITA[\s._-]*CLOUD', 'PAYMENTER', chunk)
    chunk = re.sub(r'Nobita[\s._-]*Cloud', 'Paymenter', chunk, flags=re.IGNORECASE)
    parts.append(chunk)
    parts.append(m.group(0))
    last = m.end()
tail = text[last:]
tail = re.sub(r'NOBITA[\s._-]*CLOUD', 'PAYMENTER', tail)
tail = re.sub(r'Nobita[\s._-]*Cloud', 'Paymenter', tail, flags=re.IGNORECASE)
parts.append(tail)

with open(path, "w", encoding="utf-8") as f:
    f.write("".join(parts))
PYEOF
    else
        sed -i -E '/https?:\/\//! { s/NOBITA[ _.-]*CLOUD/PAYMENTER/g; s/[Nn]obita[ _.-]*[Cc]loud/Paymenter/g; }' "$target_file"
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

# Startup Splash Animation (PAYMENTER Logo — Exact 75-char inner box)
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
    if [[ -d "$PAYMENTER_DIR" ]]; then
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
    box_row "$C" " ${G}${BOLD}[1]${N}  ${G}▸${N} ${W}$(printf '%-34.34s' 'Install Paymenter')${N}${D}$(printf '%26.26s' 'Fresh Panel Installation')${N}"
    box_row "$C" " ${C}${BOLD}[2]${N}  ${C}▸${N} ${W}$(printf '%-34.34s' 'User Management')${N}${D}$(printf '%26.26s' 'Custom / Auto Admin User')${N}"
    box_row "$C" " ${Y}${BOLD}[3]${N}  ${Y}▸${N} ${W}$(printf '%-34.34s' 'Update Paymenter')${N}${D}$(printf '%26.26s' 'Latest Release & Migrate')${N}"
    box_row "$C" " ${B}${BOLD}[4]${N}  ${B}▸${N} ${W}$(printf '%-34.34s' 'Domain & SSL Manager')${N}${D}$(printf '%26.26s' 'Change Domain / Certbot')${N}"
    box_row "$C" " ${V}${BOLD}[5]${N}  ${V}▸${N} ${W}$(printf '%-34.34s' 'Theme Manager (Obsidian)')${N}${D}$(printf '%26.26s' 'Install / Uninstall Theme')${N}"
    box_row "$C" " ${R}${BOLD}[6]${N}  ${R}▸${N} ${W}$(printf '%-34.34s' 'Uninstall Paymenter')${N}${D}$(printf '%26.26s' 'Remove Files, DB & Nginx')${N}"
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
# OPTION [1]: INSTALL PAYMENTER (NOBITA CLOUD -> PAYMENTER)
# ==========================================================
install_paymenter() {
    show_sub_header "INSTALL PAYMENTER PANEL" "$G"

    if ! command -v curl >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl
    fi

    echo -e " ${C}▸${N} ${W}Launching Paymenter installation script...${N}\n"
    local tmp_inst="/tmp/.spark_paymenter_inst_$$.sh"
    if ! curl -fsSL "$INSTALL_URL" -o "$tmp_inst"; then
        echo -e " ${R}✕ Failed to download Paymenter installer script.${N}"
        rm -f "$tmp_inst"
        return 1
    fi
    sed -i 's/\r$//' "$tmp_inst"
    rebrand_installer_to_paymenter "$tmp_inst"
    bash "$tmp_inst"
    local rc=$?
    rm -f "$tmp_inst"

    if [[ $rc -eq 0 ]]; then
        echo -e "\n ${G}${BOLD}✓ INSTALLATION SEQUENCE COMPLETE${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
    else
        echo -e "\n ${R}✕ Installer exited with status ${rc}.${N}"
    fi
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
            pass_str=$(openssl rand -base64 16 | tr -dc 'A-Za-z0-9' | head -c 14)
            email_str="admin_${rand_hex}@sparktech.local"
            first_str="Admin"
            last_str="SKA${rand_hex:0:3}"

            if php artisan tinker --execute="\App\Models\User::create(['first_name'=>'${first_str}','last_name'=>'${last_str}','email'=>'${email_str}','password'=>bcrypt('${pass_str}'),'role_id'=>1,'is_admin'=>1]);" >/dev/null 2>&1; then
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
# OPTION [3]: UPDATE PAYMENTER (AUTO-COMPOSER + SAFE MIGRATE)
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
        curl -fsSL https://github.com/paymenter/paymenter/releases/latest/download/paymenter.tar.gz -o /tmp/paymenter_latest.tar.gz || return 1
        tar -xzf /tmp/paymenter_latest.tar.gz -C "$PAYMENTER_DIR" || { rm -f /tmp/paymenter_latest.tar.gz; return 1; }
        rm -f /tmp/paymenter_latest.tar.gz
        chmod -R 775 "${PAYMENTER_DIR}/storage" "${PAYMENTER_DIR}/bootstrap/cache" 2>/dev/null || true
    }

    _upd_step2() {
        cd "$PAYMENTER_DIR" || return 1
        ensure_composer || return 1
        local cbin="composer"
        [[ -x /usr/local/bin/composer ]] && cbin="/usr/local/bin/composer"
        COMPOSER_ALLOW_SUPERUSER=1 "$cbin" install --no-dev --optimize-autoloader --no-interaction
    }

    _upd_step3() {
        cd "$PAYMENTER_DIR" || return 1
        rm -f bootstrap/cache/*.php
        if [[ -f "${PAYMENTER_DIR}/config/database.php" ]]; then
            sed -i -e "s/utf8mb4_0900_ai_ci/utf8mb4_unicode_ci/g" -e "s/utf8mb4_uca1400_ai_ci/utf8mb4_unicode_ci/g" "${PAYMENTER_DIR}/config/database.php"
        fi
        php artisan storage:link --no-interaction >/dev/null 2>&1 || true
        php artisan migrate --force --seed --no-interaction || return 1
        php artisan optimize:clear >/dev/null 2>&1 || true
        php artisan view:clear >/dev/null 2>&1 || true
        php artisan config:clear >/dev/null 2>&1 || true
        php artisan cache:clear >/dev/null 2>&1 || true
        php artisan config:cache >/dev/null 2>&1 || true
    }

    _upd_step4() {
        cd "$PAYMENTER_DIR" || return 1
        php artisan queue:restart >/dev/null 2>&1 || true
        php artisan up >/dev/null 2>&1 || rm -f storage/framework/down 2>/dev/null || true
        chown -R www-data:www-data "$PAYMENTER_DIR"
        chmod -R 775 "${PAYMENTER_DIR}/storage" "${PAYMENTER_DIR}/bootstrap/cache"
        systemctl restart paymenter.service 2>/dev/null || true
        local svc
        for svc in /lib/systemd/system/php*-fpm.service /usr/lib/systemd/system/php*-fpm.service; do
            [[ -f "$svc" ]] && systemctl restart "$(basename "$svc")" 2>/dev/null || true
        done
        nginx -t >/dev/null 2>&1 && systemctl restart nginx 2>/dev/null || true
    }

    run_step 1 4 "Enabling maintenance & downloading latest" _upd_step1 || { _recover_up; return 1; }
    run_step 2 4 "Installing Composer & dependencies" _upd_step2 || { _recover_up; return 1; }
    run_step 3 4 "Running migrations & clearing caches" _upd_step3 || { _recover_up; return 1; }
    run_step 4 4 "Restarting workers & bringing panel UP" _upd_step4 || { _recover_up; return 1; }

    echo -e "\n ${D}${LINE}${N}"
    echo -e " ${G}${BOLD}✓ PAYMENTER UPDATED SUCCESSFULLY${N} ${D}│${N} ${M}${BOLD}SPARK TECH | SKA${N}"
}

# ==========================================================
# OPTION [4]: BUILT-IN DOMAIN & SSL MANAGER FOR PAYMENTER
# ==========================================================
detect_php_fpm_sock() {
    local sock
    for sock in /run/php/php8.3-fpm.sock /run/php/php8.2-fpm.sock /run/php/php8.1-fpm.sock /run/php/php8.4-fpm.sock; do
        [[ -S "$sock" ]] && { echo "$sock"; return 0; }
    done
    sock=$(ls /run/php/php*-fpm.sock 2>/dev/null | head -n 1)
    echo "${sock:-/run/php/php8.2-fpm.sock}"
}

write_paymenter_nginx() {
    local domain="$1"
    local cert_full="$2"
    local cert_key="$3"
    local php_sock
    php_sock=$(detect_php_fpm_sock)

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

    ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/paymenter.conf
    rm -f /etc/nginx/sites-enabled/default
    nginx -t && systemctl restart nginx
}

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
            echo -ne " ${C}▸ ${W}Admin Email for Let's Encrypt ${D}[Default: admin@${new_domain}]${W}: ${C}"
            read -r le_email
            printf "${N}"
            le_email=$(ascii_clean "${le_email:-admin@${new_domain}}")

            run_step 1 3 "Installing Certbot & issuing SSL" bash -c "
                export DEBIAN_FRONTEND=noninteractive
                command -v certbot >/dev/null 2>&1 || (apt-get update -qq && apt-get install -y -qq certbot)
                systemctl stop nginx 2>/dev/null || true
                certbot certonly --standalone --non-interactive --agree-tos --email '${le_email}' -d '${new_domain}'
            " || { systemctl start nginx 2>/dev/null || true; return 1; }

            cert_full="/etc/letsencrypt/live/${new_domain}/fullchain.pem"
            cert_key="/etc/letsencrypt/live/${new_domain}/privkey.pem"
            ;;
        2)
            run_step 1 3 "Generating Self-Signed SSL cert" bash -c "
                mkdir -p '${CERT_DIR}' &&
                openssl req -new -newkey rsa:4096 -days 3650 -nodes -x509 \
                    -subj '/C=NA/ST=NA/L=NA/O=SPARKTECH/CN=${new_domain}' \
                    -keyout '${CERT_DIR}/privkey.pem' -out '${CERT_DIR}/fullchain.pem'
            " || return 1

            cert_full="${CERT_DIR}/fullchain.pem"
            cert_key="${CERT_DIR}/privkey.pem"
            ;;
        0|"")
            return 0
            ;;
        *)
            echo -e " ${R}✕ Invalid SSL mode.${N}"
            return 1
            ;;
    esac

    run_step 2 3 "Updating .env APP_URL & caches" bash -c "
        cd '${PAYMENTER_DIR}' &&
        if grep -q '^APP_URL=' .env 2>/dev/null; then
            sed -i 's|^APP_URL=.*|APP_URL=https://${new_domain}|' .env
        else
            echo 'APP_URL=https://${new_domain}' >> .env
        fi
        php artisan config:clear && php artisan cache:clear && php artisan config:cache
        chown -R www-data:www-data '${PAYMENTER_DIR}'
        systemctl restart paymenter.service 2>/dev/null || true
    " || return 1

    run_step 3 3 "Updating Nginx config & restarting" write_paymenter_nginx "$new_domain" "$cert_full" "$cert_key" || return 1

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_row "$G" "${G}${BOLD}✓ DOMAIN & SSL UPDATED${N}                           ${M}${BOLD}SPARK TECH | SKA${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" "${C}▸${N} ${D}Live Panel URL :${N} ${W}${BOLD}https://${new_domain}${N}"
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

    run_step 1 4 "Installing git, unzip, Node.js & npm" bash -c "
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -y &&
        apt-get install -y git unzip curl &&
        (command -v npm >/dev/null 2>&1 || apt-get install -y nodejs npm)
    " || return 1

    run_step 2 4 "Cloning Thame repo & extracting files" bash -c "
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

    run_step 4 4 "Migrating DB, clearing cache & perms" bash -c "
        cd '${PAYMENTER_DIR}' &&
        php artisan migrate --force &&
        php artisan view:clear &&
        php artisan cache:clear &&
        chown -R www-data:www-data '${PAYMENTER_DIR}' &&
        chmod -R 775 '${PAYMENTER_DIR}/storage'
    " || return 1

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

    run_step 2 3 "Rebuilding default Paymenter assets" bash -c "
        cd '${PAYMENTER_DIR}' &&
        npm install &&
        npm run build
    " || return 1

    run_step 3 3 "Clearing caches & fixing permissions" bash -c "
        cd '${PAYMENTER_DIR}' &&
        php artisan view:clear &&
        php artisan cache:clear &&
        php artisan config:clear &&
        chown -R www-data:www-data '${PAYMENTER_DIR}'
    " || return 1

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
# OPTION [6]: UNINSTALL PAYMENTER
# ==========================================================
uninstall_paymenter() {
    show_sub_header "UNINSTALL PAYMENTER PANEL" "$R"

    echo -e " ${R}${BOLD}◈ WARNING — PERMANENT REMOVAL${N}"
    echo -e " ${D}${LINE}${N}"
    echo -e " ${W}▸ Stops & deletes paymenter.service and scheduled cronjob${N}"
    echo -e " ${W}▸ Deletes ${PAYMENTER_DIR}, Nginx config & drops 'paymenter' database${N}\n"

    echo -ne " ${R}▸ ${W}Are you sure you want to uninstall Paymenter? ${D}(y/N)${W}: ${R}"
    read -r confirm
    printf "${N}"
    [[ ! "$confirm" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Uninstallation cancelled.${N}"; return 0; }

    echo ""
    run_step 1 4 "Stopping service & cleaning cronjob" bash -c "
        systemctl stop paymenter.service 2>/dev/null || true
        systemctl disable paymenter.service 2>/dev/null || true
        rm -f /etc/systemd/system/paymenter.service
        systemctl daemon-reload
        (crontab -l 2>/dev/null | grep -v 'paymenter/artisan schedule:run' || true) | crontab - 2>/dev/null || true
    "

    run_step 2 4 "Deleting panel files & saved creds" rm -rf "$PAYMENTER_DIR" "$ADMIN_FILE"

    run_step 3 4 "Dropping Paymenter database & user" bash -c "
        SQL_BIN=\$(command -v mariadb || command -v mysql || true)
        if [[ -n \"\$SQL_BIN\" ]]; then
            \"\$SQL_BIN\" -u root -e \"DROP DATABASE IF EXISTS paymenter;\" 2>/dev/null || true
            \"\$SQL_BIN\" -u root -e \"DROP USER IF EXISTS 'paymenter'@'127.0.0.1';\" 2>/dev/null || true
            \"\$SQL_BIN\" -u root -e \"DROP USER IF EXISTS 'paymenter'@'localhost';\" 2>/dev/null || true
            \"\$SQL_BIN\" -u root -e \"FLUSH PRIVILEGES;\" 2>/dev/null || true
        fi
    "

    run_step 4 4 "Removing Nginx config & reloading" bash -c "
        rm -f /etc/nginx/sites-enabled/paymenter.conf /etc/nginx/sites-available/paymenter.conf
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

    echo -e " ${C}╔═[${M}${BOLD}PAYMENTER${N}${C}]═[${D}SELECT 0-6${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r choice
    printf "${N}"

    case "$choice" in
        1)
            transition_anim "Launching Paymenter Installer"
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
            echo -e "\n ${R}✕ Invalid selection! Please choose 0-6.${N}"
            sleep 0.9
            ;;
    esac
done
