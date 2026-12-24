#!/usr/bin/env bash
# ==============================================================================
#  PTERODACTYL PANEL & WINGS — RCLONE GOOGLE DRIVE BACKUP & MIGRATION HUB
#  Clean Google Drive Auto-Setup (No Ugly Provider List) • Flexible Drive Folders
#  Separate Panel & Wings Files • Live Next-Backup Countdown • Auto 500 Recovery
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

set -uo pipefail

SCRIPT_RAW_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/tool/ptero-migrate/install.sh"
CONF_FILE="/etc/spark-ptero-migrate.conf"
STATE_FILE="/etc/spark-ptero-migrate.state"
INSTALL_BIN="/usr/local/bin/spark-ptero-migrate"
CRON_FILE="/etc/cron.d/spark-ptero-backup"
LOG_FILE="/var/log/spark-ptero-backup.log"
LOCK_FILE="/tmp/spark-ptero-backup.lock"
TMP_WORK="/tmp/.spark_ptero_work_$$"
TMP_LOG="/tmp/.spark_ptero_step_$$.log"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -rf "$TMP_WORK" "$TMP_LOG"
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
P="\e[38;5;213m"
A="\e[38;5;214m"
BOLD="\e[1m"
N="\e[0m"

# Default Config Values
RCLONE_REMOTE=""
FOLDER_LAYOUT="nested"          # "nested" = MainFolder/Panel & MainFolder/Wings | "direct" = Panel & Wings in Drive root
DRIVE_BASE="PanelAndWingsBackup"
PANEL_FOLDER="Panel"
WINGS_FOLDER="Wings"
USE_NODE_SUBFOLDER="no"         # "no" = directly inside Wings folder | "yes" = Wings/<NODE_TAG>
NODE_TAG="$(hostname -s 2>/dev/null || echo node1)"
FOLDERS_CONFIGURED="0"
PANEL_DIR="/var/www/pterodactyl"
WINGS_LIB_DIR="/var/lib/pterodactyl"
WINGS_ETC_DIR="/etc/pterodactyl"
AUTO_CRON_EXPR="0 */6 * * *"
AUTO_CRON_LABEL="6h"
AUTO_CRON_MODE="--auto-all"

SYS_OS="Linux"
SYS_IP=""
SYS_RAM="N/A"
SYS_DISK="N/A"
VERIFIED_SIZE=""
BOX_W=74
INNER_W=72
LEFT_W=36
RIGHT_W=37
TWO_COL=1
HR=""
THIN=""
L_HR=""
R_HR=""
L_THIN=""
R_THIN=""

# ==========================================================
# CONFIG PERSISTENCE & DRIVE PATH BUILDERS
# ==========================================================
load_config() {
    if [[ -f "$CONF_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$CONF_FILE" 2>/dev/null || true
    fi
    FOLDER_LAYOUT="${FOLDER_LAYOUT:-nested}"
    USE_NODE_SUBFOLDER="${USE_NODE_SUBFOLDER:-no}"
    FOLDERS_CONFIGURED="${FOLDERS_CONFIGURED:-0}"
    AUTO_CRON_EXPR="${AUTO_CRON_EXPR:-0 */6 * * *}"
    AUTO_CRON_LABEL="${AUTO_CRON_LABEL:-6h}"
    AUTO_CRON_MODE="${AUTO_CRON_MODE:---auto-all}"

    if command -v rclone >/dev/null 2>&1; then
        if [[ -n "$RCLONE_REMOTE" ]] && ! rclone listremotes 2>/dev/null | grep -qx "${RCLONE_REMOTE}:"; then
            RCLONE_REMOTE=""
        fi
        if [[ -z "$RCLONE_REMOTE" ]]; then
            local first_rem
            first_rem=$(rclone listremotes 2>/dev/null | head -n 1 | sed 's/:$//')
            [[ -n "$first_rem" ]] && RCLONE_REMOTE="$first_rem"
        fi
    fi
}

save_config() {
    mkdir -p "$(dirname "$CONF_FILE")"
    cat <<EOF > "$CONF_FILE"
RCLONE_REMOTE="${RCLONE_REMOTE}"
FOLDER_LAYOUT="${FOLDER_LAYOUT}"
DRIVE_BASE="${DRIVE_BASE}"
PANEL_FOLDER="${PANEL_FOLDER}"
WINGS_FOLDER="${WINGS_FOLDER}"
USE_NODE_SUBFOLDER="${USE_NODE_SUBFOLDER}"
NODE_TAG="${NODE_TAG}"
FOLDERS_CONFIGURED="${FOLDERS_CONFIGURED}"
PANEL_DIR="${PANEL_DIR}"
WINGS_LIB_DIR="${WINGS_LIB_DIR}"
WINGS_ETC_DIR="${WINGS_ETC_DIR}"
AUTO_CRON_EXPR="${AUTO_CRON_EXPR}"
AUTO_CRON_LABEL="${AUTO_CRON_LABEL}"
AUTO_CRON_MODE="${AUTO_CRON_MODE}"
EOF
    chmod 600 "$CONF_FILE"
}

record_last_backup() {
    local target="$1"
    local now_ts
    now_ts=$(date '+%Y-%m-%d %H:%M:%S %Z')
    local last_p="" last_w=""
    if [[ -f "$STATE_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$STATE_FILE" 2>/dev/null || true
        last_p="${LAST_PANEL_BACKUP:-}"
        last_w="${LAST_WINGS_BACKUP:-}"
    fi
    [[ "$target" == "panel" ]] && last_p="$now_ts"
    [[ "$target" == "wings" ]] && last_w="$now_ts"
    mkdir -p "$(dirname "$STATE_FILE")"
    cat <<EOF > "$STATE_FILE"
LAST_PANEL_BACKUP="${last_p}"
LAST_WINGS_BACKUP="${last_w}"
EOF
    chmod 600 "$STATE_FILE"
}

remote_panel_path() {
    local rem="${RCLONE_REMOTE:-gdrive}"
    local base="${DRIVE_BASE#/}"; base="${base%/}"
    local pf="${PANEL_FOLDER#/}"; pf="${pf%/}"

    if [[ "$FOLDER_LAYOUT" == "nested" && -n "$base" ]]; then
        [[ -n "$pf" ]] && printf '%s:%s/%s' "$rem" "$base" "$pf" || printf '%s:%s' "$rem" "$base"
    else
        printf '%s:%s' "$rem" "${pf:-Panel}"
    fi
}

remote_wings_path() {
    local rem="${RCLONE_REMOTE:-gdrive}"
    local base="${DRIVE_BASE#/}"; base="${base%/}"
    local wf="${WINGS_FOLDER#/}"; wf="${wf%/}"
    local nt="${NODE_TAG#/}"; nt="${nt%/}"
    local path=""

    if [[ "$FOLDER_LAYOUT" == "nested" && -n "$base" ]]; then
        [[ -n "$wf" ]] && path="${base}/${wf}" || path="${base}"
    else
        path="${wf:-Wings}"
    fi

    if [[ "$USE_NODE_SUBFOLDER" == "yes" && -n "$nt" ]]; then
        path="${path}/${nt}"
    fi
    printf '%s:%s' "$rem" "${path#/}"
}

# ==========================================================
# UI PRIMITIVES (SPARK TECH | SKA)
# ==========================================================
ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

sanitize_folder() {
    local v
    v=$(ascii_clean "$1")
    v="${v#/}"
    v="${v%/}"
    v="${v//../}"
    printf '%s' "$v"
}

sanitize_remote_name() {
    printf '%s' "$1" | LC_ALL=C tr -cd 'A-Za-z0-9_-'
}

human_bytes() {
    local b="${1:-0}"
    [[ "$b" =~ ^[0-9]+$ ]] || { printf '%s' "$b"; return; }
    awk -v b="$b" 'BEGIN {
        split("B KB MB GB TB", u, " ");
        i = 1;
        while (b >= 1024 && i < 5) { b /= 1024; i++; }
        if (i == 1) printf "%d %s", b, u[i];
        else printf "%.2f %s", b, u[i];
    }'
}

repeat_str() {
    local ch="$1" n="$2" out="" i
    for ((i=0; i<n; i++)); do out+="$ch"; done
    printf '%s' "$out"
}

refresh_box_dims() {
    local cols=""
    cols=$(tput cols 2>/dev/null || true)
    if [[ ! "$cols" =~ ^[0-9]+$ || "$cols" -lt 20 ]]; then
        cols=$(stty size 2>/dev/null | awk '{print $2}' || true)
    fi
    if [[ ! "$cols" =~ ^[0-9]+$ || "$cols" -lt 20 ]]; then
        cols="${COLUMNS:-78}"
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=78

    BOX_W=$((cols - 4))
    ((BOX_W > 79)) && BOX_W=79
    ((BOX_W < 38)) && BOX_W=38
    INNER_W=$((BOX_W - 2))

    if ((BOX_W >= 63)); then
        TWO_COL=1
        LEFT_W=$(( (BOX_W - 1) / 2 ))
        RIGHT_W=$(( BOX_W - 1 - LEFT_W ))
        L_HR=$(repeat_str '═' "$LEFT_W")
        R_HR=$(repeat_str '═' "$RIGHT_W")
        L_THIN=$(repeat_str '─' "$LEFT_W")
        R_THIN=$(repeat_str '─' "$RIGHT_W")
    else
        TWO_COL=0
    fi

    HR=$(repeat_str '═' "$BOX_W")
    THIN=$(repeat_str '─' "$INNER_W")
}

strip_ansi() {
    local esc=$'\033'
    printf '%b' "$1" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g"
}

visible_len() {
    local plain
    plain=$(strip_ansi "$1")
    printf '%s' "${#plain}"
}

fit_cell() {
    local content="$1" max_w="$2"
    local plain len pad
    len=$(visible_len "$content")
    if ((len > max_w)); then
        plain=$(strip_ansi "$content")
        plain="${plain:0:$((max_w - 1))}…"
        content="${W}${plain}${N}"
        len=${#plain}
    fi
    pad=$((max_w - len))
    ((pad < 0)) && pad=0
    printf "%b%*s" "$content" "$pad" ""
}

box_row() {
    local col="$1" content="$2"
    local cell
    cell=$(fit_cell "$content" "$INNER_W")
    printf " ${col}║${N} %b ${col}║${N}\n" "$cell"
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

grid_top_join() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╠%s╦%s╣${N}\n" "$L_HR" "$R_HR"
    else
        printf " ${col}╠%s╣${N}\n" "$HR"
    fi
}

grid_mid_sep() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╟${D}%s${col}┼${D}%s${col}╢${N}\n" "$L_THIN" "$R_THIN"
    else
        box_divider "$col"
    fi
}

grid_bottom_end() {
    local col="${1:-$C}"
    if ((TWO_COL == 1)); then
        printf " ${col}╚%s╩%s╝${N}\n" "$L_HR" "$R_HR"
    else
        printf " ${col}╚%s╝${N}\n" "$HR"
    fi
}

grid_pair() {
    local col="$1"
    local l_title="$2" l_sub="$3"
    local r_title="$4" r_sub="$5"

    if ((TWO_COL == 1)); then
        local lc1 rc1 lc2 rc2
        lc1=$(fit_cell "$l_title" $((LEFT_W - 2)))
        rc1=$(fit_cell "$r_title" $((RIGHT_W - 2)))
        lc2=$(fit_cell "$l_sub"   $((LEFT_W - 2)))
        rc2=$(fit_cell "$r_sub"   $((RIGHT_W - 2)))
        printf " ${col}║${N} %b ${col}│${N} %b ${col}║${N}\n" "$lc1" "$rc1"
        printf " ${col}║${N} %b ${col}│${N} %b ${col}║${N}\n" "$lc2" "$rc2"
    else
        box_split "$col" "$l_title" "$l_sub"
        box_split "$col" "$r_title" "$r_sub"
    fi
}

run_step() {
    local current=$1 total=$2 label=$3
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
        printf "\r ${M}${spin[$idx]} ${C}[${P}${fbar}${D}${ebar}${C}] ${Y}%3d%% ${D}│ ${W}%-32.32s${N}" "$percent" "$label"
        idx=$(( (idx + 1) % ${#spin[@]} ))
        sleep 0.08
    done
    wait "$pid"
    local rc=$?
    printf "\e[?25h"

    if [[ $rc -eq 0 ]]; then
        printf "\r ${G}✓ ${C}[${G}${fbar}${D}${ebar}${C}] ${G}%3d%% ${D}│ ${W}%-32.32s${N}\n" "$percent" "$label"
        return 0
    else
        printf "\r ${R}✕ ${C}[${R}${fbar}${D}${ebar}${C}] ${R}%3d%% ${D}│ ${R}%-32.32s${N}\n" "$percent" "${label} (Fail)"
        if [[ -s "$TMP_LOG" ]]; then
            echo -e "\n ${R}▸ Error Details:${N}"
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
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

# ==========================================================
# SYSTEM & SERVICE DETECTION
# ==========================================================
get_sys_info() {
    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null || true)
        fi
        if [[ -z "$SYS_IP" ]] && command -v ip >/dev/null 2>&1; then
            SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
        fi
        [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
        SYS_IP=$(ascii_clean "${SYS_IP:-Offline}")
        SYS_IP="${SYS_IP:0:15}"
    fi

    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(ascii_clean "${NAME:-Linux}")
        SYS_OS="${SYS_OS%% *}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS="${SYS_OS} ${VERSION_ID}"
    fi
    SYS_OS="${SYS_OS:0:14}"

    SYS_RAM=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
    SYS_RAM=$(ascii_clean "${SYS_RAM:-N/A}")
    SYS_DISK=$(df -h / 2>/dev/null | awk 'NR==2 {print $4}' | tr -cd '0-9A-Za-z.')
    [[ -z "$SYS_DISK" ]] && SYS_DISK="N/A"
}

get_env_val() {
    local key="$1" file="$2"
    [[ -f "$file" ]] || return 0
    local val
    val=$(grep -E "^${key}=" "$file" 2>/dev/null | tail -n 1 | cut -d'=' -f2-)
    val="${val%\"}" ; val="${val#\"}"
    val="${val%\'}" ; val="${val#\'}"
    val="${val%$'\r'}"
    printf '%s' "$val"
}

set_env_val() {
    local key="$1" val="$2" file="$3"
    local esc_val
    esc_val=$(printf '%s' "$val" | sed -e 's/[\\&|]/\\&/g')
    if grep -qE "^${key}=" "$file" 2>/dev/null; then
        sed -i "s|^${key}=.*|${key}=${esc_val}|" "$file"
    else
        printf '%s=%s\n' "$key" "$val" >> "$file"
    fi
}

mysql_bin() {
    command -v mariadb >/dev/null 2>&1 && echo "mariadb" || echo "mysql"
}

mysqldump_bin() {
    command -v mariadb-dump >/dev/null 2>&1 && echo "mariadb-dump" || echo "mysqldump"
}

install_rclone_pkg() {
    if command -v curl >/dev/null 2>&1; then
        run_step 1 1 "Installing latest rclone" bash -c "curl -fsSL https://rclone.org/install.sh | bash" && return 0
    fi
    if command -v apt-get >/dev/null 2>&1; then
        run_step 1 1 "Installing rclone (APT)" bash -c "DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq rclone" && return 0
    elif command -v dnf >/dev/null 2>&1; then
        run_step 1 1 "Installing rclone (DNF)" dnf install -y -q rclone && return 0
    fi
    return 1
}

# On-demand check: runs ONLY when user selects Backup/Restore/Auto-Backup and Rclone is missing

is_cron_installed() {
    command -v cron >/dev/null 2>&1 || command -v crond >/dev/null 2>&1 || [[ -x /usr/sbin/cron || -x /usr/sbin/crond ]]
}

is_cron_running() {
    systemctl is-active --quiet cron 2>/dev/null || \
    systemctl is-active --quiet crond 2>/dev/null || \
    pgrep -x cron >/dev/null 2>&1 || \
    pgrep -x crond >/dev/null 2>&1
}

ensure_cron_service() {
    if ! is_cron_installed; then
        echo -e "\n ${Y}▸ Cron service is not installed on this VPS — installing automatically...${N}"
        if command -v apt-get >/dev/null 2>&1; then
            run_step 1 2 "Installing cron package (APT)" bash -c "DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cron" || return 1
        elif command -v dnf >/dev/null 2>&1; then
            run_step 1 2 "Installing cronie package (DNF)" dnf install -y -q cronie || return 1
        elif command -v yum >/dev/null 2>&1; then
            run_step 1 2 "Installing cronie package (YUM)" yum install -y -q cronie || return 1
        elif command -v apk >/dev/null 2>&1; then
            run_step 1 2 "Installing dcron package (APK)" apk add --no-cache dcron || return 1
        else
            echo -e " ${R}✕ Unsupported package manager. Please install 'cron' or 'cronie' manually.${N}"
            return 1
        fi
    fi

    _start_cron_daemon() {
        if command -v systemctl >/dev/null 2>&1; then
            systemctl enable --now cron 2>/dev/null || systemctl enable --now crond 2>/dev/null || true
            systemctl restart cron 2>/dev/null || systemctl restart crond 2>/dev/null || true
        else
            service cron start 2>/dev/null || service crond start 2>/dev/null || rc-service dcron start 2>/dev/null || true
        fi
        is_cron_running
    }

    if ! is_cron_running; then
        run_step 2 2 "Enabling & starting cron daemon" _start_cron_daemon || {
            echo -e " ${R}✕ Cron daemon failed to start! Check: systemctl status cron${N}"
            return 1
        }
    fi
    return 0
}

ensure_rclone_ready() {
    if ! command -v rclone >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ rclone is not installed yet.${N}"
        echo -ne " ${C}▸ Install rclone automatically now? ${D}(Y/n)${W}: ${G}"
        read -r inst_rc
        printf "${N}\n"
        [[ "$inst_rc" =~ ^[Nn]$ ]] && return 1
        install_rclone_pkg || return 1
    fi

    if [[ -z "$RCLONE_REMOTE" ]] || ! rclone listremotes 2>/dev/null | grep -qx "${RCLONE_REMOTE}:"; then
        echo -e "\n ${Y}▸ Google Drive is not connected yet — starting Clean Rclone Setup...${N}"
        setup_rclone_wizard || return 1
    fi

    # Ask Drive Folder Structure once if not confirmed yet
    if [[ "$FOLDERS_CONFIGURED" != "1" ]]; then
        setup_drive_folders_wizard || return 1
    fi
    return 0
}

verify_remote_file() {
    local rfile="$1"
    VERIFIED_SIZE=""
    local raw_bytes
    raw_bytes=$(rclone lsl "$rfile" 2>/dev/null | awk 'NR==1 {print $1}')
    if [[ -n "$raw_bytes" && "$raw_bytes" =~ ^[0-9]+$ && "$raw_bytes" -gt 0 ]]; then
        VERIFIED_SIZE=$(human_bytes "$raw_bytes")
        return 0
    fi
    return 1
}

view_remote_backups() {
    local rpath="$1" title="$2"
    echo -e "\n ${C}▸ Checking backups in ${W}${rpath}${C}...${N}"
    local lines=() line
    while IFS= read -r line; do
        [[ -n "$line" ]] && lines+=("$line")
    done < <(rclone lsl "$rpath" 2>/dev/null | grep -E '\.(tar\.gz|tgz|sql)$' | sort -k2,3 -r)

    echo ""
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${P}◈${N} ${W}${BOLD}${title}${N}" "${D}${#lines[@]} file(s)${N}"
    echo -e " ${V}╠${HR}╣${N}"
    if ((${#lines[@]} == 0)); then
        box_row "$V" " ${Y}○ No backup files found yet in ${rpath}${N}"
    else
        local i max_show=8
        ((${#lines[@]} < max_show)) && max_show=${#lines[@]}
        for ((i=0; i<max_show; i++)); do
            local sz dt fname hsz
            sz=$(awk '{print $1}' <<< "${lines[$i]}")
            dt=$(awk '{print $2}' <<< "${lines[$i]}")
            fname=$(awk '{$1=$2=$3=""; sub(/^[[:space:]]+/,""); print}' <<< "${lines[$i]}")
            hsz=$(human_bytes "$sz")
            box_split "$V" " ${G}✓${N} ${W}${fname}${N}" "${C}${hsz}${N} ${D}(${dt})${N}"
        done
    fi
    echo -e " ${V}╚${HR}╝${N}"
}

# ==========================================================
# HEADER & MAIN MENU (SHOWN IMMEDIATELY ON LAUNCH)
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local p_st w_st r_st c_st
    [[ -f "${PANEL_DIR}/.env" ]] && p_st="${G}● Panel${N}" || p_st="${D}○ Panel${N}"
    if systemctl is-active --quiet wings 2>/dev/null; then
        w_st="${G}● Wings${N}"
    elif [[ -d "$WINGS_LIB_DIR" ]]; then
        w_st="${Y}● Wings(Off)${N}"
    else
        w_st="${D}○ Wings${N}"
    fi
    if command -v rclone >/dev/null 2>&1 && [[ -n "$RCLONE_REMOTE" ]]; then
        r_st="${G}● ${RCLONE_REMOTE}:${N}"
    else
        r_st="${R}○ No Drive${N}"
    fi
    if [[ -f "$CRON_FILE" ]]; then
        if is_cron_running && [[ -s "$INSTALL_BIN" ]]; then
            c_st="${G}● Auto:${AUTO_CRON_LABEL}${N}"
        else
            c_st="${R}⚠ Auto:NO CRON${N}"
        fi
    else
        c_st="${D}○ Auto:OFF${N}"
    fi

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 54)); then
        box_center "$M" "${C}${BOLD}█▀█ ▀█▀ █▀▀ █▀█ █▀█   █▄ ▄█ ▀█▀ █▀▀ █▀█ ▄▀█ ▀█▀ █▀▀${N}"
        box_center "$M" "${V}${BOLD}█▀▀  █  █▀▀ █▀▄ █ █   █ ▀ █  █  █ █ █▀▄ █▀█  █  █▀▀${N}"
        box_center "$M" "${B}${BOLD}▀    ▀  ▀▀▀ ▀ ▀ ▀▀▀   ▀   ▀ ▀▀▀ ▀▀▀ ▀ ▀ ▀ ▀  ▀  ▀▀▀${N}"
    else
        box_center "$M" "${C}${BOLD}PTERO MIGRATE${N} ${P}│${N} ${A}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    box_center "$M" "${D}✦${N} ${P}ZERO-SFTP GOOGLE DRIVE BACKUP & VPS MIGRATION${N} ${D}✦${N}"
    echo -e " ${M}╠${HR}╣${N}"
    box_split "$M" " ${p_st} ${D}│${N} ${w_st} ${D}│${N} ${r_st}" "${c_st} ${D}│${N} ${G}${SYS_IP}${N}"
    box_split "$M" " ${D}Panel:${N} ${C}$(remote_panel_path)${N}" "${D}Free:${N} ${Y}${SYS_DISK}${N}"
    box_row   "$M" " ${D}Wings:${N} ${C}$(remote_wings_path)${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_main_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}PTERODACTYL BACKUP & MIGRATION HUB${N}" "${V}[ SPARK TECH │ SKA ]${N}"
    grid_top_join "$C"

    grid_pair "$C" \
        " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}${BOLD}Panel Only${N}" \
        "     ${D}Check Backup / Restore Panel${N}" \
        " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}${BOLD}Wings / Node Only${N}" \
        "     ${D}Check Backup / Restore Wings${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${P}${BOLD}[3]${N} ${P}▸${N} ${W}${BOLD}Both (2 Separate Files)${N}" \
        "     ${D}Check Both / Restore Separate${N}" \
        " ${Y}${BOLD}[4]${N} ${Y}▸${N} ${W}${BOLD}Auto Backup (6h Cron)${N}" \
        "     ${D}Default 6h + Instant Test Run${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${A}${BOLD}[5]${N} ${A}▸${N} ${W}${BOLD}Rclone & Folder Config${N}" \
        "     ${D}Google Drive & Folder Layout${N}" \
        " ${R}${BOLD}[6]${N} ${R}▸${N} ${W}${BOLD}Remove Backup / Rclone${N}" \
        "     ${D}Stop Backup & Clean This VPS${N}"

    grid_mid_sep "$C"

    grid_pair "$C" \
        " ${B}${BOLD}[7]${N} ${B}▸${N} ${W}${BOLD}Backup Status & Timer${N}" \
        "     ${D}Next Backup Countdown (P/W/B)${N}" \
        " ${D}${BOLD}[0]${N} ${D}▸${N} ${W}${BOLD}Exit Hub${N}" \
        "     ${D}Close Control Center Safely${N}"

    grid_bottom_end "$C"
    echo ""
}

# ==========================================================
# CLEAN GOOGLE DRIVE FOLDER LAYOUT WIZARD (NESTED OR DIRECT)
# ==========================================================
setup_drive_folders_wizard() {
    echo ""
    echo -e " ${A}╔${HR}╗${N}"
    box_center "$A" "${A}${BOLD}CHOOSE GOOGLE DRIVE BACKUP FOLDER STRUCTURE${N}"
    echo -e " ${A}╠${HR}╣${N}"
    box_split "$A" " ${G}${BOLD}[1]${N} ${W}1 Main Folder → Panel & Wings Subfolders${N}" "${G}(Organized)${N}"
    box_row   "$A" "     ${D}Example: ${C}PanelAndWingsBackup/Panel${D} & ${C}PanelAndWingsBackup/Wings${N}"
    box_divider "$A"
    box_split "$A" " ${C}${BOLD}[2]${N} ${W}Direct Separate Folders in Drive Root${N}" "${D}(No Main Folder)${N}"
    box_row   "$A" "     ${D}Example: ${C}Panel${D} & ${C}Wings${D} directly in Google Drive${N}"
    echo -e " ${A}╚${HR}╝${N}\n"

    echo -ne " ${A}▸ ${W}Choose Folder Style ${D}[Default: 1]${W}: ${C}"
    read -r fmode; printf "${N}"

    if [[ "${fmode:-1}" == "2" ]]; then
        FOLDER_LAYOUT="direct"
        DRIVE_BASE=""
        echo -ne "\n ${C}▸ ${W}Panel Folder Name in Drive ${D}[Default: ${PANEL_FOLDER:-Panel}]${W}: ${C}"
        read -r pf; printf "${N}"
        pf=$(sanitize_folder "$pf")
        [[ -n "$pf" ]] && PANEL_FOLDER="$pf"

        echo -ne " ${C}▸ ${W}Wings Folder Name in Drive ${D}[Default: ${WINGS_FOLDER:-Wings}]${W}: ${C}"
        read -r wf; printf "${N}"
        wf=$(sanitize_folder "$wf")
        [[ -n "$wf" ]] && WINGS_FOLDER="$wf"
    else
        FOLDER_LAYOUT="nested"
        local def_base="${DRIVE_BASE:-PanelAndWingsBackup}"
        echo -ne "\n ${C}▸ ${W}Main Folder Name in Drive ${D}[Default: ${def_base}]${W}: ${C}"
        read -r mb; printf "${N}"
        mb=$(sanitize_folder "$mb")
        DRIVE_BASE="${mb:-$def_base}"

        echo -ne " ${C}▸ ${W}Panel Subfolder inside '${DRIVE_BASE}' ${D}[Default: ${PANEL_FOLDER:-Panel}]${W}: ${C}"
        read -r pf; printf "${N}"
        pf=$(sanitize_folder "$pf")
        PANEL_FOLDER="${pf:-${PANEL_FOLDER:-Panel}}"

        echo -ne " ${C}▸ ${W}Wings Subfolder inside '${DRIVE_BASE}' ${D}[Default: ${WINGS_FOLDER:-Wings}]${W}: ${C}"
        read -r wf; printf "${N}"
        wf=$(sanitize_folder "$wf")
        WINGS_FOLDER="${wf:-${WINGS_FOLDER:-Wings}}"
    fi

    echo -ne " ${C}▸ ${W}Create separate Node subfolder inside Wings (for multi-node)? ${D}(y/N)${W}: ${C}"
    read -r use_nt; printf "${N}"
    if [[ "$use_nt" =~ ^[Yy]$ ]]; then
        USE_NODE_SUBFOLDER="yes"
        echo -ne " ${C}▸ ${W}Node Subfolder Name ${D}[Default: ${NODE_TAG}]${W}: ${C}"
        read -r nt; printf "${N}"
        nt=$(sanitize_folder "$nt")
        [[ -n "$nt" ]] && NODE_TAG="$nt"
    else
        USE_NODE_SUBFOLDER="no"
    fi

    FOLDERS_CONFIGURED="1"
    save_config

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ GOOGLE DRIVE FOLDERS SAVED${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Panel Path :${N} ${W}$(remote_panel_path)/${N}"
    box_row "$G" " ${C}▸${N} ${D}Wings Path :${N} ${W}$(remote_wings_path)/${N}"
    echo -e " ${G}╚${HR}╝${N}"
    return 0
}

# ==========================================================
# CLEAN GOOGLE DRIVE RCLONE SETUP (ALWAYS GOOGLE DRIVE — ZERO UGLY LIST)
# ==========================================================
setup_google_drive_clean() {
    local def_name="gdrive"
    if rclone listremotes 2>/dev/null | grep -qx "gdrive:"; then
        def_name="gdrive2"
    fi

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}GOOGLE DRIVE SETUP (CLEAN AUTO MODE)${N}" "${G}Type: Google Drive${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" " ${D}Storage is auto-locked to Google Drive — no messy 50-provider list!${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    # Step 1: Remote Name
    echo -ne " ${C}▸ ${W}Step 1 — Remote Name ${D}[Default: ${def_name}]${W}: ${C}"
    read -r raw_name; printf "${N}"
    local rname
    rname=$(sanitize_remote_name "${raw_name:-$def_name}")
    [[ -z "$rname" ]] && rname="$def_name"

    # Step 2: Optional OAuth Client ID & Secret (fixes 403 rate_limit_exceeded)
    echo -e "\n ${D}  Optional: Paste your Google Cloud Desktop Client ID & Secret to avoid 403 limit (or Enter to skip).${N}"
    echo -ne " ${C}▸ ${W}Step 2 — Client ID ${D}[Optional / Enter to skip]${W}: ${C}"
    read -r g_client_id; printf "${N}"
    g_client_id=$(ascii_clean "$g_client_id")
    g_client_id="${g_client_id// /}"

    local g_client_secret=""
    if [[ -n "$g_client_id" ]]; then
        echo -ne " ${C}▸ ${W}         Client Secret: ${C}"
        read -r g_client_secret; printf "${N}"
        g_client_secret=$(ascii_clean "$g_client_secret")
        g_client_secret="${g_client_secret// /}"
    fi

    # Step 3: Auth Method (Termux Token vs VPS SSH Tunnel — both skip the ugly provider list!)
    echo ""
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${P}◈${N} ${W}${BOLD}STEP 3 — CHOOSE GOOGLE LOGIN METHOD${N}" "${D}Remote: ${rname}:${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_split "$V" " ${G}${BOLD}[1]${N} ${W}Termux / Local Terminal Token${N}" "${G}(Recommended for VPS)${N}"
    box_split "$V" " ${C}${BOLD}[2]${N} ${W}SSH Port-Forward / Local Browser${N}" "${D}(Port 53682 Tunnel)${N}"
    echo -e " ${V}╚${HR}╝${N}\n"

    echo -ne " ${V}▸ ${W}Choose Auth Method ${D}[Default: 1]${W}: ${C}"
    read -r auth_m; printf "${N}"

    if [[ "${auth_m:-1}" == "2" ]]; then
        echo ""
        echo -e " ${C}╔${HR}╗${N}"
        box_row "$C" " ${Y}Run in a 2nd Termux/PC tab:${N} ${G}${BOLD}ssh -L 53682:127.0.0.1:53682 root@${SYS_IP}${N}"
        box_row "$C" " ${D}Then open the http://127.0.0.1:53682/auth link in your browser.${N}"
        echo -e " ${C}╚${HR}╝${N}\n"
        read -rp " Press Enter when SSH tunnel is ready..."
        echo ""
        rclone config delete "$rname" >/dev/null 2>&1 || true
        if [[ -n "$g_client_id" && -n "$g_client_secret" ]]; then
            rclone config create "$rname" drive scope=drive client_id="$g_client_id" client_secret="$g_client_secret" config_is_local=true
        else
            rclone config create "$rname" drive scope=drive config_is_local=true
        fi
    else
        local auth_cmd='rclone authorize "drive"'
        if [[ -n "$g_client_id" && -n "$g_client_secret" ]]; then
            local b64_blob
            b64_blob=$(printf '{"client_id":"%s","client_secret":"%s","scope":"drive"}' "$g_client_id" "$g_client_secret" | base64 | tr -d '\r\n=')
            auth_cmd="rclone authorize \"drive\" \"${b64_blob}\""
        fi

        echo ""
        echo -e " ${C}╔${HR}╗${N}"
        box_center "$C" "${G}${BOLD}RUN THIS COMMAND IN TERMUX & PASTE THE JSON TOKEN${N}"
        echo -e " ${C}╚${HR}╝${N}\n"
        echo -e " ${G}${BOLD}pkill -9 rclone 2>/dev/null || true; ${auth_cmd}${N}\n"
        echo -e " ${D}Login in browser → paste the JSON ({...}) or Base64 (eyJ...) token below:${N}\n"

        echo -ne " ${M}▸ ${W}Paste Google Drive Token (JSON or eyJ... Base64): ${C}"
        read -r raw_token
        printf "${N}"
        raw_token=$(printf '%s' "$raw_token" | tr -d '\r\n ' | sed 's/^"//; s/"$//')

        local token_json=""
        if [[ "$raw_token" == \{*\} && "$raw_token" == *"access_token"* ]]; then
            token_json="$raw_token"
        elif [[ "$raw_token" == eyJ* ]]; then
            # rclone authorize with base64 config outputs unpadded base64 of {"token":"{...}"}
            local padded="$raw_token" rem=$(( ${#raw_token} % 4 ))
            if (( rem == 2 )); then padded="${padded}=="; elif (( rem == 3 )); then padded="${padded}="; fi
            local decoded=""
            decoded=$(printf '%s' "$padded" | base64 -d 2>/dev/null || true)
            if [[ -n "$decoded" ]]; then
                if command -v python3 >/dev/null 2>&1; then
                    token_json=$(python3 -c 'import json,sys
try:
    d=json.loads(sys.stdin.read())
    t=d.get("token","") if isinstance(d,dict) else ""
    if isinstance(t,dict): print(json.dumps(t,separators=(",",":")))
    elif isinstance(t,str) and "access_token" in t: print(t)
    elif isinstance(d,dict) and "access_token" in d: print(json.dumps(d,separators=(",",":")))
except Exception:
    pass' <<< "$decoded")
                else
                    # Pure shell fallback for {"token":"{\"access_token\":...}"}
                    token_json=$(printf '%s' "$decoded" | sed -n 's/.*"token":"\({.*}\)".*/\1/p' | sed 's/\\"/"/g; s/\\\\/\\/g')
                    [[ -z "$token_json" && "$decoded" == *"access_token"* ]] && token_json="$decoded"
                fi
            fi
        fi

        if [[ -z "$token_json" || "$token_json" != \{*\} || "$token_json" != *"access_token"* ]]; then
            echo -e "\n ${R}✕ Invalid token! Paste the full JSON ({...}) or Base64 (eyJ...) token printed by rclone authorize.${N}"
            return 1
        fi

        _create_gdrive() {
            rclone config delete "$rname" >/dev/null 2>&1 || true
            if [[ -n "$g_client_id" && -n "$g_client_secret" ]]; then
                rclone config create "$rname" drive scope=drive client_id="$g_client_id" client_secret="$g_client_secret" token="$token_json" --non-interactive
            else
                rclone config create "$rname" drive scope=drive token="$token_json" --non-interactive
            fi
        }

        echo ""
        run_step 1 2 "Saving Google Drive remote (${rname}:)" _create_gdrive || return 1
        run_step 2 2 "Verifying Google Drive connection" rclone lsd "${rname}:" || {
            echo -e "\n ${Y}▸ Remote saved, but Drive verification failed. Check your token/Client ID.${N}"
            return 1
        }
    fi

    if ! rclone listremotes 2>/dev/null | grep -qx "${rname}:"; then
        echo -e "\n ${R}✕ Failed to create remote '${rname}:'.${N}"
        return 1
    fi

    RCLONE_REMOTE="$rname"
    save_config
    echo -e "\n ${G}✓ Google Drive remote '${C}${BOLD}${RCLONE_REMOTE}:${G}' connected cleanly!${N}"
    return 0
}

setup_rclone_wizard() {
    if ! command -v rclone >/dev/null 2>&1; then
        install_rclone_pkg || return 1
    fi

    local remotes=() r
    while IFS= read -r r; do
        [[ -n "$r" ]] && remotes+=("${r%:}")
    done < <(rclone listremotes 2>/dev/null || true)

    if ((${#remotes[@]} == 0)); then
        setup_google_drive_clean
        return $?
    fi

    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}SELECT OR ADD GOOGLE DRIVE REMOTE${N}" "${D}Clean Setup${N}"
    echo -e " ${C}╠${HR}╣${N}"
    local i
    for i in "${!remotes[@]}"; do
        local act=""
        [[ "${remotes[$i]}" == "$RCLONE_REMOTE" ]] && act="${G}(ACTIVE)${N}" || act="${D}Switch${N}"
        box_split "$C" " ${G}[$((i + 1))]${N} ${W}Use existing remote: ${C}${remotes[$i]}:${N}" "$act"
    done
    box_divider "$C"
    box_split "$C" " ${Y}${BOLD}[N]${N} ${W}Connect New Google Drive Account${N}" "${G}(Clean Auto Setup)${N}"
    box_split "$C" " ${D}[0] Cancel${N}" "${D}Back${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Choose Remote ${D}(1-${#remotes[@]} │ N=New Drive │ 0=Back)${W}: ${C}"
    read -r rch; printf "${N}"

    case "${rch,,}" in
        0|"") return 1 ;;
        n) setup_google_drive_clean ;;
        *)
            if [[ "$rch" =~ ^[0-9]+$ ]] && ((rch >= 1 && rch <= ${#remotes[@]})); then
                RCLONE_REMOTE="${remotes[$((rch - 1))]}"
                save_config
                echo -e "\n ${G}✓ Active Google Drive Remote set to:${N} ${C}${BOLD}${RCLONE_REMOTE}:${N}"
                return 0
            else
                echo -e "\n ${R}✕ Invalid selection.${N}"
                return 1
            fi
            ;;
    esac
}

# ==========================================================
# CORE: PANEL BACKUP (SEPARATE FILE: panel-backup-<ts>.tar.gz)
# ==========================================================
do_panel_backup() {
    local quiet="${1:-0}"
    local env_file="${PANEL_DIR}/.env"
    if [[ ! -f "$env_file" ]]; then
        echo -e " ${R}✕ Panel .env not found at ${W}${env_file}${N}"
        return 1
    fi

    local db_name db_user db_pass db_host db_port
    db_name=$(get_env_val "DB_DATABASE" "$env_file")
    db_user=$(get_env_val "DB_USERNAME" "$env_file")
    db_pass=$(get_env_val "DB_PASSWORD" "$env_file")
    db_host=$(get_env_val "DB_HOST" "$env_file")
    db_port=$(get_env_val "DB_PORT" "$env_file")
    db_name="${db_name:-panel}"
    db_host="${db_host:-127.0.0.1}"
    db_port="${db_port:-3306}"

    local ts work_dir dump_cmd archive_name archive_path rpath
    ts=$(date '+%Y-%m-%d_%H-%M-%S')
    work_dir="${TMP_WORK}/panel_${ts}"
    mkdir -p "$work_dir"
    dump_cmd=$(mysqldump_bin)

    _dump_db() {
        if [[ -n "$db_user" && -n "$db_pass" ]]; then
            MYSQL_PWD="$db_pass" "$dump_cmd" -h "$db_host" -P "$db_port" -u "$db_user" \
                --single-transaction --quick --routines --triggers "$db_name" > "${work_dir}/panel.sql" 2>/dev/null && [[ -s "${work_dir}/panel.sql" ]] && return 0
        fi
        "$dump_cmd" -u root --single-transaction --quick --routines --triggers "$db_name" > "${work_dir}/panel.sql" && [[ -s "${work_dir}/panel.sql" ]]
    }

    _pack_panel() {
        cp -a "$env_file" "${work_dir}/.env"
        tar -czf "$archive_path" -C "$work_dir" panel.sql .env
    }

    _upload_panel() {
        rclone mkdir "$rpath"
        rclone move "$archive_path" "${rpath}/" --stats-one-line
    }

    _verify_panel() {
        verify_remote_file "${rpath}/${archive_name}"
    }

    archive_name="panel-backup-${ts}.tar.gz"
    archive_path="${TMP_WORK}/${archive_name}"
    rpath=$(remote_panel_path)

    if ((quiet == 1)); then
        echo "[$(date '+%F %T')] Starting Panel backup (separate file) -> ${rpath}/${archive_name}" >> "$LOG_FILE"
        _dump_db >> "$LOG_FILE" 2>&1 && _pack_panel >> "$LOG_FILE" 2>&1 && _upload_panel >> "$LOG_FILE" 2>&1 && _verify_panel >> "$LOG_FILE" 2>&1
        local rc=$?
        rm -rf "$work_dir" "$archive_path"
        if ((rc == 0)); then record_last_backup "panel"; echo "[$(date '+%F %T')] Panel backup SUCCESS." >> "$LOG_FILE"; else echo "[$(date '+%F %T')] Panel backup FAILED." >> "$LOG_FILE"; fi
        return "$rc"
    fi

    echo ""
    run_step 1 4 "Dumping MySQL database (${db_name})" _dump_db || { rm -rf "$work_dir"; return 1; }
    run_step 2 4 "Packaging panel.sql + .env" _pack_panel || { rm -rf "$work_dir"; return 1; }
    run_step 3 4 "Uploading Panel file to Drive" _upload_panel || { rm -rf "$work_dir" "$archive_path"; return 1; }
    run_step 4 4 "Verifying backup file on Drive" _verify_panel || { rm -rf "$work_dir" "$archive_path"; return 1; }
    rm -rf "$work_dir" "$archive_path"

    verify_remote_file "${rpath}/${archive_name}" || VERIFIED_SIZE="Uploaded"
    record_last_backup "panel"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ PANEL BACKUP CHECK PASSED & VERIFIED ON DRIVE${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Separate File :${N} ${W}${archive_name}${N}"
    box_row "$G" " ${C}▸${N} ${D}Drive Folder  :${N} ${C}${rpath}/${N}"
    box_row "$G" " ${C}▸${N} ${D}Verified Size :${N} ${G}${BOLD}${VERIFIED_SIZE}${N} ${D}(Local temp auto-deleted)${N}"
    echo -e " ${G}╚${HR}╝${N}"
    return 0
}

# ==========================================================
# CORE: PANEL RESTORE / MIGRATE (Drive -> New VPS, Zero SFTP)
# ==========================================================
pick_remote_archive() {
    local rpath="$1" label="$2"
    PICKED_FILE=""

    echo -e "\n ${C}▸ Fetching ${W}${label}${C} backups from ${W}${rpath}${C}...${N}"
    local files=() sizes=() line sz fname
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        sz=$(awk '{print $1}' <<< "$line")
        fname=$(awk '{$1=$2=$3=""; sub(/^[[:space:]]+/,""); print}' <<< "$line")
        files+=("$fname")
        sizes+=("$(human_bytes "$sz")")
    done < <(rclone lsl "$rpath" 2>/dev/null | grep -E '\.(tar\.gz|tgz|sql)$' | sort -k2,3 -r)

    if ((${#files[@]} == 0)); then
        echo -e " ${R}✕ No backup files found in ${W}${rpath}${N}"
        echo -e " ${D}  Check your Drive folder layout in option [5] Rclone & Folder Config.${N}"
        return 1
    fi

    echo ""
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${P}◈${N} ${W}${BOLD}SELECT ${label^^} BACKUP TO RESTORE${N}" "${D}Latest = [1]${N}"
    echo -e " ${V}╠${HR}╣${N}"
    local i max_show=10
    ((${#files[@]} < max_show)) && max_show=${#files[@]}
    for ((i=0; i<max_show; i++)); do
        local tag="${C}${sizes[$i]}${N}"
        ((i == 0)) && tag="${G}(LATEST)${N} ${C}${sizes[$i]}${N}"
        box_split "$V" " ${C}[$((i + 1))]${N} ${W}${files[$i]}${N}" "$tag"
    done
    box_divider "$V"
    box_split "$V" " ${D}[0] Cancel${N}" "${D}Press Enter for [1] Latest${N}"
    echo -e " ${V}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select Backup ${D}[Default: 1]${W}: ${C}"
    read -r fch
    printf "${N}"
    fch="${fch:-1}"
    [[ "$fch" == "0" ]] && return 1
    if [[ ! "$fch" =~ ^[0-9]+$ ]] || ((fch < 1 || fch > max_show)); then
        echo -e " ${R}✕ Invalid selection.${N}"
        return 1
    fi
    PICKED_FILE="${files[$((fch - 1))]}"
    return 0
}

do_panel_restore() {
    local env_file="${PANEL_DIR}/.env"
    if [[ ! -d "$PANEL_DIR" || ! -f "$env_file" ]]; then
        echo -e "\n ${R}✕ Fresh Pterodactyl Panel not found at ${W}${PANEL_DIR}${N}"
        echo -e " ${Y}▸ Install a fresh Pterodactyl Panel on this VPS first, then run Restore.${N}"
        return 1
    fi

    local rpath
    rpath=$(remote_panel_path)
    pick_remote_archive "$rpath" "Panel" || return 1
    local chosen="$PICKED_FILE"

    local new_db_host new_db_port new_db_name new_db_user new_db_pass cur_url new_url
    new_db_host=$(get_env_val "DB_HOST" "$env_file")
    new_db_port=$(get_env_val "DB_PORT" "$env_file")
    new_db_name=$(get_env_val "DB_DATABASE" "$env_file")
    new_db_user=$(get_env_val "DB_USERNAME" "$env_file")
    new_db_pass=$(get_env_val "DB_PASSWORD" "$env_file")
    cur_url=$(get_env_val "APP_URL" "$env_file")
    new_db_host="${new_db_host:-127.0.0.1}"
    new_db_port="${new_db_port:-3306}"
    new_db_name="${new_db_name:-panel}"

    echo -ne "\n ${C}▸ ${W}New Panel URL ${D}[Enter to keep: ${cur_url:-https://${SYS_IP}}]${W}: ${C}"
    read -r inp_url
    printf "${N}"
    new_url="${inp_url:-${cur_url:-https://${SYS_IP}}}"

    echo -ne " ${R}▸ ${W}Overwrite current Panel DB & .env with '${chosen}'? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}\n"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    local work_dir="${TMP_WORK}/panel_restore"
    mkdir -p "$work_dir"
    local mcmd
    mcmd=$(mysql_bin)

    _dl_panel() {
        rclone copyto "${rpath}/${chosen}" "${work_dir}/${chosen}"
        if [[ "$chosen" == *.sql ]]; then
            mv "${work_dir}/${chosen}" "${work_dir}/panel.sql"
        else
            tar -xzf "${work_dir}/${chosen}" -C "$work_dir"
        fi
        [[ -f "${work_dir}/panel.sql" ]]
    }

    _import_panel_db() {
        if [[ -n "$new_db_user" && -n "$new_db_pass" ]]; then
            MYSQL_PWD="$new_db_pass" "$mcmd" -h "$new_db_host" -P "$new_db_port" -u "$new_db_user" "$new_db_name" < "${work_dir}/panel.sql" 2>/dev/null && return 0
        fi
        "$mcmd" -u root "$new_db_name" < "${work_dir}/panel.sql"
    }

    _merge_panel_env() {
        cp -a "$env_file" "${PANEL_DIR}/.env.pre-migrate.bak"
        if [[ -f "${work_dir}/.env" ]]; then
            cp -a "${work_dir}/.env" "$env_file"
            set_env_val "APP_URL" "$new_url" "$env_file"
            set_env_val "DB_HOST" "$new_db_host" "$env_file"
            set_env_val "DB_PORT" "$new_db_port" "$env_file"
            set_env_val "DB_DATABASE" "$new_db_name" "$env_file"
            [[ -n "$new_db_user" ]] && set_env_val "DB_USERNAME" "$new_db_user" "$env_file"
            [[ -n "$new_db_pass" ]] && set_env_val "DB_PASSWORD" "$new_db_pass" "$env_file"
        fi
    }

    _finalize_panel() {
        local web_user="www-data"
        id -u nginx >/dev/null 2>&1 && ! id -u www-data >/dev/null 2>&1 && web_user="nginx"
        cd "$PANEL_DIR" || return 1
        rm -f bootstrap/cache/*.php
        php artisan optimize:clear >/dev/null 2>&1 || true
        php artisan migrate --force >/dev/null 2>&1 || true
        php artisan config:cache >/dev/null 2>&1 || true
        php artisan queue:restart >/dev/null 2>&1 || true
        chown -R "${web_user}:${web_user}" "$PANEL_DIR"
        chmod -R 775 "${PANEL_DIR}/storage" "${PANEL_DIR}/bootstrap/cache" 2>/dev/null || true
        (systemctl restart redis-server pteroq nginx 'php*-fpm' 2>/dev/null || systemctl restart redis pteroq nginx 'php*-fpm' 2>/dev/null) || {
            systemctl restart redis-server 2>/dev/null || systemctl restart redis 2>/dev/null || true
            systemctl restart pteroq 2>/dev/null || true
            systemctl restart nginx 2>/dev/null || true
            local _svc
            for _svc in /lib/systemd/system/php*-fpm.service /usr/lib/systemd/system/php*-fpm.service; do
                [[ -f "$_svc" ]] && systemctl restart "$(basename "$_svc")" 2>/dev/null || true
            done
        }
    }

    run_step 1 4 "Downloading Panel backup from Drive" _dl_panel || { rm -rf "$work_dir"; return 1; }
    run_step 2 4 "Importing panel.sql into MySQL" _import_panel_db || { rm -rf "$work_dir"; return 1; }
    run_step 3 4 "Restoring .env (APP_KEY + new DB)" _merge_panel_env || { rm -rf "$work_dir"; return 1; }
    run_step 4 4 "Auto 500-Error Recovery & Restart" _finalize_panel || true
    rm -rf "$work_dir"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ PANEL RESTORE / MIGRATION COMPLETE${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Panel URL  :${N} ${C}${BOLD}${new_url}${N}"
    box_row "$G" " ${C}▸${N} ${D}APP_KEY    :${N} ${G}Preserved from old .env (No MAC error)${N}"
    box_row "$G" " ${C}▸${N} ${D}DB Binding :${N} ${G}Auto-matched to new VPS database${N}"
    box_row "$G" " ${C}▸${N} ${D}500 Guard  :${N} ${G}Cache, Migrate, chown www-data & Services OK${N}"
    echo -e " ${G}╚${HR}╝${N}"
    return 0
}

# ==========================================================
# CORE: UPDATE NODE ALLOCATION IP IN PANEL MYSQL
# ==========================================================
update_allocation_ip() {
    local env_file="${PANEL_DIR}/.env"
    if [[ ! -f "$env_file" ]]; then
        echo -e "\n ${R}✕ Panel .env not found at ${W}${PANEL_DIR}${R}. Run this on the Panel VPS!${N}"
        return 1
    fi

    echo ""
    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${P}◈${N} ${W}${BOLD}UPDATE NODE ALLOCATION IP (MYSQL)${N}" "${D}Panel Database${N}"
    echo -e " ${V}╠${HR}╣${N}"
    box_row "$V" " ${D}Replaces Old Node IP with New Node IP across all server allocations.${N}"
    echo -e " ${V}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Enter OLD Node IP: ${C}"; read -r old_ip; printf "${N}"
    echo -ne " ${C}▸ ${W}Enter NEW Node IP ${D}[Default: ${SYS_IP}]${W}: ${C}"; read -r new_ip; printf "${N}"
    new_ip="${new_ip:-$SYS_IP}"

    old_ip=$(ascii_clean "$old_ip")
    new_ip=$(ascii_clean "$new_ip")
    if [[ -z "$old_ip" || -z "$new_ip" ]]; then
        echo -e "\n ${R}✕ Both Old IP and New IP are required.${N}"
        return 1
    fi

    local db_name db_user db_pass db_host db_port mcmd
    db_name=$(get_env_val "DB_DATABASE" "$env_file")
    db_user=$(get_env_val "DB_USERNAME" "$env_file")
    db_pass=$(get_env_val "DB_PASSWORD" "$env_file")
    db_host=$(get_env_val "DB_HOST" "$env_file")
    db_port=$(get_env_val "DB_PORT" "$env_file")
    db_name="${db_name:-panel}"
    db_host="${db_host:-127.0.0.1}"
    db_port="${db_port:-3306}"
    mcmd=$(mysql_bin)

    _run_sql_ip() {
        local sql="UPDATE allocations SET ip='${new_ip}' WHERE ip='${old_ip}';"
        if [[ -n "$db_user" && -n "$db_pass" ]]; then
            MYSQL_PWD="$db_pass" "$mcmd" -h "$db_host" -P "$db_port" -u "$db_user" "$db_name" -e "$sql" 2>/dev/null && return 0
        fi
        "$mcmd" -u root "$db_name" -e "$sql"
    }

    echo ""
    run_step 1 1 "Updating allocations (${old_ip} -> ${new_ip})" _run_sql_ip || return 1
    echo -e "\n ${G}✓ Allocations updated! Now change the Node IP/FQDN in Admin → Nodes → Settings.${N}"
}

# ==========================================================
# CORE: WINGS BACKUP (SEPARATE FILE: wings-<node>-<ts>.tar.gz)
# ==========================================================
do_wings_backup() {
    local quiet="${1:-0}"
    if [[ ! -d "$WINGS_LIB_DIR" ]]; then
        echo -e " ${R}✕ Wings directory not found at ${W}${WINGS_LIB_DIR}${N}"
        return 1
    fi

    local ts archive_name archive_path rpath
    ts=$(date '+%Y-%m-%d_%H-%M-%S')
    mkdir -p "$TMP_WORK"
    archive_name="wings-${NODE_TAG}-${ts}.tar.gz"
    archive_path="${TMP_WORK}/${archive_name}"
    rpath=$(remote_wings_path)

    _pack_wings() {
        local targets=()
        [[ -d "${WINGS_LIB_DIR}/volumes" ]] && targets+=("${WINGS_LIB_DIR#/}/volumes")
        [[ -d "${WINGS_LIB_DIR}/backups" ]] && targets+=("${WINGS_LIB_DIR#/}/backups")
        [[ -f "${WINGS_ETC_DIR}/config.yml" ]] && targets+=("${WINGS_ETC_DIR#/}/config.yml")
        if ((${#targets[@]} == 0)); then
            targets+=("${WINGS_LIB_DIR#/}")
        fi
        tar -czpf "$archive_path" -C / "${targets[@]}"
    }

    _upload_wings() {
        rclone mkdir "$rpath"
        rclone move "$archive_path" "${rpath}/" --stats-one-line
    }

    _verify_wings() {
        verify_remote_file "${rpath}/${archive_name}"
    }

    if ((quiet == 1)); then
        echo "[$(date '+%F %T')] Starting Wings backup (separate file) -> ${rpath}/${archive_name}" >> "$LOG_FILE"
        _pack_wings >> "$LOG_FILE" 2>&1 && _upload_wings >> "$LOG_FILE" 2>&1 && _verify_wings >> "$LOG_FILE" 2>&1
        local rc=$?
        rm -f "$archive_path"
        if ((rc == 0)); then record_last_backup "wings"; echo "[$(date '+%F %T')] Wings backup SUCCESS." >> "$LOG_FILE"; else echo "[$(date '+%F %T')] Wings backup FAILED." >> "$LOG_FILE"; fi
        return "$rc"
    fi

    echo ""
    run_step 1 3 "Archiving Wings volumes & config.yml" _pack_wings || { rm -f "$archive_path"; return 1; }
    run_step 2 3 "Uploading Wings file to Drive" _upload_wings || { rm -f "$archive_path"; return 1; }
    run_step 3 3 "Verifying backup file on Drive" _verify_wings || { rm -f "$archive_path"; return 1; }
    rm -f "$archive_path"

    verify_remote_file "${rpath}/${archive_name}" || VERIFIED_SIZE="Uploaded"
    record_last_backup "wings"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ WINGS BACKUP CHECK PASSED & VERIFIED ON DRIVE${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Separate File :${N} ${W}${archive_name}${N}"
    box_row "$G" " ${C}▸${N} ${D}Drive Folder  :${N} ${C}${rpath}/${N}"
    box_row "$G" " ${C}▸${N} ${D}Verified Size :${N} ${G}${BOLD}${VERIFIED_SIZE}${N} ${D}(Local temp auto-deleted)${N}"
    echo -e " ${G}╚${HR}╝${N}"
    return 0
}

# ==========================================================
# CORE: WINGS RESTORE / MIGRATE (Drive -> New VPS, Zero SFTP)
# ==========================================================
do_wings_restore() {
    local rpath
    rpath=$(remote_wings_path)
    pick_remote_archive "$rpath" "Wings" || return 1
    local chosen="$PICKED_FILE"

    echo -ne "\n ${C}▸ ${W}Also overwrite /etc/pterodactyl/config.yml from backup? ${D}(y/N — choose N for new Node config)${W}: ${C}"
    read -r restore_cfg
    printf "${N}"

    echo -ne " ${R}▸ ${W}Stop Wings and restore '${chosen}' to ${WINGS_LIB_DIR}? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}\n"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    local work_dir="${TMP_WORK}/wings_restore"
    mkdir -p "$work_dir"

    _stop_wings() {
        systemctl stop wings 2>/dev/null || true
    }

    _dl_wings() {
        rclone copyto "${rpath}/${chosen}" "${work_dir}/${chosen}"
        [[ -s "${work_dir}/${chosen}" ]]
    }

    _extract_wings() {
        mkdir -p "$WINGS_LIB_DIR" "$WINGS_ETC_DIR"
        if [[ "$restore_cfg" =~ ^[Yy]$ ]]; then
            tar -xzpf "${work_dir}/${chosen}" -C /
        else
            tar -xzpf "${work_dir}/${chosen}" -C / --exclude="etc/pterodactyl/*" --exclude="./etc/pterodactyl/*"
        fi
        if id -u pterodactyl >/dev/null 2>&1; then
            chown -R pterodactyl:pterodactyl "$WINGS_LIB_DIR" 2>/dev/null || true
        fi
    }

    _restart_wings() {
        systemctl restart docker 2>/dev/null || true
        sleep 2
        if [[ -f "${WINGS_ETC_DIR}/config.yml" ]]; then
            systemctl enable --now wings 2>/dev/null || systemctl restart wings 2>/dev/null || true
        fi
    }

    run_step 1 4 "Stopping Wings daemon" _stop_wings || true
    run_step 2 4 "Downloading Wings backup from Drive" _dl_wings || { rm -rf "$work_dir"; return 1; }
    run_step 3 4 "Extracting server volumes (perms)" _extract_wings || { rm -rf "$work_dir"; return 1; }
    run_step 4 4 "Restarting Docker & Wings" _restart_wings || true
    rm -rf "$work_dir"

    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ WINGS / NODE RESTORE COMPLETE${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Volumes Path :${N} ${W}${WINGS_LIB_DIR}/volumes${N}"
    if systemctl is-active --quiet wings 2>/dev/null; then
        box_row "$G" " ${C}▸${N} ${D}Wings Status :${N} ${G}● RUNNING${N}"
    else
        box_row "$G" " ${Y}▸${N} ${D}Wings Status :${N} ${Y}Paste Node config.yml from Panel, then run: systemctl start wings${N}"
    fi
    echo -e " ${G}╚${HR}╝${N}"
    return 0
}

# ==========================================================
# SUB-MENUS: [1] PANEL, [2] WINGS, [3] BOTH (2 SEPARATE FILES)
# ==========================================================
panel_menu() {
    show_header
    echo -e " ${G}╔${HR}╗${N}"
    box_split "$G" "${P}◈${N} ${W}${BOLD}PANEL ONLY — CHECK BACKUP & MIGRATE${N}" "${D}$(remote_panel_path)${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_split "$G" " ${G}${BOLD}[1]${N} ${W}Check / Test Panel Backup Now${N}" "${G}Takes 1 Backup & Verifies${N}"
    box_split "$G" " ${C}${BOLD}[2]${N} ${W}Restore / Migrate Panel Only ← Drive${N}" "${D}Panel Only (Skips Wings)${N}"
    box_split "$G" " ${B}${BOLD}[3]${N} ${W}List Panel Backups on Google Drive${N}" "${D}Check Saved Files & Sizes${N}"
    box_split "$G" " ${M}${BOLD}[4]${N} ${W}Enable Auto-Backup (Panel + Install Cron)${N}" "${G}Auto Cron + 6h Default${N}"
    box_split "$G" " ${Y}${BOLD}[5]${N} ${W}Update Node Allocation IP (MySQL)${N}" "${D}Change Old IP → New IP${N}"
    box_divider "$G"
    box_split "$G" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${G}╚${HR}╝${N}\n"

    echo -ne " ${G}▸ ${W}Select Action ${D}(0-5)${W}: ${C}"
    read -r ch; printf "${N}"

    case "$ch" in
        1) ensure_rclone_ready && do_panel_backup 0 ;;
        2) ensure_rclone_ready && do_panel_restore ;;
        3) ensure_rclone_ready && view_remote_backups "$(remote_panel_path)" "PANEL BACKUPS ON DRIVE" ;;
        4) setup_auto_backup_for_mode "--auto-panel" ;;
        5) update_allocation_ip ;;
        0|"") return 0 ;;
        *) echo -e "\n ${R}✕ Invalid selection.${N}" ;;
    esac
}

wings_menu() {
    show_header
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}WINGS / NODE ONLY — CHECK BACKUP & MIGRATE${N}" "${D}$(remote_wings_path)${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${W}Check / Test Wings Backup Now${N}" "${G}Takes 1 Backup & Verifies${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${W}Restore / Migrate Wings Only ← Drive${N}" "${D}Wings Only (Skips Panel)${N}"
    box_split "$C" " ${B}${BOLD}[3]${N} ${W}List Wings Backups on Google Drive${N}" "${D}Check Saved Files & Sizes${N}"
    box_split "$C" " ${M}${BOLD}[4]${N} ${W}Enable Auto-Backup (Wings + Install Cron)${N}" "${G}Auto Cron + 6h Default${N}"
    box_split "$C" " ${Y}${BOLD}[5]${N} ${W}Update Node Allocation IP (MySQL)${N}" "${D}Run on Panel VPS${N}"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select Action ${D}(0-5)${W}: ${C}"
    read -r ch; printf "${N}"

    case "$ch" in
        1) ensure_rclone_ready && do_wings_backup 0 ;;
        2) ensure_rclone_ready && do_wings_restore ;;
        3) ensure_rclone_ready && view_remote_backups "$(remote_wings_path)" "WINGS BACKUPS ON DRIVE" ;;
        4) setup_auto_backup_for_mode "--auto-wings" ;;
        5) update_allocation_ip ;;
        0|"") return 0 ;;
        *) echo -e "\n ${R}✕ Invalid selection.${N}" ;;
    esac
}

both_menu() {
    show_header
    echo -e " ${P}╔${HR}╗${N}"
    box_split "$P" "${P}◈${N} ${W}${BOLD}BOTH (PANEL + WINGS) — 2 SEPARATE FILES${N}" "${D}Independent Archives${N}"
    echo -e " ${P}╠${HR}╣${N}"
    box_row "$P" " ${D}File 1 (Panel) : ${C}$(remote_panel_path)/panel-backup-<time>.tar.gz${N}"
    box_row "$P" " ${D}File 2 (Wings) : ${C}$(remote_wings_path)/wings-${NODE_TAG}-<time>.tar.gz${N}"
    box_divider "$P"
    box_split "$P" " ${G}${BOLD}[1]${N} ${W}Check / Test BOTH Backups Now${N}" "${G}2 Separate Files + Verify${N}"
    box_split "$P" " ${C}${BOLD}[2]${N} ${W}Full Restore BOTH (Panel + Wings) ← Drive${N}" "${D}Restore Both Files${N}"
    box_split "$P" " ${B}${BOLD}[3]${N} ${W}List ALL Backups on Drive (Panel + Wings)${N}" "${D}Inspect Both Folders${N}"
    box_split "$P" " ${M}${BOLD}[4]${N} ${W}Enable Auto-Backup (Both + Install Cron)${N}" "${G}Auto Cron + 2 Files${N}"
    box_divider "$P"
    box_split "$P" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${P}╚${HR}╝${N}\n"

    echo -ne " ${P}▸ ${W}Select Action ${D}(0-4)${W}: ${C}"
    read -r ch; printf "${N}"

    case "$ch" in
        1)
            ensure_rclone_ready || return 1
            echo -e "\n ${C}━━━ File 1/2: Panel Separate Backup & Drive Check ━━━${N}"
            do_panel_backup 0 || echo -e " ${Y}▸ Panel backup skipped/failed, continuing to Wings...${N}"
            echo -e "\n ${C}━━━ File 2/2: Wings Separate Backup & Drive Check ━━━${N}"
            do_wings_backup 0
            ;;
        2)
            ensure_rclone_ready || return 1
            echo -e "\n ${C}━━━ Step 1/2: Restoring Panel Backup File ━━━${N}"
            do_panel_restore || return 1
            echo -e "\n ${C}━━━ Step 2/2: Restoring Wings Backup File ━━━${N}"
            do_wings_restore || return 1
            echo -ne "\n ${Y}▸ ${W}Did your VPS IP change? Update Node Allocation IP in MySQL now? ${D}(y/N)${W}: ${C}"
            read -r upd_ip; printf "${N}"
            [[ "$upd_ip" =~ ^[Yy]$ ]] && update_allocation_ip
            ;;
        3)
            ensure_rclone_ready || return 1
            view_remote_backups "$(remote_panel_path)" "FILE 1 — PANEL BACKUPS ON DRIVE"
            view_remote_backups "$(remote_wings_path)" "FILE 2 — WINGS BACKUPS ON DRIVE"
            ;;
        4)
            setup_auto_backup_for_mode "--auto-all"
            ;;
        0|"") return 0 ;;
        *) echo -e "\n ${R}✕ Invalid selection.${N}" ;;
    esac
}

# ==========================================================
# [4] AUTO BACKUP SCHEDULE (DEFAULT: 6 HOURS + INSTANT CHECK)
# ==========================================================
install_self_for_cron() {
    local self_path
    self_path="$(readlink -f "$0" 2>/dev/null || echo "$0")"
    if [[ -f "$self_path" && "$self_path" != /dev/fd/* && "$self_path" != /proc/* ]]; then
        cp -f "$self_path" "$INSTALL_BIN"
        chmod +x "$INSTALL_BIN"
        [[ -s "$INSTALL_BIN" ]] && return 0
    fi
    # When executed via bash <(curl ...), $0 is a consumed pipe (/dev/fd/63) -> download fresh copy
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --max-time 25 "$SCRIPT_RAW_URL" -o "${INSTALL_BIN}.tmp" 2>/dev/null && [[ -s "${INSTALL_BIN}.tmp" ]] && mv -f "${INSTALL_BIN}.tmp" "$INSTALL_BIN" && chmod +x "$INSTALL_BIN" && return 0
        rm -f "${INSTALL_BIN}.tmp"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "${INSTALL_BIN}.tmp" --timeout=25 "$SCRIPT_RAW_URL" 2>/dev/null && [[ -s "${INSTALL_BIN}.tmp" ]] && mv -f "${INSTALL_BIN}.tmp" "$INSTALL_BIN" && chmod +x "$INSTALL_BIN" && return 0
        rm -f "${INSTALL_BIN}.tmp"
    fi
    [[ -s "$INSTALL_BIN" ]] && return 0
    echo -e " ${R}✕ Could not save ${INSTALL_BIN}! Check internet access or run from a saved file.${N}"
    return 1
}

parse_custom_interval() {
    local raw="$1"
    raw=$(printf '%s' "$raw" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
    [[ -z "$raw" ]] && return 1
    local low="${raw,,}"

    # Minutes shorthand: 1m, 2m, 5m, 10min, 2 minute, 15 minutes
    if [[ "$low" =~ ^([0-9]+)[[:space:]]*(m|min|mins|minute|minutes)$ ]]; then
        local n=$((10#${BASH_REMATCH[1]}))
        if ((n == 1)); then
            AUTO_CRON_EXPR="* * * * *"
            AUTO_CRON_LABEL="1m"
            return 0
        elif ((n >= 2 && n <= 59)); then
            AUTO_CRON_EXPR="*/${n} * * * *"
            AUTO_CRON_LABEL="${n}m"
            return 0
        elif ((n >= 60 && n % 60 == 0 && n / 60 <= 24)); then
            local hrs=$((n / 60))
            if ((hrs == 1)); then
                AUTO_CRON_EXPR="0 * * * *"
                AUTO_CRON_LABEL="1h"
            elif ((hrs == 24)); then
                AUTO_CRON_EXPR="0 0 * * *"
                AUTO_CRON_LABEL="24h"
            else
                AUTO_CRON_EXPR="0 */${hrs} * * *"
                AUTO_CRON_LABEL="${hrs}h"
            fi
            return 0
        fi
        return 1
    fi

    # Hours shorthand: 1h, 2h, 4h, 6hr, 2 hour, 12 hours
    if [[ "$low" =~ ^([0-9]+)[[:space:]]*(h|hr|hrs|hour|hours)$ ]]; then
        local n=$((10#${BASH_REMATCH[1]}))
        if ((n == 1)); then
            AUTO_CRON_EXPR="0 * * * *"
            AUTO_CRON_LABEL="1h"
            return 0
        elif ((n >= 2 && n <= 23)); then
            AUTO_CRON_EXPR="0 */${n} * * *"
            AUTO_CRON_LABEL="${n}h"
            return 0
        elif ((n == 24)); then
            AUTO_CRON_EXPR="0 0 * * *"
            AUTO_CRON_LABEL="24h"
            return 0
        fi
        return 1
    fi

    # Days shorthand: 1d, 2d, 7 day, 3 days
    if [[ "$low" =~ ^([0-9]+)[[:space:]]*(d|day|days)$ ]]; then
        local n=$((10#${BASH_REMATCH[1]}))
        if ((n == 1)); then
            AUTO_CRON_EXPR="0 0 * * *"
            AUTO_CRON_LABEL="1d"
            return 0
        elif ((n >= 2 && n <= 31)); then
            AUTO_CRON_EXPR="0 0 */${n} * *"
            AUTO_CRON_LABEL="${n}d"
            return 0
        fi
        return 1
    fi

    # Raw 5-field cron expression (e.g. */2 * * * * or 30 4 * * *)
    local f1 f2 f3 f4 f5 extra
    read -r f1 f2 f3 f4 f5 extra <<< "$raw"
    if [[ -n "$f1" && -n "$f2" && -n "$f3" && -n "$f4" && -n "$f5" && -z "$extra" ]]; then
        local re='^[0-9*,/-]+$'
        if [[ "$f1" =~ $re && "$f2" =~ $re && "$f3" =~ $re && "$f4" =~ $re && "$f5" =~ $re ]]; then
            AUTO_CRON_EXPR="${f1} ${f2} ${f3} ${f4} ${f5}"
            AUTO_CRON_LABEL="Custom"
            return 0
        fi
    fi

    return 1
}

pick_cron_interval() {
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${P}◈${N} ${W}${BOLD}SELECT AUTO-BACKUP INTERVAL${N}" "${G}Default: Every 6 Hours${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${W}Every 6 Hours  ${G}(Recommended / Default)${N}" "${D}0 */6 * * *${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${W}Every 3 Hours${N}" "${D}0 */3 * * *${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${W}Every 12 Hours${N}" "${D}0 */12 * * *${N}"
    box_split "$C" " ${V}${BOLD}[4]${N} ${W}Every 24 Hours (Daily 3 AM)${N}" "${D}0 3 * * *${N}"
    box_split "$C" " ${B}${BOLD}[5]${N} ${W}Every 1 Hour${N}" "${D}0 * * * *${N}"
    box_split "$C" " ${M}${BOLD}[6]${N} ${W}Custom Time ${G}(1m, 2m, 1h, 2h, 1d, Cron)${N}" "${D}Minute/Hour Test${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Select [1-6] or type directly ${D}(e.g. 1m, 2m, 1h, 2h │ Enter=6h)${W}: ${C}"
    read -r iv; printf "${N}"
    case "${iv:-1}" in
        1) AUTO_CRON_EXPR="0 */6 * * *";  AUTO_CRON_LABEL="6h" ;;
        2) AUTO_CRON_EXPR="0 */3 * * *";  AUTO_CRON_LABEL="3h" ;;
        3) AUTO_CRON_EXPR="0 */12 * * *"; AUTO_CRON_LABEL="12h" ;;
        4) AUTO_CRON_EXPR="0 3 * * *";    AUTO_CRON_LABEL="24h" ;;
        5) AUTO_CRON_EXPR="0 * * * *";    AUTO_CRON_LABEL="1h" ;;
        6)
            echo -e "\n ${D}  Examples: ${G}1m${D} (1 min), ${G}2m${D} (2 min), ${G}5m${D} (5 min), ${C}1h${D} (1 hour), ${C}2h${D} (2 hours), ${Y}1d${D} (1 day), or 5-field cron${N}"
            while true; do
                echo -ne " ${C}▸ ${W}Enter Custom Time ${D}[Enter = 6h]${W}: ${C}"
                read -r cexpr; printf "${N}"
                if [[ -z "$cexpr" ]]; then
                    AUTO_CRON_EXPR="0 */6 * * *"
                    AUTO_CRON_LABEL="6h"
                    break
                elif parse_custom_interval "$cexpr"; then
                    echo -e " ${G}✓ Parsed:${N} ${Y}${AUTO_CRON_LABEL}${N} ${D}→ cron (${AUTO_CRON_EXPR})${N}"
                    break
                else
                    echo -e " ${R}✕ Invalid format! Use 1m–59m (minutes), 1h–24h (hours), 1d–31d (days), or 5-field cron.${N}"
                fi
            done
            ;;
        *)
            if parse_custom_interval "$iv"; then
                echo -e " ${G}✓ Parsed:${N} ${Y}${AUTO_CRON_LABEL}${N} ${D}→ cron (${AUTO_CRON_EXPR})${N}"
            else
                echo -e " ${Y}▸ Unrecognized input — using default 6h (0 */6 * * *).${N}"
                AUTO_CRON_EXPR="0 */6 * * *"
                AUTO_CRON_LABEL="6h"
            fi
            ;;
    esac
}

write_cron_file() {
    ensure_cron_service || return 1
    save_config
    install_self_for_cron || return 1
    mkdir -p /etc/cron.d
    cat <<EOF > "$CRON_FILE"
# Managed by SPARK TECH | SKA Pterodactyl Backup & Migrate Hub
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
${AUTO_CRON_EXPR} root ${INSTALL_BIN} ${AUTO_CRON_MODE} >> ${LOG_FILE} 2>&1

EOF
    chown root:root "$CRON_FILE" 2>/dev/null || true
    chmod 644 "$CRON_FILE"
    systemctl restart cron 2>/dev/null || systemctl restart crond 2>/dev/null || service cron restart 2>/dev/null || service crond restart 2>/dev/null || true
    return 0
}

setup_auto_backup_for_mode() {
    local mode="$1"
    ensure_rclone_ready || return 1
    AUTO_CRON_MODE="$mode"
    pick_cron_interval
    write_cron_file || return 1
    echo -e "\n ${G}✓ Cron daemon active & Auto-backup enabled!${N}"
    echo -e " ${C}▸${N} ${D}Schedule :${N} ${Y}${AUTO_CRON_LABEL} (${AUTO_CRON_EXPR})${N} ${D}[${AUTO_CRON_MODE}]${N}"
    echo -e " ${C}▸${N} ${D}Runner   :${N} ${W}${INSTALL_BIN}${N} ${G}(Verified)${N}"
    run_instant_check_for_mode "$AUTO_CRON_MODE"
}

repair_cron_setup() {
    echo -e "\n ${C}▸ Checking & repairing Cron daemon + backup runner on this VPS...${N}"
    ensure_cron_service || return 1
    install_self_for_cron || return 1
    if [[ -f "$CRON_FILE" ]]; then
        chown root:root "$CRON_FILE" 2>/dev/null || true
        chmod 644 "$CRON_FILE"
        systemctl restart cron 2>/dev/null || systemctl restart crond 2>/dev/null || service cron restart 2>/dev/null || true
        echo -e "\n ${G}✓ Cron installed/running & existing job verified:${N}"
        grep -E '^[^#[:space:]]' "$CRON_FILE" | sed 's/^/   /'
    else
        echo -e "\n ${G}✓ Cron daemon is installed & running!${N}"
        echo -e " ${Y}▸ No schedule file yet — choose [1] Panel, [2] Wings, or [3] Both to enable auto-backup.${N}"
    fi
    return 0
}

run_instant_check_for_mode() {
    local mode="$1"
    echo -ne "\n ${G}▸ ${W}Run an instant Check / Test Backup right now to verify? ${D}(Y/n)${W}: ${G}"
    read -r do_test; printf "${N}"
    [[ "$do_test" =~ ^[Nn]$ ]] && return 0

    case "$mode" in
        --auto-panel)
            do_panel_backup 0
            ;;
        --auto-wings)
            do_wings_backup 0
            ;;
        --auto-all)
            echo -e "\n ${C}━━━ Check 1/2: Panel Separate File ━━━${N}"
            do_panel_backup 0 || echo -e " ${Y}▸ Panel skipped/failed, continuing to Wings...${N}"
            echo -e "\n ${C}━━━ Check 2/2: Wings Separate File ━━━${N}"
            do_wings_backup 0
            ;;
    esac
}

cron_menu() {
    show_header
    local cur_status="${D}Disabled${N}" cron_daemon_st="${R}Not Installed / Stopped${N}"
    if is_cron_running; then
        cron_daemon_st="${G}● Running${N}"
    elif is_cron_installed; then
        cron_daemon_st="${Y}○ Installed (Stopped)${N}"
    fi
    if [[ -f "$CRON_FILE" ]]; then
        if is_cron_running && [[ -s "$INSTALL_BIN" ]]; then
            cur_status="${G}● Active${N} ${D}(${AUTO_CRON_LABEL} │ ${AUTO_CRON_EXPR} │ ${AUTO_CRON_MODE})${N}"
        else
            cur_status="${R}⚠ Broken — Run [7] Repair Cron & Runner!${N}"
        fi
    fi

    echo -e " ${Y}╔${HR}╗${N}"
    box_split "$Y" "${P}◈${N} ${W}${BOLD}AUTOMATIC GOOGLE DRIVE BACKUP (CRON)${N}" "${G}Auto-Installs Cron${N}"
    echo -e " ${Y}╠${HR}╣${N}"
    box_row "$Y" " ${D}Schedule Status :${N} ${cur_status}"
    box_row "$Y" " ${D}Cron Daemon     :${N} ${cron_daemon_st}"
    box_row "$Y" " ${D}Backup Log File :${N} ${D}${LOG_FILE}${N}"
    box_divider "$Y"
    box_split "$Y" " ${G}${BOLD}[1]${N} ${W}Enable Auto-Backup: Panel Only${N}" "${D}Installs Cron + Panel${N}"
    box_split "$Y" " ${C}${BOLD}[2]${N} ${W}Enable Auto-Backup: Wings Only${N}" "${D}Installs Cron + Wings${N}"
    box_split "$Y" " ${P}${BOLD}[3]${N} ${W}Enable Auto-Backup: Both (2 Files)${N}" "${D}Installs Cron + Both${N}"
    box_split "$Y" " ${A}${BOLD}[4]${N} ${W}Change Backup Time / Interval${N}" "${D}1m / 2m / 1h / 2h / 6h / Custom${N}"
    box_split "$Y" " ${B}${BOLD}[5]${N} ${W}View Recent Auto-Backup Logs${N}" "${D}tail -n 25${N}"
    box_split "$Y" " ${R}${BOLD}[6]${N} ${W}Disable / Remove Auto-Backup${N}" "${D}Delete Cron Job${N}"
    box_split "$Y" " ${M}${BOLD}[7]${N} ${W}Install / Repair Cron Daemon & Runner${N}" "${G}Fix Existing VPS${N}"
    box_divider "$Y"
    box_split "$Y" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${Y}╚${HR}╝${N}\n"

    echo -ne " ${Y}▸ ${W}Select Option ${D}(0-7)${W}: ${C}"
    read -r ch; printf "${N}"

    case "$ch" in
        1) setup_auto_backup_for_mode "--auto-panel" ;;
        2) setup_auto_backup_for_mode "--auto-wings" ;;
        3) setup_auto_backup_for_mode "--auto-all" ;;
        4)
            ensure_rclone_ready || return 1
            pick_cron_interval
            write_cron_file && echo -e "\n ${G}✓ Auto-backup interval updated to: ${Y}${AUTO_CRON_LABEL} (${AUTO_CRON_EXPR})${N} ${D}[${AUTO_CRON_MODE}]${N}"
            ;;
        5)
            echo ""
            if [[ -f "$LOG_FILE" ]]; then
                tail -n 25 "$LOG_FILE" | sed 's/^/  /'
            else
                echo -e " ${D}  No auto-backup logs yet.${N}"
            fi
            ;;
        6)
            rm -f "$CRON_FILE"
            echo -e "\n ${G}✓ Auto-backup cron job removed.${N}"
            ;;
        7)
            repair_cron_setup
            ;;
    esac
}

# ==========================================================
# [5] RCLONE & DRIVE FOLDER SETTINGS MENU
# ==========================================================
config_menu() {
    while true; do
        show_header
        local layout_tag="Main Folder → Subfolders"
        [[ "$FOLDER_LAYOUT" == "direct" ]] && layout_tag="Direct Separate Folders"

        echo -e " ${A}╔${HR}╗${N}"
        box_split "$A" "${P}◈${N} ${W}${BOLD}RCLONE & DRIVE FOLDER SETTINGS${N}" "${D}${CONF_FILE}${N}"
        echo -e " ${A}╠${HR}╣${N}"
        box_split "$A" " ${G}${BOLD}[1]${N} ${W}Setup / Add / Switch Google Drive${N}" "${C}${RCLONE_REMOTE:-Not Set}${N}"
        box_split "$A" " ${Y}${BOLD}[2]${N} ${W}Folder Structure Wizard (Nested/Direct)${N}" "${D}${layout_tag}${N}"
        box_split "$A" " ${C}${BOLD}[3]${N} ${W}Rename Main Folder${N}" "${W}${DRIVE_BASE:-(None - Direct)}${N}"
        box_split "$A" " ${M}${BOLD}[4]${N} ${W}Rename Panel Folder${N}" "${W}${PANEL_FOLDER}${N}"
        box_split "$A" " ${V}${BOLD}[5]${N} ${W}Rename Wings Folder / Node Tag${N}" "${W}${WINGS_FOLDER} (Sub:${USE_NODE_SUBFOLDER})${N}"
        box_split "$A" " ${B}${BOLD}[6]${N} ${W}Test Google Drive Connection${N}" "${D}rclone lsd${N}"
        box_divider "$A"
        box_row "$A" " ${D}Panel Drive Path :${N} ${C}$(remote_panel_path)/${N}"
        box_row "$A" " ${D}Wings Drive Path :${N} ${C}$(remote_wings_path)/${N}"
        box_divider "$A"
        box_split "$A" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Saved Automatically${N}"
        echo -e " ${A}╚${HR}╝${N}\n"

        echo -ne " ${A}▸ ${W}Select Setting ${D}(0-6)${W}: ${C}"
        read -r ch; printf "${N}"

        case "$ch" in
            1)
                setup_rclone_wizard
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            2)
                setup_drive_folders_wizard
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            3)
                echo -ne "\n ${C}▸ ${W}Main Drive Folder ${D}(Leave blank for Direct Root │ Current: ${DRIVE_BASE:-None})${W}: ${C}"
                read -r v; printf "${N}"
                v=$(sanitize_folder "$v")
                if [[ -z "$v" ]]; then
                    FOLDER_LAYOUT="direct"
                    DRIVE_BASE=""
                else
                    FOLDER_LAYOUT="nested"
                    DRIVE_BASE="$v"
                fi
                FOLDERS_CONFIGURED="1"
                save_config
                echo -e " ${G}✓ Saved! Panel: $(remote_panel_path) │ Wings: $(remote_wings_path)${N}"
                sleep 0.9
                ;;
            4)
                echo -ne "\n ${C}▸ ${W}Panel Folder Name ${D}[Current: ${PANEL_FOLDER}]${W}: ${C}"
                read -r v; printf "${N}"
                v=$(sanitize_folder "$v")
                [[ -n "$v" ]] && PANEL_FOLDER="$v" && FOLDERS_CONFIGURED="1" && save_config && echo -e " ${G}✓ Saved: $(remote_panel_path)${N}"
                sleep 0.8
                ;;
            5)
                echo -ne "\n ${C}▸ ${W}Wings Folder Name ${D}[Current: ${WINGS_FOLDER}]${W}: ${C}"
                read -r v; printf "${N}"
                v=$(sanitize_folder "$v")
                [[ -n "$v" ]] && WINGS_FOLDER="$v"
                echo -ne " ${C}▸ ${W}Put backups inside a Node subfolder under '${WINGS_FOLDER}'? ${D}(y/N │ Current: ${USE_NODE_SUBFOLDER})${W}: ${C}"
                read -r sn; printf "${N}"
                if [[ "$sn" =~ ^[Yy]$ ]]; then
                    USE_NODE_SUBFOLDER="yes"
                    echo -ne " ${C}▸ ${W}Node Subfolder Name ${D}[Current: ${NODE_TAG}]${W}: ${C}"
                    read -r nt; printf "${N}"
                    nt=$(sanitize_folder "$nt")
                    [[ -n "$nt" ]] && NODE_TAG="$nt"
                elif [[ "$sn" =~ ^[Nn]$ ]]; then
                    USE_NODE_SUBFOLDER="no"
                fi
                FOLDERS_CONFIGURED="1"
                save_config
                echo -e " ${G}✓ Saved: $(remote_wings_path)${N}"
                sleep 0.8
                ;;
            6)
                echo ""
                if ! command -v rclone >/dev/null 2>&1 || [[ -z "$RCLONE_REMOTE" ]]; then
                    echo -e " ${Y}▸ Setup Google Drive in option [1] first.${N}"
                else
                    run_step 1 1 "Testing Google Drive (${RCLONE_REMOTE}:)" rclone lsd "${RCLONE_REMOTE}:" && \
                        echo -e "\n ${G}✓ Connection to Google Drive works perfectly!${N}"
                fi
                echo ""
                read -rp " Press Enter to continue..."
                ;;
            0|"") return 0 ;;
            *) echo -e "\n ${R}✕ Invalid selection.${N}"; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# [6] REMOVE / UNINSTALL BACKUP & RCLONE FROM THIS VPS
# ==========================================================
uninstall_menu() {
    show_header
    echo -e " ${R}╔${HR}╗${N}"
    box_split "$R" "${P}◈${N} ${W}${BOLD}REMOVE BACKUP & RCLONE FROM THIS VPS${N}" "${R}Cleanup Tool${N}"
    echo -e " ${R}╠${HR}╣${N}"
    box_row "$R" " ${D}Does NOT touch Pterodactyl Panel, Wings, or your Google Drive files.${N}"
    box_divider "$R"
    box_split "$R" " ${Y}${BOLD}[1]${N} ${W}Remove Auto-Backup Cron, Config & Logs Only${N}" "${D}Keep rclone${N}"
    box_split "$R" " ${A}${BOLD}[2]${N} ${W}Delete a Specific Rclone Remote${N}" "${D}Remove 1 Drive${N}"
    box_split "$R" " ${R}${BOLD}[3]${N} ${W}Full Remove: Backup System + Rclone + Configs${N}" "${R}Complete Wipe${N}"
    box_divider "$R"
    box_split "$R" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Cancel${N}"
    echo -e " ${R}╚${HR}╝${N}\n"

    echo -ne " ${R}▸ ${W}Select Cleanup Option ${D}(0-3)${W}: ${C}"
    read -r ch; printf "${N}"

    case "$ch" in
        1)
            echo -ne "\n ${Y}▸ ${W}Remove auto-backup cron, config & installed script from this VPS? ${D}(y/N)${W}: ${R}"
            read -r ok; printf "${N}\n"
            [[ ! "$ok" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }
            _rm_backup() {
                rm -f "$CRON_FILE" "$CONF_FILE" "$STATE_FILE" "$LOG_FILE" "$INSTALL_BIN"
                systemctl reload cron 2>/dev/null || systemctl reload crond 2>/dev/null || true
            }
            run_step 1 1 "Removing backup cron, config & script" _rm_backup
            RCLONE_REMOTE=""
            FOLDERS_CONFIGURED="0"
            echo -e "\n ${G}✓ Backup automation removed from this VPS (rclone kept intact).${N}"
            ;;
        2)
            if ! command -v rclone >/dev/null 2>&1; then
                echo -e "\n ${D}○ rclone is not installed on this VPS.${N}"
                return 0
            fi
            local remotes=() r
            while IFS= read -r r; do
                [[ -n "$r" ]] && remotes+=("${r%:}")
            done < <(rclone listremotes 2>/dev/null || true)
            if ((${#remotes[@]} == 0)); then
                echo -e "\n ${D}○ No rclone remotes found.${N}"
                return 0
            fi
            echo -e "\n ${C}Configured remotes:${N} ${W}${remotes[*]}${N}"
            echo -ne " ${R}▸ ${W}Enter remote name to delete: ${C}"
            read -r del_rem; printf "${N}"
            del_rem=$(sanitize_remote_name "$del_rem")
            if [[ -n "$del_rem" ]]; then
                rclone config delete "$del_rem" && echo -e "\n ${G}✓ Deleted remote '${del_rem}:'${N}"
                [[ "$RCLONE_REMOTE" == "$del_rem" ]] && RCLONE_REMOTE="" && [[ -f "$CONF_FILE" ]] && save_config
            fi
            ;;
        3)
            echo -ne "\n ${R}▸ ${W}COMPLETELY remove Backup Cron + Script + Rclone + Rclone configs from this VPS? ${D}(y/N)${W}: ${R}"
            read -r ok; printf "${N}\n"
            [[ ! "$ok" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

            _full_wipe() {
                pkill -9 rclone 2>/dev/null || true
                rm -f "$CRON_FILE" "$CONF_FILE" "$STATE_FILE" "$LOG_FILE" "$INSTALL_BIN"
                rm -rf /root/.config/rclone "${HOME}/.config/rclone" /usr/bin/rclone /usr/local/bin/rclone /usr/local/share/man/man1/rclone.1
                if command -v apt-get >/dev/null 2>&1; then
                    DEBIAN_FRONTEND=noninteractive apt-get purge -y -qq rclone >/dev/null 2>&1 || true
                elif command -v dnf >/dev/null 2>&1; then
                    dnf remove -y -q rclone >/dev/null 2>&1 || true
                fi
                systemctl reload cron 2>/dev/null || systemctl reload crond 2>/dev/null || true
            }
            run_step 1 1 "Removing backup system & purging rclone" _full_wipe
            echo -e "\n ${G}✓ Backup automation & Rclone completely removed from this VPS!${N}\n"
            exit 0
            ;;
        0|"") return 0 ;;
        *) echo -e "\n ${R}✕ Invalid selection.${N}" ;;
    esac
}

# ==========================================================
# [7] BACKUP STATUS & NEXT BACKUP COUNTDOWN (PANEL / WINGS / BOTH)
# ==========================================================
calc_cron_next_run() {
    local expr="$1"
    NEXT_RUN_FMT="N/A"
    NEXT_RUN_REM="Unknown"

    local out=""
    if command -v python3 >/dev/null 2>&1; then
        out=$(CRON_EXPR="$expr" python3 - <<'PYEOF' 2>/dev/null || true
import os, datetime

expr = os.environ.get("CRON_EXPR", "").strip()
parts = expr.split()
if len(parts) != 5:
    raise SystemExit(1)

def parse_field(field, lo, hi, is_dow=False):
    vals = set()
    for part in field.split(","):
        part = part.strip()
        if not part:
            continue
        step = 1
        if "/" in part:
            base, step_s = part.split("/", 1)
            step = max(1, int(step_s))
        else:
            base = part
        if base == "*":
            a, b = lo, hi
        elif "-" in base:
            a_s, b_s = base.split("-", 1)
            a, b = int(a_s), int(b_s)
        else:
            a = int(base)
            b = hi if "/" in part else a
        for v in range(a, b + 1, step):
            if is_dow and v == 7:
                vals.add(0)
            elif lo <= v <= hi:
                vals.add(v)
    return vals

mins = parse_field(parts[0], 0, 59)
hrs  = parse_field(parts[1], 0, 23)
doms = parse_field(parts[2], 1, 31)
mons = parse_field(parts[3], 1, 12)
dows = parse_field(parts[4], 0, 7, is_dow=True)
dom_wild = (parts[2].strip() == "*")
dow_wild = (parts[4].strip() == "*")

now = datetime.datetime.now()
cand = (now + datetime.timedelta(minutes=1)).replace(second=0, microsecond=0)
limit = cand + datetime.timedelta(days=366)

while cand <= limit:
    if cand.month not in mons:
        y = cand.year + (1 if cand.month == 12 else 0)
        m = 1 if cand.month == 12 else cand.month + 1
        cand = cand.replace(year=y, month=m, day=1, hour=0, minute=0)
        continue
    # Python weekday(): Mon=0..Sun=6 -> cron DOW: Sun=0, Mon=1..Sat=6
    cron_dow = (cand.weekday() + 1) % 7
    dom_ok = cand.day in doms
    dow_ok = cron_dow in dows
    if dom_wild and dow_wild:
        day_ok = True
    elif dom_wild:
        day_ok = dow_ok
    elif dow_wild:
        day_ok = dom_ok
    else:
        day_ok = dom_ok or dow_ok
    if not day_ok:
        cand = (cand + datetime.timedelta(days=1)).replace(hour=0, minute=0)
        continue
    if cand.hour not in hrs:
        cand = (cand + datetime.timedelta(hours=1)).replace(minute=0)
        continue
    if cand.minute not in mins:
        cand = cand + datetime.timedelta(minutes=1)
        continue
    diff = max(0, int((cand - now).total_seconds()))
    d, rem = divmod(diff, 86400)
    h, rem = divmod(rem, 3600)
    m, s   = divmod(rem, 60)
    if d > 0:
        rem_str = f"{d}d {h}h {m}m {s}s"
    elif h > 0:
        rem_str = f"{h}h {m}m {s}s"
    else:
        rem_str = f"{m}m {s}s"
    print(f"{cand.strftime('%Y-%m-%d %H:%M:%S')}|{rem_str}")
    raise SystemExit(0)
PYEOF
        )
    fi

    # Pure bash fallback if python3 is unavailable
    if [[ -z "$out" ]]; then
        local now_ep cur_h cur_m cur_s target_ep diff_s
        now_ep=$(date +%s)
        cur_h=$((10#$(date +%H)))
        cur_m=$((10#$(date +%M)))
        cur_s=$((10#$(date +%S)))
        if [[ "$expr" =~ ^\*[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*$ ]]; then
            local add_s=$(( 60 - cur_s ))
            ((add_s <= 0)) && add_s=60
            target_ep=$((now_ep + add_s))
        elif [[ "$expr" =~ ^\*/([0-9]+)[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*$ ]]; then
            local mstep="${BASH_REMATCH[1]}"
            local next_m=$(( ((cur_m / mstep) + 1) * mstep ))
            local add_s=$(( (next_m - cur_m) * 60 - cur_s ))
            ((add_s <= 0)) && add_s=$((mstep * 60))
            target_ep=$((now_ep + add_s))
        elif [[ "$expr" =~ ^0[[:space:]]+\*/([0-9]+)[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*$ ]]; then
            local step="${BASH_REMATCH[1]}"
            local next_h=$(( ((cur_h / step) + 1) * step ))
            local add_s=$(( (next_h - cur_h) * 3600 - cur_m * 60 - cur_s ))
            target_ep=$((now_ep + add_s))
        elif [[ "$expr" =~ ^0[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*$ ]]; then
            local add_s=$(( 3600 - cur_m * 60 - cur_s ))
            target_ep=$((now_ep + add_s))
        elif [[ "$expr" =~ ^0[[:space:]]+([0-9]+)[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*$ ]]; then
            local tg_h="${BASH_REMATCH[1]}"
            local add_s=$(( (tg_h - cur_h) * 3600 - cur_m * 60 - cur_s ))
            ((add_s <= 0)) && add_s=$((add_s + 86400))
            target_ep=$((now_ep + add_s))
        else
            return 1
        fi
        diff_s=$((target_ep - now_ep))
        ((diff_s < 0)) && diff_s=0
        local d=$((diff_s / 86400)) h=$(( (diff_s % 86400) / 3600 )) m=$(( (diff_s % 3600) / 60 )) s=$((diff_s % 60))
        local rem_s
        if ((d > 0)); then rem_s="${d}d ${h}h ${m}m ${s}s"
        elif ((h > 0)); then rem_s="${h}h ${m}m ${s}s"
        else rem_s="${m}m ${s}s"; fi
        out="$(date -d "@${target_ep}" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo 'Scheduled')|${rem_s}"
    fi

    if [[ "$out" == *"|"* ]]; then
        NEXT_RUN_FMT="${out%%|*}"
        NEXT_RUN_REM="${out#*|}"
        return 0
    fi
    return 1
}

read_active_cron_info() {
    ACTIVE_CRON_OK=0
    ACTIVE_CRON_EXPR=""
    ACTIVE_CRON_MODE=""
    if [[ -f "$CRON_FILE" ]]; then
        local cline
        cline=$(grep -E '^[^#[:space:]]' "$CRON_FILE" 2>/dev/null | grep -E -- '--auto-(panel|wings|all)' | head -n 1 || true)
        if [[ -n "$cline" ]]; then
            ACTIVE_CRON_EXPR=$(awk '{print $1" "$2" "$3" "$4" "$5}' <<< "$cline")
            ACTIVE_CRON_MODE=$(grep -oE -- '--auto-(panel|wings|all)' <<< "$cline" | head -n 1)
            ACTIVE_CRON_OK=1
        fi
    fi
}

get_last_backup_ts() {
    local target="$1"
    local LAST_PANEL_BACKUP="" LAST_WINGS_BACKUP=""
    if [[ -f "$STATE_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$STATE_FILE" 2>/dev/null || true
    fi
    if [[ "$target" == "panel" ]]; then
        if [[ -n "$LAST_PANEL_BACKUP" ]]; then
            printf '%s' "$LAST_PANEL_BACKUP"
        elif [[ -f "$LOG_FILE" ]]; then
            grep -E 'Panel backup SUCCESS' "$LOG_FILE" 2>/dev/null | tail -n 1 | sed -n 's/^\[\([^]]*\)\].*/\1/p'
        fi
    else
        if [[ -n "$LAST_WINGS_BACKUP" ]]; then
            printf '%s' "$LAST_WINGS_BACKUP"
        elif [[ -f "$LOG_FILE" ]]; then
            grep -E 'Wings backup SUCCESS' "$LOG_FILE" 2>/dev/null | tail -n 1 | sed -n 's/^\[\([^]]*\)\].*/\1/p'
        fi
    fi
}

show_target_backup_status() {
    local target="$1" # panel | wings | both
    read_active_cron_info

    local title="" col="$C" scheduled=0 mode_lbl="Disabled"
    case "$ACTIVE_CRON_MODE" in
        --auto-panel) mode_lbl="Panel Only" ;;
        --auto-wings) mode_lbl="Wings Only" ;;
        --auto-all)   mode_lbl="Both (Panel + Wings)" ;;
    esac

    case "$target" in
        panel)
            title="PANEL ONLY — BACKUP STATUS & COUNTDOWN"
            col="$G"
            [[ "$ACTIVE_CRON_OK" == "1" && ( "$ACTIVE_CRON_MODE" == "--auto-panel" || "$ACTIVE_CRON_MODE" == "--auto-all" ) ]] && scheduled=1
            ;;
        wings)
            title="WINGS ONLY — BACKUP STATUS & COUNTDOWN"
            col="$C"
            [[ "$ACTIVE_CRON_OK" == "1" && ( "$ACTIVE_CRON_MODE" == "--auto-wings" || "$ACTIVE_CRON_MODE" == "--auto-all" ) ]] && scheduled=1
            ;;
        both)
            title="BOTH (PANEL + WINGS) — BACKUP STATUS & COUNTDOWN"
            col="$P"
            [[ "$ACTIVE_CRON_OK" == "1" && "$ACTIVE_CRON_MODE" == "--auto-all" ]] && scheduled=1
            ;;
    esac

    local last_p last_w now_str
    last_p=$(get_last_backup_ts "panel"); [[ -z "$last_p" ]] && last_p="No backup recorded yet"
    last_w=$(get_last_backup_ts "wings"); [[ -z "$last_w" ]] && last_w="No backup recorded yet"
    now_str=$(date '+%Y-%m-%d %H:%M:%S %Z')

    echo ""
    echo -e " ${col}╔${HR}╗${N}"
    box_center "$col" "${col}${BOLD}${title}${N}"
    echo -e " ${col}╠${HR}╣${N}"
    box_row "$col" " ${D}Current Time   :${N} ${W}${now_str}${N}"

    if ((scheduled == 1)); then
        calc_cron_next_run "$ACTIVE_CRON_EXPR" || true
        if is_cron_running && [[ -s "$INSTALL_BIN" ]]; then
            box_row "$col" " ${D}Auto-Backup    :${N} ${G}${BOLD}● ACTIVE${N} ${D}(${mode_lbl})${N}"
            box_row "$col" " ${D}Cron Daemon    :${N} ${G}● Running${N} ${D}│ Runner: OK${N}"
        else
            box_row "$col" " ${D}Auto-Backup    :${N} ${R}${BOLD}⚠ SCHEDULED BUT CRON/RUNNER BROKEN!${N}"
            box_row "$col" " ${D}Fix Now        :${N} ${Y}Go to Main Menu [4] → [7] Repair Cron Daemon${N}"
        fi
        box_row "$col" " ${D}Cron Schedule  :${N} ${Y}${AUTO_CRON_LABEL}${N} ${D}(${ACTIVE_CRON_EXPR})${N}"
        box_divider "$col"
        box_row "$col" " ${D}Next Backup At :${N} ${C}${BOLD}${NEXT_RUN_FMT}${N}"
        box_row "$col" " ${D}Time Remaining :${N} ${G}${BOLD}${NEXT_RUN_REM} left${N}"
    else
        box_row "$col" " ${D}Auto-Backup    :${N} ${R}${BOLD}○ NOT SCHEDULED FOR THIS TARGET${N}"
        if [[ "$ACTIVE_CRON_OK" == "1" ]]; then
            calc_cron_next_run "$ACTIVE_CRON_EXPR" || true
            box_row "$col" " ${D}Active Job     :${N} ${Y}${mode_lbl}${N} ${D}(${ACTIVE_CRON_EXPR} │ Next in ${NEXT_RUN_REM})${N}"
        else
            box_row "$col" " ${D}Hint           :${N} ${Y}Enable Auto-Backup from Main Menu [4] first.${N}"
        fi
    fi

    box_divider "$col"
    if [[ "$target" == "panel" || "$target" == "both" ]]; then
        box_row "$col" " ${D}Last Panel Bak :${N} ${W}${last_p}${N}"
        box_row "$col" " ${D}Panel Drive    :${N} ${C}$(remote_panel_path)/${N}"
    fi
    if [[ "$target" == "wings" || "$target" == "both" ]]; then
        box_row "$col" " ${D}Last Wings Bak :${N} ${W}${last_w}${N}"
        box_row "$col" " ${D}Wings Drive    :${N} ${C}$(remote_wings_path)/${N}"
    fi
    echo -e " ${col}╚${HR}╝${N}"
}

status_menu() {
    while true; do
        show_header
        read_active_cron_info
        local quick_rem="${D}Auto-Backup OFF${N}"
        if [[ "$ACTIVE_CRON_OK" == "1" ]]; then
            calc_cron_next_run "$ACTIVE_CRON_EXPR" && quick_rem="${G}Next in ${NEXT_RUN_REM}${N}"
        fi

        echo -e " ${B}╔${HR}╗${N}"
        box_split "$B" "${P}◈${N} ${W}${BOLD}BACKUP STATUS & NEXT RUN COUNTDOWN${N}" "${quick_rem}"
        echo -e " ${B}╠${HR}╣${N}"
        box_split "$B" " ${G}${BOLD}[1]${N} ${W}Only Panel — Check Next Backup Timer${N}" "${D}Panel Status${N}"
        box_split "$B" " ${C}${BOLD}[2]${N} ${W}Only Wings — Check Next Backup Timer${N}" "${D}Wings Status${N}"
        box_split "$B" " ${P}${BOLD}[3]${N} ${W}Both (Panel + Wings) — Full Timer${N}" "${D}Combined Status${N}"
        box_divider "$B"
        box_split "$B" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
        echo -e " ${B}╚${HR}╝${N}\n"

        echo -ne " ${B}▸ ${W}Select Status View ${D}(0-3)${W}: ${C}"
        read -r st_ch; printf "${N}"

        case "$st_ch" in
            1) show_target_backup_status "panel"; echo ""; read -rp " Press Enter to refresh / return..." ;;
            2) show_target_backup_status "wings"; echo ""; read -rp " Press Enter to refresh / return..." ;;
            3) show_target_backup_status "both";  echo ""; read -rp " Press Enter to refresh / return..." ;;
            0|"") return 0 ;;
            *) echo -e "\n ${R}✕ Invalid selection.${N}"; sleep 0.7 ;;
        esac
    done
}

# ==========================================================
# CLI ENTRYPOINT (NON-INTERACTIVE CRON FLAGS + INTERACTIVE UI)
# ==========================================================
check_root
load_config

case "${1:-}" in
    --fix-cron)
        repair_cron_setup
        exit $?
        ;;
    --auto-panel|--auto-wings|--auto-all)
        if command -v flock >/dev/null 2>&1; then
            exec 9>"$LOCK_FILE"
            if ! flock -n 9; then
                echo "[$(date '+%F %T')] Previous backup still running — skipping overlapping cron tick." >> "$LOG_FILE"
                exit 0
            fi
        fi
        case "$1" in
            --auto-panel) do_panel_backup 1; exit $? ;;
            --auto-wings) do_wings_backup 1; exit $? ;;
            --auto-all)   do_panel_backup 1 || true; do_wings_backup 1; exit $? ;;
        esac
        ;;
esac

# Show Main Menu directly — Rclone setup triggers cleanly on-demand when needed!
while true; do
    show_header
    show_main_menu

    echo -e " ${C}╔═[${P}${BOLD}PTERO MIGRATE${N}${C}]═[${D}SELECT 0-7${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1) panel_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        2) wings_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        3) both_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        4) cron_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        5) config_menu ;;
        6) uninstall_menu; echo ""; read -rp " Press Enter to return to menu..." ;;
        7) status_menu ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}PTERO MIGRATE HUB ${P}│${A} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-7.${N}"
            sleep 0.8
            ;;
    esac
done
