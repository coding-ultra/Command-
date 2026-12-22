#!/usr/bin/env bash
# ==============================================================================
#  COCKPIT + KVM VIRTUALIZATION CONTROL CENTER (Ubuntu • Debian)
#  Control Center & Neon Cyber UI : SPARK TECH | SKA
# ==============================================================================

TMP_LOG="/tmp/.spark_cockpit_$$.log"

cleanup() {
    printf "\e[?25h\e[0m"
    rm -f "$TMP_LOG"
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
SYS_KVM=0
COCKPIT_PORT="9090"
COCKPIT_DOMAIN=""
DEPLOY_DOMAIN=""
COCKPIT_FILES_LOCAL="/usr/local/share/cockpit/files"
BOX_W=68
INNER_W=66
HR=""
THIN=""

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

sanitize_domain() {
    local d
    d=$(ascii_clean "$1")
    d="${d#http://}"
    d="${d#https://}"
    d="${d%%/*}"
    d="${d%%:*}"
    d="${d// /}"
    printf '%s' "$d"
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

# ==========================================================
# SYSTEM & SERVICE DETECTION
# ==========================================================
svc_active() {
    systemctl is-active --quiet "$1" 2>/dev/null
}

svc_badge() {
    if svc_active "$1"; then
        printf '%s' "${G}● RUNNING${N}"
    else
        printf '%s' "${R}○ STOPPED${N}"
    fi
}

svc_enabled_badge() {
    if systemctl is-enabled --quiet "$1" 2>/dev/null; then
        printf '%s' "${G}enabled${N}"
    else
        printf '%s' "${D}disabled${N}"
    fi
}

pkg_installed() {
    dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q "install ok installed"
}

cockpit_files_source() {
    if pkg_installed cockpit-files; then
        printf 'apt'
    elif [[ -f "${COCKPIT_FILES_LOCAL}/manifest.json" ]]; then
        printf 'github'
    elif [[ -f "/usr/share/cockpit/files/manifest.json" ]]; then
        printf 'system'
    else
        printf 'none'
    fi
}

cockpit_files_installed() {
    [[ "$(cockpit_files_source)" != "none" ]]
}

detect_port() {
    local p=""
    if [[ -f /etc/systemd/system/cockpit.socket.d/listen.conf ]]; then
        p=$(awk -F= '/^ListenStream=[0-9]+/ {val=$2} END {print val}' /etc/systemd/system/cockpit.socket.d/listen.conf 2>/dev/null | tr -cd '0-9')
    fi
    if [[ -z "$p" ]] && command -v ss >/dev/null 2>&1; then
        p=$(ss -lntp 2>/dev/null | awk '/cockpit/ {split($4,a,":"); print a[length(a)]; exit}' | tr -cd '0-9')
    fi
    [[ "$p" =~ ^[0-9]+$ ]] && printf '%s' "$p" || printf '9090'
}

detect_domain() {
    local dom=""
    if [[ -f /etc/cockpit/cockpit.conf ]]; then
        dom=$(awk -F= '/^[[:space:]]*Origins[[:space:]]*=/ {print $2; exit}' /etc/cockpit/cockpit.conf 2>/dev/null \
            | tr ' ' '\n' | grep -E '^https://' | grep -vE '^https://([0-9]{1,3}\.){3}[0-9]{1,3}' | head -n 1 \
            | sed -E 's|^https?://||; s|/.*||; s|:.*||')
    fi
    printf '%s' "$(ascii_clean "$dom")"
}

port_in_use() {
    local port="$1"
    if command -v ss >/dev/null 2>&1; then
        ss -tuln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)"
    else
        return 1
    fi
}

count_vms_running() {
    if command -v virsh >/dev/null 2>&1; then
        virsh list --state-running --name 2>/dev/null | grep -c '[^[:space:]]' || true
    else
        echo "0"
    fi
}

count_vms_all() {
    if command -v virsh >/dev/null 2>&1; then
        virsh list --all --name 2>/dev/null | grep -c '[^[:space:]]' || true
    else
        echo "0"
    fi
}

get_sys_info() {
    COCKPIT_PORT=$(detect_port)
    COCKPIT_DOMAIN=$(detect_domain)
    [[ -e /dev/kvm ]] && SYS_KVM=1 || SYS_KVM=0

    if [[ -z "$SYS_IP" ]]; then
        if command -v curl >/dev/null 2>&1; then
            SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null)
        fi
        if [[ -z "$SYS_IP" ]] && command -v ip >/dev/null 2>&1; then
            SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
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
            tail -n 10 "$TMP_LOG" | sed "s/^/   /"
        fi
        return "$rc"
    fi
}

# ==========================================================
# HEADER & MENU
# ==========================================================
show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local ck_stat lv_stat files_stat kvm_stat vm_run vm_all dom_disp
    ck_stat=$(svc_badge cockpit.socket)
    lv_stat=$(svc_badge libvirtd)
    vm_run=$(count_vms_running)
    vm_all=$(count_vms_all)

    if cockpit_files_installed; then
        files_stat="${G}Installed${N}"
    else
        files_stat="${D}Not Installed${N}"
    fi
    ((SYS_KVM == 1)) && kvm_stat="${G}KVM:ON${N}" || kvm_stat="${R}KVM:OFF${N}"
    [[ -n "$COCKPIT_DOMAIN" ]] && dom_disp="${C}${COCKPIT_DOMAIN}${N}" || dom_disp="${D}Not Set${N}"

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 46)); then
        box_center "$M" "${C}${BOLD}█▀▀ █▀█ █▀▀ █▄▀ █▀█ ▀█▀ ▀█▀   ▄   █▄▀ █ █ █▄ ▄█${N}"
        box_center "$M" "${V}${BOLD}█   █ █ █   █▀▄ █▀▀  █   █   ▀█▀  █▀▄ ▀▄▀ █ ▀ █${N}"
        box_center "$M" "${B}${BOLD}▀▀▀ ▀▀▀ ▀▀▀ ▀ ▀ ▀   ▀▀▀  ▀    ▀   ▀ ▀  ▀  ▀   ▀${N}"
    else
        box_center "$M" "${C}${BOLD}COCKPIT + KVM${N} ${D}│${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_split "$M" " ${D}Cockpit :${N} ${ck_stat}" "${D}Port :${N} ${C}${COCKPIT_PORT}${N} ${D}│${N} ${kvm_stat}"
    box_split "$M" " ${D}Libvirt :${N} ${lv_stat}" "${D}VMs  :${N} ${G}${vm_run}${N}${D}/${Y}${vm_all}${N} ${D}│${N} ${D}Files:${N} ${files_stat}"
    box_split "$M" " ${D}Domain  :${N} ${dom_disp}" "${D}IP   :${N} ${C}${SYS_IP}${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    local dom_hint
    [[ -n "$COCKPIT_DOMAIN" ]] && dom_hint="${C}${COCKPIT_DOMAIN}${N}" || dom_hint="${D}Cloudflare Tunnel / Proxy${N}"

    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}COCKPIT + KVM CONTROL PANEL${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Install Full Stack${N}" "${D}Domain + Cockpit + KVM + Files${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${C}▸${N} ${W}Install Component${N}" "${D}Pick Cockpit / KVM / Files${N}"
    box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Change Cockpit Port${N}" "${D}Current Port: ${COCKPIT_PORT}${N}"
    box_split "$C" " ${M}${BOLD}[4]${N} ${M}▸${N} ${W}Set / Change Domain${N}" "${dom_hint}"
    box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Service Controls${N}" "${D}Start / Stop / Restart Services${N}"
    box_split "$C" " ${V}${BOLD}[6]${N} ${V}▸${N} ${W}Full Status & VM List${N}" "${D}URLs + Packages + VMs${N}"
    box_split "$C" " ${R}${BOLD}[7]${N} ${R}▸${N} ${W}Uninstall Components${N}" "${D}Remove Single or Full Stack${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸${N} ${D}Exit Control Panel${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

# ==========================================================
# DOMAIN CONFIGURATION
# ==========================================================
_apply_domain_config() {
    local dom="$1"
    local port
    port=$(detect_port)

    mkdir -p /etc/cockpit
    if [[ -n "$dom" ]]; then
        cat <<EOF > /etc/cockpit/cockpit.conf
[WebService]
Origins = https://${dom} wss://${dom} https://${SYS_IP}:${port} wss://${SYS_IP}:${port}
ProtocolHeader = X-Forwarded-Proto
AllowUnencrypted = true
EOF
    else
        rm -f /etc/cockpit/cockpit.conf
    fi
    systemctl restart cockpit.socket 2>/dev/null || true
}

prompt_domain_before_install() {
    local current_dom raw_dom
    current_dom=$(detect_domain)
    DEPLOY_DOMAIN=""

    refresh_box_dims
    echo ""
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}DOMAIN SETUP (BEFORE INSTALL)${N}" "${D}Cloudflare Tunnel / Proxy${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" " ${D}Enter domain (e.g. cockpit.yourdomain.com) for Tunnel/Proxy.${N}"
    box_row "$C" " ${D}Leave blank & press Enter to skip (Direct IP:Port mode).${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    if [[ -n "$current_dom" ]]; then
        echo -ne " ${C}▸ ${W}Enter Domain ${D}[Current: ${current_dom} │ Enter=keep │ none=skip]${W}: ${C}"
    else
        echo -ne " ${C}▸ ${W}Enter Domain ${D}[Optional]${W}: ${C}"
    fi
    read -r raw_dom
    printf "${N}"

    if [[ -z "$raw_dom" ]]; then
        DEPLOY_DOMAIN="$current_dom"
    elif [[ "${raw_dom,,}" == "none" || "${raw_dom,,}" == "clear" ]]; then
        DEPLOY_DOMAIN=""
    else
        DEPLOY_DOMAIN=$(sanitize_domain "$raw_dom")
    fi

    if [[ -n "$DEPLOY_DOMAIN" ]]; then
        echo -e " ${G}✓ Domain ready:${N} ${C}${BOLD}https://${DEPLOY_DOMAIN}${N}"
    else
        echo -e " ${D}○ Domain skipped (Direct IP access mode).${N}"
    fi
}

configure_domain_menu() {
    show_header
    local current_dom raw_dom new_dom
    current_dom=$(detect_domain)

    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}SET / CHANGE COCKPIT DOMAIN${N}" "${D}cockpit.conf${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_row "$C" " ${D}Current Domain :${N} ${C}${current_dom:-Not Set}${N}"
    box_row "$C" " ${D}Tunnel Target  :${N} ${W}http://localhost:${COCKPIT_PORT}${N}"
    box_divider "$C"
    box_row "$C" " ${D}Type a domain (e.g. cockpit.yourdomain.com), 'clear' to remove,${N}"
    box_row "$C" " ${D}or press Enter to cancel.${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -ne " ${C}▸ ${W}Domain ${D}(or 'clear')${W}: ${C}"
    read -r raw_dom
    printf "${N}"

    [[ -z "$raw_dom" ]] && { echo -e "\n ${D}○ Cancelled.${N}"; return 0; }

    if [[ "${raw_dom,,}" == "clear" || "${raw_dom,,}" == "none" ]]; then
        echo ""
        run_step 1 1 "Clearing domain config" _apply_domain_config ""
        COCKPIT_DOMAIN=""
        echo -e "\n ${G}✓ Domain configuration removed.${N}"
        return 0
    fi

    new_dom=$(sanitize_domain "$raw_dom")
    if [[ -z "$new_dom" || "$new_dom" != *.* ]]; then
        echo -e "\n ${R}✕ Invalid domain format! Example: cockpit.yourdomain.com${N}"
        return 1
    fi

    echo ""
    run_step 1 1 "Applying domain (${new_dom})" _apply_domain_config "$new_dom" || return 1
    COCKPIT_DOMAIN="$new_dom"

    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ DOMAIN CONFIGURED SUCCESSFULLY${N}"
    echo -e " ${G}╠${HR}╣${N}"
    box_row "$G" " ${C}▸${N} ${D}Domain URL    :${N} ${C}${BOLD}https://${new_dom}${N}"
    box_row "$G" " ${C}▸${N} ${D}Tunnel Service:${N} ${W}HTTP → localhost:${COCKPIT_PORT}${N}"
    box_row "$G" " ${Y}▸${N} ${D}Point Cloudflare Tunnel Public Hostname to http://localhost:${COCKPIT_PORT}${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

# ==========================================================
# INSTALL ACTIONS
# ==========================================================
_apt_update() {
    DEBIAN_FRONTEND=noninteractive apt-get update -qq
}

_install_cockpit_pkg() {
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cockpit
    systemctl enable --now cockpit.socket
    rm -f /etc/cockpit/disallowed-users
    systemctl restart cockpit.socket
}

_install_kvm_pkg() {
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
        qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virt-manager cockpit-machines
    systemctl enable --now libvirtd
    local target_user="${SUDO_USER:-$USER}"
    if [[ -n "$target_user" ]] && id "$target_user" >/dev/null 2>&1; then
        usermod -aG libvirt,kvm "$target_user" 2>/dev/null || true
    fi
    systemctl restart cockpit.socket 2>/dev/null || true
}

_install_files_pkg() {
    # 1. Try standard APT repository
    if apt-cache show cockpit-files >/dev/null 2>&1; then
        if DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cockpit-files; then
            systemctl restart cockpit.socket 2>/dev/null || true
            return 0
        fi
    fi

    # 2. Try OS backports repository if configured
    local codename=""
    if [[ -f /etc/os-release ]]; then
        codename=$(awk -F= '/^VERSION_CODENAME=/ {gsub(/"/,"",$2); print $2}' /etc/os-release)
    fi
    if [[ -n "$codename" ]] && apt-cache policy 2>/dev/null | grep -q "${codename}-backports"; then
        if DEBIAN_FRONTEND=noninteractive apt-get install -y -qq -t "${codename}-backports" cockpit-files; then
            systemctl restart cockpit.socket 2>/dev/null || true
            return 0
        fi
    fi

    # 3. Auto GitHub Release fallback (cockpit-project/cockpit-files)
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl xz-utils tar ca-certificates || return 1

    local dl_url tmp_dir manifest dist_dir
    dl_url=$(curl -fsSL "https://api.github.com/repos/cockpit-project/cockpit-files/releases/latest" \
        | grep -Eo 'https://github\.com/cockpit-project/cockpit-files/releases/download/[^"]+/cockpit-files-[0-9.]+\.tar\.xz' \
        | head -n 1)

    if [[ -z "$dl_url" ]]; then
        echo "Failed to fetch latest cockpit-files release URL from GitHub."
        return 1
    fi

    tmp_dir=$(mktemp -d /tmp/spark_cockpit_files_XXXXXX)
    if ! curl -fsSL "$dl_url" -o "${tmp_dir}/cockpit-files.tar.xz"; then
        rm -rf "$tmp_dir"
        echo "Failed to download ${dl_url}"
        return 1
    fi

    if ! tar -xJf "${tmp_dir}/cockpit-files.tar.xz" -C "$tmp_dir"; then
        rm -rf "$tmp_dir"
        echo "Failed to extract cockpit-files archive."
        return 1
    fi

    manifest=$(find "$tmp_dir" -type f -name 'manifest.json' | head -n 1)
    if [[ -z "$manifest" ]]; then
        rm -rf "$tmp_dir"
        echo "manifest.json not found in extracted archive."
        return 1
    fi

    dist_dir=$(dirname "$manifest")
    mkdir -p "$COCKPIT_FILES_LOCAL"
    rm -rf "${COCKPIT_FILES_LOCAL:?}/"*
    cp -a "${dist_dir}/." "$COCKPIT_FILES_LOCAL/"
    rm -rf "$tmp_dir"

    systemctl restart cockpit.socket 2>/dev/null || true
    [[ -f "${COCKPIT_FILES_LOCAL}/manifest.json" ]]
}

show_access_banner() {
    COCKPIT_PORT=$(detect_port)
    COCKPIT_DOMAIN=$(detect_domain)
    refresh_box_dims
    echo ""
    echo -e " ${G}╔${HR}╗${N}"
    box_center "$G" "${G}${BOLD}✓ INSTALLATION COMPLETE${N}"
    echo -e " ${G}╠${HR}╣${N}"
    if [[ -n "$COCKPIT_DOMAIN" ]]; then
        box_row "$G" " ${C}▸${N} ${D}Domain URL  :${N} ${C}${BOLD}https://${COCKPIT_DOMAIN}${N}"
        box_row "$G" " ${C}▸${N} ${D}Tunnel Map  :${N} ${W}HTTP → localhost:${COCKPIT_PORT}${N}"
    fi
    box_row "$G" " ${C}▸${N} ${D}Direct URL  :${N} ${C}${BOLD}https://${SYS_IP}:${COCKPIT_PORT}${N}"
    box_row "$G" " ${C}▸${N} ${D}Root Login  :${N} ${G}Enabled${N} ${D}(/etc/cockpit/disallowed-users removed)${N}"
    box_row "$G" " ${Y}▸${N} ${D}Refresh your browser tab to load Virtual Machines & Files tabs.${N}"
    echo -e " ${G}╚${HR}╝${N}"
}

install_stack() {
    prompt_domain_before_install
    echo ""
    local total_steps=4
    [[ -n "$DEPLOY_DOMAIN" ]] && total_steps=5

    run_step 1 "$total_steps" "Updating APT package index" _apt_update || return 1
    run_step 2 "$total_steps" "Installing Cockpit web console" _install_cockpit_pkg || return 1
    run_step 3 "$total_steps" "Installing KVM & Libvirt stack" _install_kvm_pkg || return 1
    run_step 4 "$total_steps" "Installing cockpit-files manager" _install_files_pkg || true
    if [[ -n "$DEPLOY_DOMAIN" ]]; then
        run_step 5 "$total_steps" "Configuring domain" _apply_domain_config "$DEPLOY_DOMAIN" || true
    fi
    show_access_banner
}

install_component_menu() {
    show_header
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}INSTALL COMPONENT${N}" "${D}APT + GitHub Fallback${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${W}Cockpit Web Console${N}" "${D}Domain + cockpit + root login${N}"
    box_split "$C" " ${C}${BOLD}[2]${N} ${W}KVM + Libvirt + Machines${N}" "${D}qemu-kvm + virt-manager${N}"
    box_split "$C" " ${V}${BOLD}[3]${N} ${W}Cockpit Files Manager${N}" "${D}APT / Backports / GitHub${N}"
    box_split "$C" " ${Y}${BOLD}[4]${N} ${W}All Components (Full Stack)${N}" "${D}Recommended${N}"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -e " ${C}╔═[${M}${BOLD}INSTALL${N}${C}]═[${D}SELECT 0-4${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r ch
    printf "${N}"

    case "$ch" in
        1)
            prompt_domain_before_install
            echo ""
            local total_steps=2
            [[ -n "$DEPLOY_DOMAIN" ]] && total_steps=3
            run_step 1 "$total_steps" "Updating APT index" _apt_update || return 1
            run_step 2 "$total_steps" "Installing Cockpit" _install_cockpit_pkg || return 1
            if [[ -n "$DEPLOY_DOMAIN" ]]; then
                run_step 3 "$total_steps" "Configuring domain" _apply_domain_config "$DEPLOY_DOMAIN" || true
            fi
            show_access_banner
            ;;
        2)
            echo ""
            run_step 1 2 "Updating APT index" _apt_update || return 1
            run_step 2 2 "Installing KVM & Libvirt" _install_kvm_pkg || return 1
            echo -e "\n ${G}✓ KVM + Libvirt + cockpit-machines installed.${N}"
            ;;
        3)
            echo ""
            run_step 1 2 "Updating APT index" _apt_update || return 1
            run_step 2 2 "Installing cockpit-files" _install_files_pkg && \
                echo -e "\n ${G}✓ cockpit-files installed ($(cockpit_files_source)). Refresh Cockpit browser tab.${N}"
            ;;
        4) install_stack ;;
        0|"") return 0 ;;
        *) echo -e "\n ${R}✕ Invalid selection!${N}" ;;
    esac
}

# ==========================================================
# UNINSTALL ACTIONS
# ==========================================================
_purge_installed_pkgs() {
    local pkgs=() p
    for p in "$@"; do
        pkg_installed "$p" && pkgs+=("$p")
    done
    if ((${#pkgs[@]} > 0)); then
        DEBIAN_FRONTEND=noninteractive apt-get purge -y -qq "${pkgs[@]}"
        DEBIAN_FRONTEND=noninteractive apt-get autoremove -y -qq
    fi
}

_uninstall_cockpit_pkg() {
    systemctl disable --now cockpit.socket cockpit.service 2>/dev/null || true
    _purge_installed_pkgs cockpit
    rm -f /etc/cockpit/cockpit.conf
}

_uninstall_kvm_pkg() {
    systemctl disable --now libvirtd 2>/dev/null || true
    _purge_installed_pkgs qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virt-manager cockpit-machines
}

_uninstall_files_pkg() {
    _purge_installed_pkgs cockpit-files
    rm -rf "$COCKPIT_FILES_LOCAL"
    systemctl restart cockpit.socket 2>/dev/null || true
}

_uninstall_stack_pkg() {
    systemctl disable --now cockpit.socket cockpit.service libvirtd 2>/dev/null || true
    _purge_installed_pkgs cockpit-files cockpit cockpit-machines qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virt-manager
    rm -rf "$COCKPIT_FILES_LOCAL" /etc/systemd/system/cockpit.socket.d /etc/cockpit/cockpit.conf
    systemctl daemon-reload 2>/dev/null || true
}

uninstall_component_menu() {
    show_header
    echo -e " ${R}╔${HR}╗${N}"
    box_split "$R" "${R}◈${N} ${W}${BOLD}UNINSTALL COMPONENT${N}" "${D}Purge & Autoremove${N}"
    echo -e " ${R}╠${HR}╣${N}"
    box_split "$R" " ${Y}${BOLD}[1]${N} ${W}Remove Cockpit Only${N}" "${D}cockpit + cockpit.conf${N}"
    box_split "$R" " ${Y}${BOLD}[2]${N} ${W}Remove KVM + Libvirt Only${N}" "${D}qemu-kvm + libvirt + machines${N}"
    box_split "$R" " ${Y}${BOLD}[3]${N} ${W}Remove Cockpit Files Only${N}" "${D}APT + Local GitHub Files${N}"
    box_split "$R" " ${R}${BOLD}[4]${N} ${W}Remove ALL (Full Stack)${N}" "${D}Cockpit + KVM + Files${N}"
    box_divider "$R"
    box_split "$R" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Cancel${N}"
    echo -e " ${R}╚${HR}╝${N}\n"

    echo -e " ${R}╔═[${W}${BOLD}UNINSTALL${N}${R}]═[${D}SELECT 0-4${R}]${N}"
    echo -ne " ${R}╚═${M}❯ ${W}"
    read -r ch
    printf "${N}"

    [[ "$ch" == "0" || -z "$ch" ]] && return 0
    if [[ ! "$ch" =~ ^[1-4]$ ]]; then
        echo -e "\n ${R}✕ Invalid selection!${N}"
        return 1
    fi

    echo -ne "\n ${R}▸ ${W}Confirm uninstall? ${D}(y/N)${W}: ${R}"
    read -r conf
    printf "${N}\n"
    [[ ! "$conf" =~ ^[Yy]$ ]] && { echo -e " ${D}○ Cancelled.${N}"; return 0; }

    case "$ch" in
        1) run_step 1 1 "Purging Cockpit" _uninstall_cockpit_pkg ;;
        2) run_step 1 1 "Purging KVM & Libvirt" _uninstall_kvm_pkg ;;
        3) run_step 1 1 "Purging cockpit-files" _uninstall_files_pkg ;;
        4) run_step 1 1 "Purging Full Stack" _uninstall_stack_pkg ;;
    esac
    echo -e "\n ${G}✓ Selected component(s) removed.${N}"
}

# ==========================================================
# CHANGE PORT & SERVICE CONTROLS
# ==========================================================
change_port() {
    show_header
    echo -e " ${C}▸${N} ${W}Current Cockpit Port: ${Y}${BOLD}${COCKPIT_PORT}${N}"
    echo -ne " ${C}▸${N} ${W}Enter New Cockpit Port ${D}(1-65535)${W}: ${C}"
    read -r new_port
    printf "${N}"
    new_port=$(ascii_clean "$new_port")

    if [[ ! "$new_port" =~ ^[0-9]+$ ]] || ((new_port < 1 || new_port > 65535)); then
        echo -e "\n ${R}✕ Invalid port number!${N}"
        return 1
    fi

    if [[ "$new_port" != "$COCKPIT_PORT" ]] && port_in_use "$new_port"; then
        echo -e "\n ${R}✕ Port ${new_port} is already in use by another service!${N}"
        return 1
    fi

    echo ""
    run_step 1 2 "Updating cockpit.socket override" bash -c "
        mkdir -p /etc/systemd/system/cockpit.socket.d
        cat <<EOF > /etc/systemd/system/cockpit.socket.d/listen.conf
[Socket]
ListenStream=
ListenStream=${new_port}
EOF
        systemctl daemon-reload
        systemctl restart cockpit.socket
    " || return 1

    run_step 2 2 "Updating firewall rule (UFW)" bash -c "
        if command -v ufw >/dev/null 2>&1; then
            ufw allow '${new_port}/tcp' >/dev/null 2>&1 || true
            ufw reload >/dev/null 2>&1 || true
        fi
    "

    COCKPIT_PORT="$new_port"
    if [[ -n "$COCKPIT_DOMAIN" ]]; then
        _apply_domain_config "$COCKPIT_DOMAIN" >/dev/null 2>&1 || true
    fi

    echo -e "\n ${G}✓ Cockpit port changed to ${Y}${BOLD}${new_port}${N}"
    echo -e " ${C}▸${N} ${D}Direct URL :${N} ${C}${BOLD}https://${SYS_IP}:${new_port}${N}"
    [[ -n "$COCKPIT_DOMAIN" ]] && echo -e " ${C}▸${N} ${D}Tunnel Map :${N} ${W}HTTP → localhost:${new_port}${N}"
}

service_controls() {
    show_header
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}SERVICE CONTROLS${N}" "${D}cockpit.socket • libvirtd${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_split "$C" " ${G}${BOLD}[1]${N} ${W}Start Cockpit + Libvirtd${N}" "${D}systemctl start${N}"
    box_split "$C" " ${Y}${BOLD}[2]${N} ${W}Stop Cockpit + Libvirtd${N}" "${D}systemctl stop${N}"
    box_split "$C" " ${B}${BOLD}[3]${N} ${W}Restart Cockpit + Libvirtd${N}" "${D}systemctl restart${N}"
    box_divider "$C"
    box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Main Menu${N}" "${D}Return${N}"
    echo -e " ${C}╚${HR}╝${N}\n"

    echo -e " ${C}╔═[${M}${BOLD}SERVICE${N}${C}]═[${D}SELECT 0-3${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r act
    printf "${N}"

    case "$act" in
        1)
            echo ""
            run_step 1 1 "Starting Cockpit & Libvirtd" bash -c "systemctl start cockpit.socket 2>/dev/null || true; systemctl start libvirtd 2>/dev/null || true"
            ;;
        2)
            echo ""
            run_step 1 1 "Stopping Cockpit & Libvirtd" bash -c "systemctl stop cockpit.socket cockpit.service 2>/dev/null || true; systemctl stop libvirtd 2>/dev/null || true"
            ;;
        3)
            echo ""
            run_step 1 1 "Restarting Cockpit & Libvirtd" bash -c "systemctl restart cockpit.socket 2>/dev/null || true; systemctl restart libvirtd 2>/dev/null || true"
            ;;
        0|"") return 0 ;;
        *) echo -e "\n ${R}✕ Invalid selection!${N}" ;;
    esac
}

# ==========================================================
# FULL STATUS & VM LIST
# ==========================================================
show_full_status() {
    show_header
    local pkg svc vm_run vm_all cf_src
    vm_run=$(count_vms_running)
    vm_all=$(count_vms_all)
    cf_src=$(cockpit_files_source)

    echo -e " ${V}╔${HR}╗${N}"
    box_split "$V" "${M}◈${N} ${W}${BOLD}FULL SYSTEM STATUS${N}" "${C}Port ${COCKPIT_PORT}${N}"
    echo -e " ${V}╠${HR}╣${N}"
    if [[ -n "$COCKPIT_DOMAIN" ]]; then
        box_row "$V" " ${D}Domain URL :${N} ${C}https://${COCKPIT_DOMAIN}${N} ${D}(Tunnel → http://localhost:${COCKPIT_PORT})${N}"
    fi
    box_row "$V" " ${D}Direct URL :${N} ${C}https://${SYS_IP}:${COCKPIT_PORT}${N}"
    box_divider "$V"

    box_row "$V" " ${Y}${BOLD}Services${N}"
    for svc in cockpit.socket libvirtd; do
        box_split "$V" "  ${W}${svc}${N}" "$(svc_badge "$svc") ${D}($(svc_enabled_badge "$svc")${D})${N}"
    done

    box_divider "$V"
    box_row "$V" " ${Y}${BOLD}Installed Packages${N}"
    for pkg in cockpit cockpit-machines qemu-kvm libvirt-daemon-system virt-manager; do
        if pkg_installed "$pkg"; then
            box_split "$V" "  ${G}✓${N} ${W}${pkg}${N}" "${G}installed${N}"
        else
            box_split "$V" "  ${R}✕${N} ${D}${pkg}${N}" "${R}missing${N}"
        fi
    done

    if [[ "$cf_src" != "none" ]]; then
        box_split "$V" "  ${G}✓${N} ${W}cockpit-files${N}" "${G}installed (${cf_src})${N}"
    else
        box_split "$V" "  ${R}✕${N} ${D}cockpit-files${N}" "${R}missing${N}"
    fi

    box_divider "$V"
    box_split "$V" " ${Y}${BOLD}Virtual Machines${N}" "${G}${vm_run} Running${N} ${D}/${N} ${Y}${vm_all} Total${N}"
    if command -v virsh >/dev/null 2>&1; then
        local vm_lines
        vm_lines=$(virsh list --all 2>/dev/null | tail -n +3 | grep -v '^[[:space:]]*$')
        if [[ -n "$vm_lines" ]]; then
            while IFS= read -r line; do
                box_row "$V" "  ${C}▸${N} ${W}${line}${N}"
            done <<< "$vm_lines"
        else
            box_row "$V" "  ${D}(No virtual machines created yet)${N}"
        fi
    else
        box_row "$V" "  ${R}(virsh not installed)${N}"
    fi
    echo -e " ${V}╚${HR}╝${N}"
}

# ==========================================================
# MAIN LOOP
# ==========================================================
check_root

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}COCKPIT+KVM${N}${C}]═[${D}SELECT 0-7${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r opt
    printf "${N}"

    case "$opt" in
        1)
            install_stack
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        2)
            install_component_menu
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        3)
            change_port
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        4)
            configure_domain_menu
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        5)
            service_controls
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        6)
            show_full_status
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        7)
            uninstall_component_menu
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;
        0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}COCKPIT + KVM PANEL ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;
        *)
            echo -e "\n ${R}✕ Invalid option! Choose 0-7.${N}"
            sleep 0.9
            ;;
    esac
done
