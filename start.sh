#!/usr/bin/env bash
# ==============================================================================
#  SPARK TECH | SKA — 10s NEON CYBER INTRO LAUNCHER (start.sh)
#  Plays 10-second Neon Cyber Boot Effect, then seamlessly launches run.sh
# ==============================================================================

MAIN_RUN_URL="https://raw.githubusercontent.com/coding-ultra/Command-/main/run.sh"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || echo "")"
TMP_RUN="/tmp/.spark_main_run_$$.sh"
TMP_ERR="/tmp/.spark_main_err_$$.log"
PREFETCH_PID=""

cleanup() {
    printf "\e[?25h\e[0m"
    if [[ -n "$PREFETCH_PID" ]] && kill -0 "$PREFETCH_PID" 2>/dev/null; then
        kill "$PREFETCH_PID" 2>/dev/null || true
    fi
    rm -f "$TMP_RUN" "$TMP_ERR"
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

BOX_W=76
INNER_W=74
HR=""
THIN=""
SYS_OS="Linux"
SYS_IP="Offline"
SYS_RAM="N/A"
SYS_CPU="1"

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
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
        cols="${COLUMNS:-80}"
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=80

    BOX_W=$((cols - 4))
    ((BOX_W > 79)) && BOX_W=79
    ((BOX_W < 38)) && BOX_W=38
    INNER_W=$((BOX_W - 2))
    HR=$(repeat_str '═' "$BOX_W")
    THIN=$(repeat_str '─' "$INNER_W")
}

strip_ansi() {
    local esc=$'\033'
    printf '%b' "$1" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g"
}

box_row() {
    local col="$1" content="$2"
    local plain len pad
    plain=$(strip_ansi "$content")
    len=${#plain}
    if ((len > INNER_W)); then
        plain="${plain:0:$((INNER_W - 1))}…"
        content="${W}${plain}${N}"
        len=${#plain}
    fi
    pad=$((INNER_W - len))
    ((pad < 0)) && pad=0
    printf " ${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

box_empty() {
    local col="${1:-$C}"
    printf " ${col}║${N}%*s${col}║${N}\n" "$BOX_W" ""
}

box_divider() {
    local col="${1:-$C}"
    printf " ${col}║${N} ${D}%s${N} ${col}║${N}\n" "$THIN"
}

_anim_center() {
    local bc="$1" colored="$2" plen="$3"
    local lpad rpad
    if ((plen >= INNER_W)); then
        box_row "$bc" "$colored"
        return
    fi
    lpad=$(( (INNER_W - plen) / 2 ))
    rpad=$(( INNER_W - plen - lpad ))
    printf " ${bc}║${N} %*s%b%*s ${bc}║${N}\n" "$lpad" "" "$colored" "$rpad" ""
}

_anim_split() {
    local bc="$1" lcol="$2" llen="$3" rcol="$4" rlen="$5"
    if ((llen + rlen + 1 <= INNER_W)); then
        local gap=$((INNER_W - llen - rlen))
        printf " ${bc}║${N} %b%*s%b ${bc}║${N}\n" "$lcol" "$gap" "" "$rcol"
    else
        box_row "$bc" "$lcol"
    fi
}

check_curl() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "\n ${Y}▸ Installing curl...${N}"
        if command -v apk >/dev/null 2>&1; then
            apk add --no-cache curl >/dev/null 2>&1 || exit 1
        elif command -v apt-get >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl >/dev/null 2>&1 || exit 1
        elif command -v dnf >/dev/null 2>&1; then
            dnf install -y -q curl >/dev/null 2>&1 || exit 1
        else
            echo -e " ${R}✕ curl is required.${N}\n"
            exit 1
        fi
    fi
}

collect_sys_info() {
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(ascii_clean "${NAME:-Linux}")
        SYS_OS="${SYS_OS%% *}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS="${SYS_OS} ${VERSION_ID}"
    fi
    SYS_OS="${SYS_OS:0:14}"

    if [[ -r /proc/meminfo ]]; then
        local tot avail used_t tot_g
        tot=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
        avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
        [[ -z "$avail" ]] && avail=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
        tot_g=$(( (tot + 524288) / 1048576 ))
        ((tot_g < 1)) && tot_g=1
        used_t=$(( (tot - avail) * 10 / 1048576 ))
        SYS_RAM="$((used_t / 10)).$((used_t % 10))G/${tot_g}G"
    fi

    SYS_CPU=$(nproc 2>/dev/null || echo 1)

    SYS_IP=$(curl -4fsS --max-time 2 https://api.ipify.org 2>/dev/null || true)
    if [[ -z "$SYS_IP" ]] && command -v ip >/dev/null 2>&1; then
        SYS_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
    fi
    [[ -z "$SYS_IP" ]] && SYS_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
    SYS_IP=$(ascii_clean "${SYS_IP:-Offline}")
    SYS_IP="${SYS_IP:0:15}"
}

# Pre-fetch run.sh silently in background while animation plays (instant launch!)
start_prefetch() {
    if [[ -n "$SCRIPT_DIR" && -f "${SCRIPT_DIR}/run.sh" ]]; then
        return 0
    fi
    rm -f "$TMP_RUN" "$TMP_ERR"
    (
        curl -fsSL "${MAIN_RUN_URL}?t=$(date +%s)" -o "$TMP_RUN" 2>"$TMP_ERR"
    ) &
    PREFETCH_PID=$!
}

# ==========================================================
# 10-SECOND NEON CYBER BOOT EFFECT (4 STAGES)
# ==========================================================
play_boot_effect() {
    refresh_box_dims
    printf "\e[?25l"

    local glyphs="0101010101ABCDEF#\$@*+:<>"
    local glen=${#glyphs}
    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local f r c line idx

    # ── STAGE 1 (~2.8s): Neon Matrix Binary Rain & Core Decrypt ──
    local s1_msgs=(
        "ESTABLISHING ENCRYPTED NEON LINK..."
        "DECRYPTING SPARK TECH | SKA CORE..."
        "SYNCHRONIZING CLOUD NODE TELEMETRY..."
        "NEURAL INTERFACE HANDSHAKE [OK]"
    )
    local hdr_l="◈ SPARK TECH │ SKA — CYBER BOOTLOADER"
    local hdr_r="v2.6 NEON"
    local ftr_l=" SIGNAL: ▓▓▓▓▓▓▓▓▓░ 98%"
    local ftr_r="HOST: ${SYS_OS}"

    clear
    for ((f=0; f<28; f++)); do
        printf "\e[H"
        printf "\n ${M}╔%s╗${N}\n" "$HR"
        _anim_split "$M" "${C}◈${N} ${W}${BOLD}SPARK TECH │ SKA — CYBER BOOTLOADER${N}" "${#hdr_l}" "${P}${hdr_r}${N}" "${#hdr_r}"
        printf " ${M}╠%s╣${N}\n" "$HR"

        for ((r=0; r<7; r++)); do
            if ((r == 3)); then
                local m_idx=$(( f * ${#s1_msgs[@]} / 28 ))
                ((m_idx >= ${#s1_msgs[@]})) && m_idx=$((${#s1_msgs[@]} - 1))
                local msg="[ ${spin[$((f % 10))]} ${s1_msgs[$m_idx]} ]"
                _anim_center "$M" "${C}${BOLD}[ ${spin[$((f % 10))]} ${W}${s1_msgs[$m_idx]} ${C}]${N}" "${#msg}"
            else
                line=""
                local row_col="$D"
                (( (r + f) % 3 == 0 )) && row_col="$C"
                (( (r + f) % 3 == 1 )) && row_col="$V"
                (( (r + f) % 5 == 0 )) && row_col="$G"
                for ((c=0; c<INNER_W; c++)); do
                    if (( (c + r * 3 + f * 5) % 4 == 0 )); then
                        idx=$(( (RANDOM + c + f) % glen ))
                        line+="${glyphs:$idx:1}"
                    elif (( (c + f) % 7 == 0 )); then
                        line+="$((RANDOM % 2))"
                    else
                        line+=" "
                    fi
                done
                printf " ${M}║${N} ${row_col}%s${N} ${M}║${N}\n" "$line"
            fi
        done

        printf " ${M}╠%s╣${N}\n" "$HR"
        _anim_split "$M" " ${D}SIGNAL:${N} ${G}▓▓▓▓▓▓▓▓▓░ 98%${N}" "${#ftr_l}" "${D}HOST:${N} ${C}${SYS_OS}${N}" "${#ftr_r}"
        printf " ${M}╚%s╝${N}\n" "$HR"
        sleep 0.095
    done

    # ── STAGE 2 (~3.4s): Module & System Integrity Progress Bar ──
    local modules=(
        "Panel Hub (Panel • Billing • Dash • VPS)"
        "Pterodactyl Wings Daemon Engine"
        "Blueprint Themes & Extensions Matrix"
        "WebVPS Control Hub (Proxmox • Cockpit • OS)"
        "VM & IDX Multi-Engine Launcher"
        "Windows RDP / KVM Provisioner"
        "Port Forwarding & Tunnel Mesh"
        "24/7 Keep-Alive & Server Tools"
    )
    local bar_w=28
    ((INNER_W < 54)) && bar_w=14
    local s2_hdr="◈ SYSTEM & MODULE INTEGRITY CHECK"
    local sys_plain="OS:${SYS_OS} │ RAM:${SYS_RAM} │ CPU:${SYS_CPU}c │ IP:${SYS_IP}"
    local sys_col="${D}OS:${W}${SYS_OS}${N} ${D}│${N} ${D}RAM:${C}${SYS_RAM}${N} ${D}│${N} ${D}CPU:${V}${SYS_CPU}c${N} ${D}│${N} ${D}IP:${G}${SYS_IP}${N}"

    clear
    local step pct filled empty fbar ebar mod_i k pct_s bar_plain
    for ((step=1; step<=32; step++)); do
        pct=$(( step * 100 / 32 ))
        filled=$(( step * bar_w / 32 ))
        empty=$(( bar_w - filled ))
        fbar=$(repeat_str '█' "$filled")
        ebar=$(repeat_str '░' "$empty")
        mod_i=$(( (step - 1) * ${#modules[@]} / 32 ))
        pct_s="${pct}%"
        bar_plain="[${fbar}${ebar}] ${pct_s}"

        printf "\e[H"
        printf "\n ${C}╔%s╗${N}\n" "$HR"
        _anim_split "$C" "${P}◈${N} ${W}${BOLD}SYSTEM & MODULE INTEGRITY CHECK${N}" "${#s2_hdr}" "${Y}${pct_s}${N}" "${#pct_s}"
        printf " ${C}╠%s╣${N}\n" "$HR"
        box_empty "$C"
        _anim_center "$C" "${C}[${P}${fbar}${D}${ebar}${C}] ${G}${BOLD}${pct_s}${N}" "${#bar_plain}"
        box_empty "$C"
        box_divider "$C"

        for ((k=0; k<${#modules[@]}; k++)); do
            local mtxt="${modules[$k]}"
            local mlen=$(( ${#mtxt} + 3 ))
            if ((k < mod_i || step == 32)); then
                _anim_split "$C" " ${G}✓${N} ${W}${mtxt}${N}" "$mlen" "${G}READY${N}" 5
            elif ((k == mod_i)); then
                _anim_split "$C" " ${M}${spin[$((step % 10))]}${N} ${C}${mtxt}${N}" "$mlen" "${Y}LOAD${N}" 4
            else
                _anim_split "$C" " ${D}○ ${mtxt}${N}" "$mlen" "${D}WAIT${N}" 4
            fi
        done

        box_divider "$C"
        _anim_center "$C" "$sys_col" "${#sys_plain}"
        printf " ${C}╚%s╝${N}\n" "$HR"
        sleep 0.098
    done

    # ── STAGE 3 (~2.5s): Neon Scanline Logo Sweep (SPARK TECH │ SKA) ──
    local wave_c1=("$D" "$B" "$C" "$V" "$P" "$C" "$C" "$C")
    local wave_c2=("$D" "$V" "$P" "$A" "$Y" "$V" "$P" "$V")
    local wave_c3=("$D" "$M" "$C" "$B" "$C" "$B" "$C" "$B")
    local wave_a1=("$D" "$Y" "$A" "$P" "$C" "$A" "$Y" "$A")
    local wave_a2=("$D" "$A" "$Y" "$M" "$V" "$Y" "$A" "$Y")
    local wave_a3=("$D" "$P" "$M" "$C" "$A" "$M" "$P" "$M")
    local border_w=("$B" "$C" "$V" "$M" "$P" "$C" "$V" "$M")

    local sub_plain="✦ ALL-IN-ONE CLOUD, PANEL & VPS COMMAND CENTER ✦"
    local sub_col="${D}✦${N} ${P}ALL-IN-ONE CLOUD, PANEL & VPS COMMAND CENTER${N} ${D}✦${N}"

    clear
    local w
    for ((w=0; w<${#wave_c1[@]}; w++)); do
        local bc="${border_w[$w]}"
        printf "\e[H"
        printf "\n ${bc}╔%s╗${N}\n" "$HR"
        box_empty "$bc"
        box_empty "$bc"
        if ((INNER_W >= 60)); then
            _anim_center "$bc" "${wave_c1[$w]}${BOLD}█▀▀ █▀█ ▄▀█ █▀█ █▄▀   ▀█▀ █▀▀ █▀▀ █ █  ${P}│  ${wave_a1[$w]}${BOLD}█▀▀ █▄▀ ▄▀█${N}" 53
            _anim_center "$bc" "${wave_c2[$w]}${BOLD}▀▀█ █▀▀ █▀█ █▀▄ █▀▄    █  █▀▀ █   █▀█  ${P}│  ${wave_a2[$w]}${BOLD}▀▀█ █▀▄ █▀█${N}" 53
            _anim_center "$bc" "${wave_c3[$w]}${BOLD}▀▀▀ ▀   ▀ ▀ ▀ ▀ ▀ ▀    ▀  ▀▀▀ ▀▀▀ ▀ ▀  ${P}│  ${wave_a3[$w]}${BOLD}▀▀▀ ▀ ▀ ▀ ▀${N}" 53
        else
            _anim_center "$bc" "${wave_c1[$w]}${BOLD}SPARK TECH ${P}│ ${wave_a1[$w]}${BOLD}SKA HUB${N}" 20
        fi
        box_empty "$bc"
        _anim_center "$bc" "$sub_col" "${#sub_plain}"
        box_empty "$bc"
        printf " ${bc}╠%s╣${N}\n" "$HR"
        if ((w < 6)); then
            local cal_p="${spin[$((w % 10))]} CALIBRATING MASTER CONTROL MATRIX..."
            _anim_center "$bc" "${C}${spin[$((w % 10))]} ${W}CALIBRATING MASTER CONTROL MATRIX...${N}" "${#cal_p}"
        else
            local ok_p="✓ ACCESS GRANTED │ LAUNCHING run.sh..."
            _anim_center "$bc" "${G}${BOLD}✓ ACCESS GRANTED${N} ${D}│${N} ${W}LAUNCHING run.sh...${N}" "${#ok_p}"
        fi
        printf " ${bc}╚%s╝${N}\n" "$HR"
        sleep 0.28
    done

    # ── STAGE 4 (~1.0s): Final Neon Glow Hold ──
    sleep 1.2
    printf "\e[?25h"
}

# ==========================================================
# EXECUTION FLOW: EFFECT FIRST -> THEN RUN.SH
# ==========================================================
check_curl
collect_sys_info
start_prefetch
play_boot_effect

# Local repo mode (if start.sh and run.sh are in the same folder)
if [[ -n "$SCRIPT_DIR" && -f "${SCRIPT_DIR}/run.sh" ]]; then
    bash "${SCRIPT_DIR}/run.sh" "$@"
    exit $?
fi

# Remote mode: wait for background prefetch (already done during animation)
if [[ -n "$PREFETCH_PID" ]]; then
    wait "$PREFETCH_PID" 2>/dev/null || true
    PREFETCH_PID=""
fi

if [[ ! -s "$TMP_RUN" ]]; then
    curl -fsSL "${MAIN_RUN_URL}?t=$(date +%s)" -o "$TMP_RUN" 2>"$TMP_ERR" || true
fi

if [[ ! -s "$TMP_RUN" ]]; then
    echo -e "\n ${R}✕ Failed to fetch run.sh from GitHub!${N}"
    echo -e " ${D}  URL: ${MAIN_RUN_URL}${N}"
    [[ -s "$TMP_ERR" ]] && echo -e " ${D}  $(tail -n 1 "$TMP_ERR")${N}"
    echo ""
    exit 1
fi

sed -i 's/\r$//' "$TMP_RUN"
chmod +x "$TMP_RUN"
bash "$TMP_RUN" "$@"
