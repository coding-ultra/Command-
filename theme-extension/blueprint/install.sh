#!/usr/bin/env bash
# ==============================================================================
#  PTERODACTYL BLUEPRINT FRAMEWORK MANAGER (INSTALL • DOWNGRADE • UNINSTALL)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_bp_$$.log"
TMP_DIR="/tmp/.spark_bp_work_$$"
PTERO_DIR="/var/www/pterodactyl"
BP_API_URL="https://api.github.com/repos/BlueprintFramework/framework/releases?per_page=30"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -rf "$TMP_LOG" "$TMP_DIR"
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

SYS_OS=""
SYS_RAM=""
SYS_IP=""
BOX_W=68
INNER_W=66
HR=""
THIN=""

# Cached Release Arrays
REL_TAGS=()
REL_DATES=()
REL_URLS=()

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

repeat_str() {
    local ch="$1" n="$2" out="" i
    for ((i=0; i<n; i++)); do out+="$ch"; done
    printf '%s' "$out"
}

refresh_box_dims() {
    local cols
    cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-72}")
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72
    BOX_W=$((cols - 4))
    ((BOX_W > 75)) && BOX_W=75
    ((BOX_W < 34)) && BOX_W=34
    INNER_W=$((BOX_W - 2))
    HR=$(repeat_str '═' "$BOX_W")
    THIN=$(repeat_str '─' "$INNER_W")
}

visible_len() {
    local esc=$'\033'
    local plain len
    plain=$(printf '%b' "$1" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g")
    len=$(printf '%s' "$plain" | LC_ALL=C.UTF-8 wc -m 2>/dev/null)
    len=${len// /}
    [[ "$len" =~ ^[0-9]+$ ]] || len=${#plain}
    printf '%s' "$len"
}

box_row() {
    local col="$1" content="$2"
    local esc=$'\033' plain len pad
    len=$(visible_len "$content")
    if ((len > INNER_W)); then
        plain=$(printf '%b' "$content" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g")
        plain="${plain:0:$((INNER_W - 1))}…"
        content="${W}${plain}${N}"
        len=$(visible_len "$content")
    fi
    pad=$((INNER_W - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_center() {
    local col="$1" content="$2"
    local len lpad rpad
    len=$(visible_len "$content")
    if ((len >= INNER_W)); then
        box_row "$col" "$content"
        return
    fi
    lpad=$(( (INNER_W - len) / 2 ))
    rpad=$(( INNER_W - len - lpad ))
    printf " ${col}║${N} %*s%b%*s ${col}║${N}\n" "$lpad" "" "$content" "$rpad" ""
}

box_split() {
    local col="$1" left="$2" right="$3"
    local llen rlen gap
    llen=$(visible_len "$left")
    rlen=$(visible_len "$right")
    if ((llen + rlen + 1 <= INNER_W)); then
        gap=$((INNER_W - llen - rlen))
        printf " ${col}║${N} %b%*s%b ${col}║${N}\n" "$left" "$gap" "" "$right"
    else
        box_row "$col" "$left"
    fi
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

box_divider() {
    local col="${1:-$C}"
    printf " ${col}║${N} ${D}%s${N} ${col}║${N}\n" "$THIN"
}

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        refresh_box_dims
        echo ""
        echo -e " ${R}╔${HR}╗${N}"
        box_center "$R" "${R}${BOLD}✕ ROOT REQUIRED${N} ${D}│${N} ${W}Run: sudo bash $0${N}"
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

get_ptero_version() {
    local ver=""
    if [[ -f "${PTERO_DIR}/config/app.php" ]]; then
        ver=$(grep -oE "'version'[[:space:]]*=>[[:space:]]*'[^']+'" "${PTERO_DIR}/config/app.php" 2>/dev/null | head -n1 | cut -d"'" -f4)
    fi
    ver=$(ascii_clean "$ver")
    printf '%s' "${ver:-unknown}"
}

get_bp_version() {
    local ver=""
    if command -v blueprint >/dev/null 2>&1; then
        ver=$(blueprint -v 2>/dev/null | head -n1)
        ver=$(printf '%s' "$ver" | sed -E 's/\x1B\[[0-9;]*[a-zA-Z]//g' | awk '{print $NF}')
    fi
    if [[ -z "$ver" && -f "${PTERO_DIR}/.blueprint/lib/variables.sh" ]]; then
        ver=$(grep -oE 'VERSION="[^"]+"' "${PTERO_DIR}/.blueprint/lib/variables.sh" 2>/dev/null | head -n1 | cut -d'"' -f2)
    fi
    if [[ -z "$ver" && -f "${PTERO_DIR}/blueprint.sh" ]]; then
        ver=$(grep -oE 'VERSION="[^"]+"' "${PTERO_DIR}/blueprint.sh" 2>/dev/null | head -n1 | cut -d'"' -f2)
    fi
    ver=$(ascii_clean "$ver")
    printf '%s' "$ver"
}

bp_is_installed() {
    [[ -d "${PTERO_DIR}/.blueprint" ]] || command -v blueprint >/dev/null 2>&1
}

detect_web_ownership() {
    local owner="www-data:www-data"
    if [[ -d "${PTERO_DIR}/storage" ]]; then
        local detected
        detected=$(stat -c '%U:%G' "${PTERO_DIR}/storage" 2>/dev/null)
        if [[ -n "$detected" && "$detected" != "root:root" ]]; then
            owner="$detected"
        fi
    fi
    if [[ "$owner" == "www-data:www-data" ]] && ! id www-data >/dev/null 2>&1; then
        if id nginx >/dev/null 2>&1; then
            owner="nginx:nginx"
        elif id apache >/dev/null 2>&1; then
            owner="apache:apache"
        fi
    fi
    printf '%s' "$owner"
}

run_step() {
    local current=$1
    local total=$2
    local label=$3
    shift 3

    local width=16
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    local empty=$((width - filled))
    local fbar ebar
    fbar=$(repeat_str '█' "$filled")
    ebar=$(repeat_str '░' "$empty")

    : > "$TMP_LOG"
    "$@" > "$TMP_LOG" 2>&1 &
    local pid=$!
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0

    printf "\e[?25l"
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r ${M}${spin[$idx]} ${C}[${V}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${D}│ ${W}%-26.26s${N}" "$percent" "$label"
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-26.26s${N}\n" "$percent" "$label"
        return 0
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-26.26s${N}\n" "$percent" "${label} (Fail)"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 12 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

# ==========================================================
# DEPENDENCIES & GITHUB RELEASE FETCHER
# ==========================================================
ensure_basic_tools() {
    local missing=()
    local cmd
    for cmd in curl wget unzip zip git jq ca-certificates; do
        if [[ "$cmd" == "ca-certificates" ]]; then
            [[ -d /etc/ssl/certs ]] || missing+=("ca-certificates")
        elif ! command -v "$cmd" >/dev/null 2>&1; then
            missing+=("$cmd")
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq && apt-get install -y -qq "${missing[@]}" gnupg
    fi
}

ensure_node_yarn() {
    local need_node=0
    if ! command -v node >/dev/null 2>&1; then
        need_node=1
    else
        local major
        major=$(node -v 2>/dev/null | sed -E 's/^v([0-9]+).*/\1/')
        [[ ! "$major" =~ ^[0-9]+$ || "$major" -lt 20 ]] && need_node=1
    fi

    if ((need_node == 1)); then
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq
        apt-get install -y -qq ca-certificates curl gnupg
        mkdir -p /etc/apt/keyrings
        curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor --yes -o /etc/apt/keyrings/nodesource.gpg
        echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" > /etc/apt/sources.list.d/nodesource.list
        apt-get update -qq
        apt-get install -y -qq nodejs
    fi

    if ! command -v yarn >/dev/null 2>&1; then
        npm install -g yarn
    fi
}

fetch_stable_releases() {
    local force="${1:-0}"
    if ((force == 0 && ${#REL_TAGS[@]} > 0)); then
        return 0
    fi

    if ! command -v curl >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
        run_step 1 1 "Installing curl & jq" ensure_basic_tools || return 1
    fi

    mkdir -p "$TMP_DIR"
    local json_file="${TMP_DIR}/releases.json"
    local tsv_file="${TMP_DIR}/releases.tsv"

    run_step 1 1 "Fetching Blueprint releases" bash -c "
        curl -fsSL -H 'Accept: application/vnd.github+json' '${BP_API_URL}' -o '${json_file}' &&
        jq -r '
          ([.[] | select(.draft == false and .prerelease == false)]
            | if length > 0 then . else [.[] | select(.draft == false)] end)
          | .[]
          | [
              .tag_name,
              ((.published_at // \"unknown\")[0:10]),
              (
                (first(.assets[]? | select(.name == \"release.zip\") | .browser_download_url))
                // (first(.assets[]? | select(.name | endswith(\".zip\")) | .browser_download_url))
                // .zipball_url
              )
            ]
          | @tsv
        ' '${json_file}' > '${tsv_file}'
    " || return 1

    REL_TAGS=()
    REL_DATES=()
    REL_URLS=()

    local tag pub_date dl_url
    while IFS=$'\t' read -r tag pub_date dl_url; do
        [[ -z "$tag" || -z "$dl_url" ]] && continue
        REL_TAGS+=("$tag")
        REL_DATES+=("$pub_date")
        REL_URLS+=("$dl_url")
    done < "$tsv_file"

    if [[ ${#REL_TAGS[@]} -eq 0 ]]; then
        echo -e "\n ${R}✕ No Blueprint releases found (GitHub API rate limit or network error).${N}"
        return 1
    fi
    return 0
}

# ==========================================================
# HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local bp_ver bp_stat ptero_ver
    ptero_ver=$(get_ptero_version)
    bp_ver=$(get_bp_version)

    if bp_is_installed; then
        bp_stat="${G}● BP: ${bp_ver:-INSTALLED}${N}"
    else
        bp_stat="${R}○ BP: NOT INSTALLED${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 40)); then
        box_center "$M" "${C}${BOLD}█▀▄ █   █ █ █▀▀ █▀█ █▀█ ▀█▀ █▄ █ ▀█▀${N}"
        box_center "$M" "${V}${BOLD}█▀▄ █   █ █ █▀▀ █▀▀ █▀▄  █  █ ▀█  █ ${N}"
        box_center "$M" "${B}${BOLD}▀▀  ▀▀▀ ▀▀▀ ▀▀▀ ▀   ▀ ▀ ▀▀▀ ▀  ▀  ▀ ${N}"
    else
        box_center "$M" "${C}${BOLD}BLUEPRINT HUB${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    if ((INNER_W >= 60)); then
        box_center "$M" "${bp_stat} ${D}│${N} ${D}Panel:${N} ${W}v${ptero_ver}${N} ${D}│${N} ${C}${SYS_RAM}${N} ${D}│${N} ${C}${SYS_IP}${N}"
    else
        box_split "$M" "${bp_stat}" "${D}Panel:${N} ${W}v${ptero_ver}${N}"
        box_split "$M" "${D}OS:${N} ${W}${SYS_OS}${N}" "${D}RAM:${N} ${C}${SYS_RAM}${N}"
    fi
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}BLUEPRINT CONTROL PANEL${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install Blueprint${N}" "${D}Choose Stable Version${N}"
    box_split "$C" " ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Downgrade / Switch Version${N}" "${D}V2 → V1 Clean Switch${N}"
    box_split "$C" " ${C}${BOLD}[3]${N} ${C}▸${N} ${W}View All Stable Versions${N}" "${D}Live GitHub Releases${N}"
    box_split "$C" " ${B}${BOLD}[4]${N} ${B}▸${N} ${W}Repair / Rerun Blueprint${N}" "${D}blueprint -rerun-install${N}"
    box_split "$C" " ${R}${BOLD}[5]${N} ${R}▸${N} ${W}Uninstall Blueprint${N}" "${D}Restore Stock Pterodactyl${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Panel${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# VERSION PICKER (SETS SELECTED_IDX)
# ==========================================================
SELECTED_IDX=-1

select_blueprint_version() {
    local mode_title="$1"
    SELECTED_IDX=-1

    fetch_stable_releases 0 || return 1

    local cur_ver total i num tag pdate badge
    cur_ver=$(get_bp_version)
    total=${#REL_TAGS[@]}

    show_header
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}${mode_title}${N}" "${D}Total: ${total} Stable${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"

    for ((i=0; i<total; i++)); do
        num=$(printf '%02d' $((i + 1)))
        tag="${REL_TAGS[$i]}"
        pdate="${REL_DATES[$i]}"
        badge="${D}${pdate}${N}"
        if [[ "$i" -eq 0 ]]; then
            badge="${G}[LATEST]${N} ${D}${pdate}${N}"
        fi
        if [[ -n "$cur_ver" && "$tag" == "$cur_ver" ]]; then
            badge="${Y}[CURRENT]${N} ${badge}"
        fi
        box_split "$C" " ${G}${BOLD}[${num}]${N} ${W}${tag}${N}" "${badge}"
    done

    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${C}[r]${D} Refresh List${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -e " ${C}╔═[${M}${BOLD}VERSION${N}${C}]═[${D}SELECT 0-${total} or r${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r v_choice
    printf "${N}"

    if [[ "${v_choice,,}" == "r" ]]; then
        fetch_stable_releases 1 || return 1
        select_blueprint_version "$mode_title"
        return $?
    fi

    [[ "$v_choice" == "0" || -z "$v_choice" ]] && return 2

    if [[ ! "$v_choice" =~ ^[0-9]+$ ]] || ((10#$v_choice < 1 || 10#$v_choice > total)); then
        echo -e "\n ${R}✕ Invalid selection! Choose between 1 and ${total}.${N}"
        return 1
    fi

    SELECTED_IDX=$((10#$v_choice - 1))
    return 0
}

# ==========================================================
# CORE: RESTORE STOCK PTERODACTYL (FOR UNINSTALL / DOWNGRADE)
# ==========================================================
backup_ptero_env() {
    local ts backup_path
    ts=$(date +%Y%m%d_%H%M%S)
    backup_path="/root/pterodactyl_env_backup_${ts}.env"
    if [[ -f "${PTERO_DIR}/.env" ]]; then
        cp -a "${PTERO_DIR}/.env" "$backup_path"
        chmod 600 "$backup_path"
        echo "$backup_path"
    fi
}

_download_and_restore_ptero() {
    local ptero_ver="$1"
    local tar_file="${TMP_DIR}/panel.tar.gz"
    local dl_url="https://github.com/pterodactyl/panel/releases/latest/download/panel.tar.gz"

    mkdir -p "$TMP_DIR"
    if [[ -n "$ptero_ver" && "$ptero_ver" != "unknown" ]]; then
        local exact_url="https://github.com/pterodactyl/panel/releases/download/v${ptero_ver}/panel.tar.gz"
        if curl -fsSLI "$exact_url" >/dev/null 2>&1; then
            dl_url="$exact_url"
        fi
    fi

    cd "$PTERO_DIR" || return 1
    php artisan down >/dev/null 2>&1 || true

    # Remove Blueprint core files & CLI binary
    rm -rf "${PTERO_DIR}/.blueprint" "${PTERO_DIR}/.blueprintrc" "${PTERO_DIR}/blueprint.sh" \
           "${PTERO_DIR}/public/extensions" "${PTERO_DIR}/resources/views/blueprint" \
           /usr/local/bin/blueprint /usr/bin/blueprint

    # Download & extract clean stock Pterodactyl files (preserves .env & storage/)
    curl -fsSL "$dl_url" -o "$tar_file" || return 1
    tar -xzf "$tar_file" -C "$PTERO_DIR" || return 1
    rm -f "$tar_file"

    chmod -R 755 "${PTERO_DIR}/storage/"* "${PTERO_DIR}/bootstrap/cache/" 2>/dev/null || true
}

_rebuild_ptero_runtime() {
    local ownership="$1"
    cd "$PTERO_DIR" || return 1
    if command -v composer >/dev/null 2>&1; then
        COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction || return 1
    fi
    php artisan view:clear
    php artisan config:clear
    php artisan cache:clear || true
    php artisan migrate --seed --force
    chown -R "$ownership" "${PTERO_DIR}/"* "${PTERO_DIR}/.env" 2>/dev/null || true
    php artisan queue:restart || true
    php artisan up || true
}

restore_clean_pterodactyl() {
    local ptero_ver ownership env_bak
    ptero_ver=$(get_ptero_version)
    ownership=$(detect_web_ownership)

    env_bak=$(backup_ptero_env)
    [[ -n "$env_bak" ]] && echo -e "\n ${G}✓${N} ${D}Safety .env backup saved:${N} ${C}${env_bak}${N}"

    echo ""
    run_step 1 2 "Restoring Pterodactyl v${ptero_ver}" _download_and_restore_ptero "$ptero_ver" || return 1
    run_step 2 2 "Rebuilding cache & permissions" _rebuild_ptero_runtime "$ownership" || return 1
    return 0
}

# ==========================================================
# CORE: DEPLOY SELECTED BLUEPRINT VERSION
# ==========================================================
_download_and_extract_bp() {
    local dl_url="$1"
    local zip_file="${TMP_DIR}/bp_release.zip"
    local ext_dir="${TMP_DIR}/bp_extract"

    rm -rf "$ext_dir" "$zip_file"
    mkdir -p "$ext_dir"

    curl -fsSL "$dl_url" -o "$zip_file" || return 1
    unzip -oq "$zip_file" -d "$ext_dir" || return 1

    # Handle both release.zip (root) and zipball_url (nested single folder)
    if [[ -f "${ext_dir}/blueprint.sh" ]]; then
        cp -rf "${ext_dir}/." "${PTERO_DIR}/"
    else
        local nested
        nested=$(find "$ext_dir" -maxdepth 2 -name "blueprint.sh" -print -quit)
        if [[ -z "$nested" ]]; then
            echo "blueprint.sh not found inside downloaded archive!"
            return 1
        fi
        local nested_dir
        nested_dir=$(dirname "$nested")
        cp -rf "${nested_dir}/." "${PTERO_DIR}/"
    fi

    rm -rf "$ext_dir" "$zip_file"
}

_setup_yarn_and_rc() {
    local ownership="$1"
    local web_user="${ownership%%:*}"

    cd "$PTERO_DIR" || return 1
    yarn install --non-interactive || yarn || return 1

    cat <<EOF > "${PTERO_DIR}/.blueprintrc"
WEBUSER="${web_user}";
OWNERSHIP="${ownership}";
USERSHELL="/bin/bash";
EOF
    chmod +x "${PTERO_DIR}/blueprint.sh"
}

deploy_blueprint_version() {
    local tag="$1"
    local dl_url="$2"
    local ownership
    ownership=$(detect_web_ownership)

    echo -e "\n ${M}━━━ Installing Blueprint ${W}${BOLD}${tag}${N} ${M}━━━${N}\n"

    run_step 1 4 "Checking base packages" ensure_basic_tools || return 1
    run_step 2 4 "Ensuring Node.js 20 & Yarn" ensure_node_yarn || return 1
    run_step 3 4 "Downloading ${tag}" _download_and_extract_bp "$dl_url" || return 1
    run_step 4 4 "Preparing Yarn & .blueprintrc" _setup_yarn_and_rc "$ownership" || return 1

    echo -e "\n ${C}▸${N} ${W}Launching ${BOLD}blueprint.sh${N}${W} installer for ${C}${tag}${W}...${N}\n"
    cd "$PTERO_DIR" || return 1
    bash "${PTERO_DIR}/blueprint.sh"
    local rc=$?

    if [[ $rc -eq 0 ]]; then
        refresh_box_dims
        echo ""
        echo -e " ${G}╔${HR}╗${N}"
        box_center "$G" "${G}${BOLD}✓ BLUEPRINT ${tag} INSTALLED SUCCESSFULLY${N}"
        box_center "$G" "${D}Command: ${C}blueprint -v${D}  │  ${M}SPARK TECH | SKA${N}"
        echo -e " ${G}╚${HR}╝${N}"
    else
        echo -e "\n ${R}✕ blueprint.sh exited with status ${rc}.${N}"
    fi
    return "$rc"
}

# ==========================================================
# MENU ACTIONS
# ==========================================================
action_install() {
    if [[ ! -d "$PTERO_DIR" ]]; then
        echo -e "\n ${R}✕ Pterodactyl directory not found at ${PTERO_DIR}!${N}"
        return 1
    fi

    if bp_is_installed; then
        local cur_ver
        cur_ver=$(get_bp_version)
        echo -e "\n ${Y}▸ Blueprint (${cur_ver:-installed}) is already installed!${N}"
        echo -ne " ${W}  Use [2] Downgrade/Switch instead, or continue anyway? ${D}(y/N)${W}: ${Y}"
        read -r cont
        printf "${N}"
        [[ ! "$cont" =~ ^[Yy]$ ]] && return 0
    fi

    select_blueprint_version "INSTALL BLUEPRINT (STABLE)"
    local sel_rc=$?
    ((sel_rc != 0)) && return "$sel_rc"

    local tag="${REL_TAGS[$SELECTED_IDX]}"
    local dl_url="${REL_URLS[$SELECTED_IDX]}"
    deploy_blueprint_version "$tag" "$dl_url"
}

action_switch_version() {
    if [[ ! -d "$PTERO_DIR" ]]; then
        echo -e "\n ${R}✕ Pterodactyl directory not found at ${PTERO_DIR}!${N}"
        return 1
    fi

    local cur_ver
    cur_ver=$(get_bp_version)

    select_blueprint_version "DOWNGRADE / SWITCH BLUEPRINT"
    local sel_rc=$?
    ((sel_rc != 0)) && return "$sel_rc"

    local tag="${REL_TAGS[$SELECTED_IDX]}"
    local dl_url="${REL_URLS[$SELECTED_IDX]}"

    show_header
    echo -e " ${Y}╔${HR}╗${N}"
    box_center "$Y" "${Y}${BOLD}SWITCH BLUEPRINT VERSION${N}"
    echo -e " ${Y}╠${HR}╣${N}"
    box_row "$Y" " ${D}Current Version :${N} ${W}${cur_ver:-Not Installed}${N}"
    box_row "$Y" " ${D}Target Version  :${N} ${G}${BOLD}${tag}${N}"
    echo -e " ${Y}╠${HR}╣${N}"
    box_split "$Y" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Clean Switch (Recommended)${N}" "${D}Safe for Downgrade${N}"
    box_split "$Y" " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Fast In-Place Overwrite${N}" "${D}Quick Upgrade/Switch${N}"
    box_divider "$Y"
    box_split "$Y" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Cancel${N}" "${D}Return to Menu${N}"
    echo -e " ${Y}╚${HR}╝${N}\n"

    echo -e " ${D}▸ Note: Clean Switch backs up .env, restores stock Pterodactyl files,${N}"
    echo -e " ${D}  then installs ${W}${tag}${D} cleanly (re-install extensions afterward if needed).${N}\n"

    echo -e " ${Y}╔═[${W}${BOLD}SWITCH MODE${N}${Y}]═[${D}SELECT 0-2${Y}]${N}"
    echo -ne " ${Y}╚═${M}❯ ${W}"
    read -r sw_opt
    printf "${N}"

    case "$sw_opt" in
        1)
            restore_clean_pterodactyl || return 1
            deploy_blueprint_version "$tag" "$dl_url"
            ;;
        2)
            deploy_blueprint_version "$tag" "$dl_url"
            ;;
        0|c|C)
            echo -e "\n ${D}○ Cancelled.${N}"
            return 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid mode!${N}"
            return 1
            ;;
    esac
}

action_list_versions() {
    fetch_stable_releases 1 || return 1
    local cur_ver total i num tag pdate badge
    cur_ver=$(get_bp_version)
    total=${#REL_TAGS[@]}

    show_header
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}AVAILABLE STABLE RELEASES${N}" "${D}GitHub Live (${total})${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_empty "$V"

    for ((i=0; i<total; i++)); do
        num=$(printf '%02d' $((i + 1)))
        tag="${REL_TAGS[$i]}"
        pdate="${REL_DATES[$i]}"
        badge="${D}${pdate}${N}"
        [[ "$i" -eq 0 ]] && badge="${G}[LATEST]${N} ${D}${pdate}${N}"
        [[ -n "$cur_ver" && "$tag" == "$cur_ver" ]] && badge="${Y}[INSTALLED]${N} ${badge}"
        box_split "$V" " ${C}${num}${N} ${W}${tag}${N}" "${badge}"
    done

    box_empty "$V"
    echo -e " ${V}╚${HR}╝${N}"
}

action_repair() {
    echo ""
    if ! command -v blueprint >/dev/null 2>&1; then
        echo -e " ${R}✕ Blueprint CLI is not installed!${N}"
        return 1
    fi
    echo -e " ${C}▸${N} ${W}Running ${BOLD}blueprint -rerun-install${N}${W}...${N}\n"
    cd "$PTERO_DIR" || return 1
    blueprint -rerun-install
}

action_uninstall() {
    if [[ ! -d "$PTERO_DIR" ]]; then
        echo -e "\n ${R}✕ Pterodactyl directory not found at ${PTERO_DIR}!${N}"
        return 1
    fi

    echo -e "\n ${R}▸ WARNING:${N} ${W}This will remove Blueprint Framework and restore clean stock Pterodactyl.${N}"
    echo -e " ${D}  Your .env file, database, servers & users will remain safe.${N}"
    echo -ne "\n ${R}▸ ${W}Proceed with Blueprint Uninstall? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    restore_clean_pterodactyl || return 1

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ BLUEPRINT UNINSTALLED & STOCK PANEL RESTORED${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}BLUEPRINT${N}${C}]═[${D}SELECT 0-5${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            action_install
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            action_switch_version
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            action_list_versions
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            action_repair
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            action_uninstall
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}BLUEPRINT MANAGER ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-5.${N}"
            sleep 0.9
            ;;
    esac
done
