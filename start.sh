#!/usr/bin/env bash
# ==============================================================================
#  SPARK TECH | SKA — FULL-SCREEN 10s NEON CYBER INTRO LAUNCHER (start.sh)
#  Uses full terminal width & height, then seamlessly launches run.sh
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
trap 'cleanup; clear; exit 0' INT TERM
trap 'cleanup' EXIT

# Auto-detect working UTF-8 locale so borders never break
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

TERM_W=80
TERM_H=24
BOX_W=78
INNER_W=76
HR=""
THIN=""
EMPTY_SP=""

SYS_OS="Linux"
SYS_IP="Offline"
SYS_RAM="N/A"
SYS_CPU="1"

ascii_clean() {
    printf '%s' "$1" | LC_ALL=C tr -cd '\040-\176'
}

repeat_str() {
    local ch="$1" n="$2" out="" i
    ((n <= 0)) && return
    # Fast doubling for wide terminals
    local chunk="$ch"
    while ((n > 0)); do
        if ((n & 1)); then out+="$chunk"; fi
        n=$((n >> 1))
        ((n > 0)) && chunk+="$chunk"
    done
    printf '%s' "$out"
}

refresh_screen_dims() {
    local sz="" cols="" rows=""
    sz=$(stty size 2>/dev/null || true)
    if [[ "$sz" =~ ^([0-9]+)[[:space:]]+([0-9]+)$ ]]; then
        rows="${BASH_REMATCH[1]}"
        cols="${BASH_REMATCH[2]}"
    fi
    if [[ ! "$cols" =~ ^[0-9]+$ || "$cols" -lt 20 ]]; then
        cols=$(tput cols 2>/dev/null || echo "${COLUMNS:-80}")
    fi
    if [[ ! "$rows" =~ ^[0-9]+$ || "$rows" -lt 12 ]]; then
        rows=$(tput lines 2>/dev/null || echo "${LINES:-24}")
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=80
    [[ "$rows" =~ ^[0-9]+$ ]] || rows=24

    ((cols < 38)) && cols=38
    ((rows < 14)) && rows=14

    TERM_W=$cols
    TERM_H=$rows
    # Exact full-screen width: ╔ (1) + BOX_W + ╗ (1) = TERM_W
    BOX_W=$((TERM_W - 2))
    INNER_W=$((BOX_W - 2))
    HR=$(repeat_str '═' "$BOX_W")
    THIN=$(repeat_str '─' "$INNER_W")
    EMPTY_SP=$(repeat_str ' ' "$BOX_W")
}

strip_ansi() {
    local esc=$'\033'
    printf '%b' "$1" | sed -E "s/${esc}\[[0-9;]*[a-zA-Z]//g"
}

fs_empty() {
    printf "${1}║${N}%s${1}║${N}\n" "$EMPTY_SP"
}

fs_divider() {
    printf "${1}║${N} ${D}%s${N} ${1}║${N}\n" "$THIN"
}

fs_row() {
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
    printf "${col}║${N} %b%*s ${col}║${N}\n" "$content" "$pad" ""
}

fs_center() {
    local bc="$1" colored="$2" plen="$3"
    if ((plen >= INNER_W)); then
        fs_row "$bc" "$colored"
        return
    fi
    local lpad=$(( (INNER_W - plen) / 2 ))
    local rpad=$(( INNER_W - plen - lpad ))
    printf "${bc}║${N} %*s%b%*s ${bc}║${N}\n" "$lpad" "" "$colored" "$rpad" ""
}

fs_split() {
    local bc="$1" lcol="$2" llen="$3" rcol="$4" rlen="$5"
    if ((llen + rlen + 1 <= INNER_W)); then
        local gap=$((INNER_W - llen - rlen))
        printf "${bc}║${N} %b%*s%b ${bc}║${N}\n" "$lcol" "$gap" "" "$rcol"
    else
        fs_row "$bc" "$lcol"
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

# Pre-fetch run.sh silently in background while animation plays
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

# Pre-generate fast matrix ribbons (zero per-cell loop overhead on wide screens)
build_matrix_ribbons() {
    local rib_len=$((INNER_W + 96))
    local glyphs="0101010101ABCDEF#\$@*+:<>"
    local glen=${#glyphs}
    local idx i
    RIB0="" ; RIB1="" ; RIB2="" ; RIB3=""
    for ((i=0; i<rib_len; i++)); do
        if ((i % 3 == 0)); then
            idx=$(( (RANDOM + i) % glen ))
            RIB0+="${glyphs:$idx:1}"
        else
            RIB0+=" "
        fi
        if ((i % 4 == 1)); then
            RIB1+="$((RANDOM % 2))"
        elif ((i % 7 == 0)); then
            idx=$(( (RANDOM + i * 3) % glen ))
            RIB1+="${glyphs:$idx:1}"
        else
            RIB1+=" "
        fi
        if ((i % 5 == 0)); then
            idx=$(( (RANDOM + i * 5) % glen ))
            RIB2+="${glyphs:$idx:1}"
        elif ((i % 3 == 2)); then
            RIB2+="$((RANDOM % 2))"
        else
            RIB2+=" "
        fi
        if ((i % 6 == 0)); then
            RIB3+="$((RANDOM % 2))"
        else
            RIB3+=" "
        fi
    done
}

# ==========================================================
# FULL-SCREEN 10-SECOND NEON CYBER BOOT EFFECT (4 STAGES)
# ==========================================================
play_boot_effect() {
    refresh_screen_dims
    build_matrix_ribbons
    printf "\e[?25l"

    local spin=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    # Frame consumes 6 fixed rows: top, hdr, sep, sep, ftr, bottom
    local body_h=$((TERM_H - 6))
    ((body_h < 8)) && body_h=8
    local mid_r=$((body_h / 2))

    local res_tag="${TERM_W}x${TERM_H}"
    local f r off line

    # ── STAGE 1 (~3.0s): Full-Screen Neon Matrix Rain & Core Decrypt ──
    local s1_msgs=(
        "ESTABLISHING ENCRYPTED NEON LINK..."
        "DECRYPTING SPARK TECH | SKA CORE..."
        "SYNCHRONIZING CLOUD NODE TELEMETRY..."
        "NEURAL INTERFACE HANDSHAKE [OK]"
    )
    local hdr_l="◈ SPARK TECH │ SKA — FULLSCREEN CYBER BOOTLOADER"
    local hdr_r="v2.6 │ ${res_tag}"
    local ftr_l=" SIGNAL: ▓▓▓▓▓▓▓▓▓░ 98%"
    local ftr_r="HOST: ${SYS_OS} │ IP: ${SYS_IP}"

    # Center card width for Stage 1 overlay
    local card_w=46
    ((INNER_W - 6 < card_w)) && card_w=$((INNER_W - 4))
    ((card_w < 26)) && card_w=26
    local card_hr
    card_hr=$(repeat_str '═' "$card_w")
    local card_in=$((card_w - 2))

    printf "\e[2J"
    for ((f=0; f<30; f++)); do
        local m_idx=$(( f * ${#s1_msgs[@]} / 30 ))
        ((m_idx >= ${#s1_msgs[@]})) && m_idx=$((${#s1_msgs[@]} - 1))
        local msg_txt="${spin[$((f % 10))]} ${s1_msgs[$m_idx]}"
        if ((${#msg_txt} > card_in)); then
            msg_txt="${msg_txt:0:$((card_in - 1))}…"
        fi
        local mlpad=$(( (card_in - ${#msg_txt}) / 2 ))
        local mrpad=$(( card_in - ${#msg_txt} - mlpad ))

        printf "\e[H"
        printf "${M}╔%s╗${N}\n" "$HR"
        fs_split "$M" "${C}◈${N} ${W}${BOLD}SPARK TECH │ SKA — FULLSCREEN CYBER BOOTLOADER${N}" "${#hdr_l}" "${P}${hdr_r}${N}" "${#hdr_r}"
        printf "${M}╠%s╣${N}\n" "$HR"

        for ((r=0; r<body_h; r++)); do
            if ((r == mid_r - 1)); then
                fs_center "$M" "${C}╔${card_hr}╗${N}" $((card_w + 2))
            elif ((r == mid_r)); then
                fs_center "$M" "${C}║ ${P}${BOLD}$(printf '%*s' "$mlpad" "")${W}${msg_txt}$(printf '%*s' "$mrpad" "")${C} ║${N}" $((card_w + 2))
            elif ((r == mid_r + 1)); then
                fs_center "$M" "${C}╚${card_hr}╝${N}" $((card_w + 2))
            else
                off=$(( (f * 3 + r * 11) % 90 ))
                case $(( (r + f) % 4 )) in
                    0) line="${RIB0:$off:$INNER_W}"; printf "${M}║${N} ${C}%s${N} ${M}║${N}\n" "$line" ;;
                    1) line="${RIB1:$off:$INNER_W}"; printf "${M}║${N} ${V}%s${N} ${M}║${N}\n" "$line" ;;
                    2) line="${RIB2:$off:$INNER_W}"; printf "${M}║${N} ${G}%s${N} ${M}║${N}\n" "$line" ;;
                    3) line="${RIB3:$off:$INNER_W}"; printf "${M}║${N} ${D}%s${N} ${M}║${N}\n" "$line" ;;
                esac
            fi
        done

        printf "${M}╠%s╣${N}\n" "$HR"
        fs_split "$M" " ${D}SIGNAL:${N} ${G}▓▓▓▓▓▓▓▓▓░ 98%${N}" "${#ftr_l}" "${D}HOST:${N} ${C}${SYS_OS}${N} ${D}│ IP:${N} ${G}${SYS_IP}${N}" "${#ftr_r}"
        printf "${M}╚%s╝${N}" "$HR"
        sleep 0.09
    done

    # ── STAGE 2 (~3.5s): Full-Screen System & Module Integrity Scan ──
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
    local n_mod=${#modules[@]}
    # Determine how many module rows fit cleanly in body_h
    local show_mods=$n_mod
    # Content needs: 1 (bar) + 1 (divider) + show_mods + 1 (divider) = show_mods + 3
    if ((body_h < n_mod + 4)); then
        show_mods=$((body_h - 4))
        ((show_mods < 3)) && show_mods=3
    fi
    local content_h=$((show_mods + 4))
    local top_pad=$(( (body_h - content_h) / 2 ))
    ((top_pad < 0)) && top_pad=0
    local bot_pad=$(( body_h - content_h - top_pad ))
    ((bot_pad < 0)) && bot_pad=0

    # Dynamic full-width progress bar
    local bar_w=$((INNER_W - 14))
    ((bar_w > 64)) && bar_w=64
    ((bar_w < 14)) && bar_w=14

    local s2_hdr="◈ FULL-SYSTEM & MODULE INTEGRITY SCAN"
    local sys_plain="OS: ${SYS_OS} │ RAM: ${SYS_RAM} │ CPU: ${SYS_CPU}c │ IP: ${SYS_IP}"
    local sys_col="${D}OS:${N} ${W}${SYS_OS}${N} ${D}│ RAM:${N} ${C}${SYS_RAM}${N} ${D}│ CPU:${N} ${V}${SYS_CPU}c${N} ${D}│ IP:${N} ${G}${SYS_IP}${N}"

    printf "\e[2J"
    local step pct filled empty fbar ebar mod_i k pct_s bar_plain p
    for ((step=1; step<=32; step++)); do
        pct=$(( step * 100 / 32 ))
        filled=$(( step * bar_w / 32 ))
        empty=$(( bar_w - filled ))
        fbar=$(repeat_str '█' "$filled")
        ebar=$(repeat_str '░' "$empty")
        mod_i=$(( (step - 1) * n_mod / 32 ))
        pct_s="${pct}%"
        bar_plain="[${fbar}${ebar}] ${pct_s}"

        printf "\e[H"
        printf "${C}╔%s╗${N}\n" "$HR"
        fs_split "$C" "${P}◈${N} ${W}${BOLD}FULL-SYSTEM & MODULE INTEGRITY SCAN${N}" "${#s2_hdr}" "${Y}${BOLD}${pct_s}${N}" "${#pct_s}"
        printf "${C}╠%s╣${N}\n" "$HR"

        for ((p=0; p<top_pad; p++)); do fs_empty "$C"; done

        fs_center "$C" "${C}[${P}${fbar}${D}${ebar}${C}] ${G}${BOLD}${pct_s}${N}" "${#bar_plain}"
        fs_empty "$C"
        fs_divider "$C"

        for ((k=0; k<show_mods; k++)); do
            local mtxt="${modules[$k]}"
            local mlen=$(( ${#mtxt} + 4 ))
            if ((k < mod_i || step == 32)); then
                fs_split "$C" "  ${G}✓${N} ${W}${mtxt}${N}" "$mlen" "${G}[ READY ]${N}" 9
            elif ((k == mod_i)); then
                fs_split "$C" "  ${M}${spin[$((step % 10))]}${N} ${C}${BOLD}${mtxt}${N}" "$mlen" "${Y}[ LOAD  ]${N}" 9
            else
                fs_split "$C" "  ${D}○ ${mtxt}${N}" "$mlen" "${D}[ WAIT  ]${N}" 9
            fi
        done

        fs_divider "$C"
        for ((p=0; p<bot_pad; p++)); do fs_empty "$C"; done

        printf "${C}╠%s╣${N}\n" "$HR"
        fs_center "$C" "$sys_col" "${#sys_plain}"
        printf "${C}╚%s╝${N}" "$HR"
        sleep 0.098
    done

    # ── STAGE 3 (~2.5s): Full-Screen Neon Scanline Logo Reveal ──
    local wave_c1=("$D" "$B" "$C" "$V" "$P" "$C" "$C" "$C")
    local wave_c2=("$D" "$V" "$P" "$A" "$Y" "$V" "$P" "$V")
    local wave_c3=("$D" "$M" "$C" "$B" "$C" "$B" "$C" "$B")
    local wave_a1=("$D" "$Y" "$A" "$P" "$C" "$A" "$Y" "$A")
    local wave_a2=("$D" "$A" "$Y" "$M" "$V" "$Y" "$A" "$Y")
    local wave_a3=("$D" "$P" "$M" "$C" "$A" "$M" "$P" "$M")
    local border_w=("$B" "$C" "$V" "$M" "$P" "$C" "$V" "$M")

    local sub_plain="✦ ALL-IN-ONE CLOUD, PANEL & VPS COMMAND CENTER ✦"
    local sub_col="${D}✦${N} ${P}ALL-IN-ONE CLOUD, PANEL & VPS COMMAND CENTER${N} ${D}✦${N}"
    local s3_hdr_l="◈ SPARK TECH │ SKA — MASTER CONTROL CORE"
    local s3_hdr_r="ONLINE │ ${res_tag}"

    # Center block in Stage 3: 3 (logo) + 1 (blank) + 1 (subtitle) = 5 rows (or 3 rows on tiny width)
    local logo_h=5
    ((INNER_W < 56)) && logo_h=3
    local s3_top=$(( (body_h - logo_h) / 2 ))
    ((s3_top < 0)) && s3_top=0
    local s3_bot=$(( body_h - logo_h - s3_top ))
    ((s3_bot < 0)) && s3_bot=0

    printf "\e[2J"
    local w
    for ((w=0; w<${#wave_c1[@]}; w++)); do
        local bc="${border_w[$w]}"
        local scan_pos=$(( (w * INNER_W) / ${#wave_c1[@]} ))
        local scan_l scan_r
        scan_l=$(repeat_str '─' "$scan_pos")
        scan_r=$(repeat_str '─' $((INNER_W - scan_pos - 4)))
        local scan_line="${D}${scan_l}${bc}◄══►${D}${scan_r}${N}"

        printf "\e[H"
        printf "${bc}╔%s╗${N}\n" "$HR"
        fs_split "$bc" "${P}◈${N} ${W}${BOLD}SPARK TECH │ SKA — MASTER CONTROL CORE${N}" "${#s3_hdr_l}" "${G}${s3_hdr_r}${N}" "${#s3_hdr_r}"
        printf "${bc}╠%s╣${N}\n" "$HR"

        for ((p=0; p<s3_top; p++)); do
            if ((p == s3_top - 2 && INNER_W > 12)); then
                printf "${bc}║${N} %b ${bc}║${N}\n" "$scan_line"
            else
                fs_empty "$bc"
            fi
        done

        if ((INNER_W >= 56)); then
            fs_center "$bc" "${wave_c1[$w]}${BOLD}█▀▀ █▀█ ▄▀█ █▀█ █▄▀   ▀█▀ █▀▀ █▀▀ █ █  ${P}│  ${wave_a1[$w]}${BOLD}█▀▀ █▄▀ ▄▀█${N}" 53
            fs_center "$bc" "${wave_c2[$w]}${BOLD}▀▀█ █▀▀ █▀█ █▀▄ █▀▄    █  █▀▀ █   █▀█  ${P}│  ${wave_a2[$w]}${BOLD}▀▀█ █▀▄ █▀█${N}" 53
            fs_center "$bc" "${wave_c3[$w]}${BOLD}▀▀▀ ▀   ▀ ▀ ▀ ▀ ▀ ▀    ▀  ▀▀▀ ▀▀▀ ▀ ▀  ${P}│  ${wave_a3[$w]}${BOLD}▀▀▀ ▀ ▀ ▀ ▀${N}" 53
            fs_empty "$bc"
            fs_center "$bc" "$sub_col" "${#sub_plain}"
        else
            fs_center "$bc" "${wave_c1[$w]}${BOLD}SPARK TECH ${P}│ ${wave_a1[$w]}${BOLD}SKA HUB${N}" 20
            fs_empty "$bc"
            fs_center "$bc" "${P}CLOUD & VPS COMMAND CENTER${N}" 26
        fi

        for ((p=0; p<s3_bot; p++)); do
            if ((p == 1 && INNER_W > 12)); then
                printf "${bc}║${N} %b ${bc}║${N}\n" "$scan_line"
            else
                fs_empty "$bc"
            fi
        done

        printf "${bc}╠%s╣${N}\n" "$HR"
        if ((w < 6)); then
            local cal_p="${spin[$((w % 10))]} CALIBRATING MASTER CONTROL MATRIX..."
            fs_center "$bc" "${C}${spin[$((w % 10))]} ${W}CALIBRATING MASTER CONTROL MATRIX...${N}" "${#cal_p}"
        else
            local ok_p="✓ ACCESS GRANTED │ LAUNCHING run.sh..."
            fs_center "$bc" "${G}${BOLD}✓ ACCESS GRANTED${N} ${D}│${N} ${W}LAUNCHING run.sh...${N}" "${#ok_p}"
        fi
        printf "${bc}╚%s╝${N}" "$HR"
        sleep 0.28
    done

    # ── STAGE 4 (~1.1s): Final Full-Screen Glow Hold ──
    sleep 1.1
    printf "\e[?25h"
}

# ==========================================================
# EXECUTION FLOW: FULL-SCREEN EFFECT -> THEN RUN.SH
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
    clear
    echo -e "\n ${R}✕ Failed to fetch run.sh from GitHub!${N}"
    echo -e " ${D}  URL: ${MAIN_RUN_URL}${N}"
    [[ -s "$TMP_ERR" ]] && echo -e " ${D}  $(tail -n 1 "$TMP_ERR")${N}"
    echo ""
    exit 1
fi

sed -i 's/\r$//' "$TMP_RUN"
chmod +x "$TMP_RUN"
bash "$TMP_RUN" "$@"
