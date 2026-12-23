#!/usr/bin/env bash
# ==============================================================================
#  DEVELOPMENT MENU — ALL-IN-ONE SELF-CONTAINED VM LAUNCHER (ZERO EXTERNAL LINKS)
#  Includes: [1] RDX Tool • [2] VM 1 (KVM) • [3] VM 2 (No-KVM) • [4] VM 3 (ALL SETUP)
#  UI & Control Center : SPARK TECH | SKA
# ==============================================================================

cleanup_main() {
    printf "\e[?25h\e[0m"
}
trap 'cleanup_main; echo ""; exit 0' INT TERM
trap 'cleanup_main' EXIT

# Auto-detect working UTF-8 locale so character width never breaks boxes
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

BOX_W=68
INNER_W=66
HR=""
THIN=""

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
        cols="${COLUMNS:-72}"
    fi
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=72

    BOX_W=$((cols - 4))
    ((BOX_W > 74)) && BOX_W=74
    ((BOX_W < 38)) && BOX_W=38
    INNER_W=$((BOX_W - 2))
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

box_row() {
    local col="$1" content="$2"
    local plain len pad
    len=$(visible_len "$content")
    if ((len > INNER_W)); then
        plain=$(strip_ansi "$content")
        plain="${plain:0:$((INNER_W - 1))}…"
        content="${W}${plain}${N}"
        len=${#plain}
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

print_status() {
    local type="$1" msg="$2"
    case "$type" in
        INFO)    echo -e " ${C}[i]${N} ${W}${msg}${N}" ;;
        WARN)    echo -e " ${Y}[!]${N} ${Y}${msg}${N}" ;;
        ERROR)   echo -e " ${R}[x]${N} ${R}${msg}${N}" ;;
        SUCCESS) echo -e " ${G}[✓]${N} ${G}${msg}${N}" ;;
        INPUT)   printf " ${M}▸${N} ${C}%s${N}" "$msg" ;;
        *)       echo -e " ${D}[${type}]${N} ${W}${msg}${N}" ;;
    esac
}


# ==============================================================================
# EMBEDDED MODULE: [2] VM 1 — KVM MULTI-VM MANAGER (Runs in isolated subshell)
# ==============================================================================
run_vm1_kvm() (

    VM_DIR="${VM_DIR:-$HOME/vms}"

    cleanup_vm() {
        printf "\e[?25h\e[0m"
        rm -f "$VM_DIR/.user-data.$$" "$VM_DIR/.meta-data.$$"
    }
    trap 'cleanup_vm; echo ""; exit 0' INT TERM
    trap 'cleanup_vm' EXIT

    display_header() {
        clear
        refresh_box_dims
        local mem_str cpu_cnt
        mem_str=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
        cpu_cnt=$(nproc 2>/dev/null || echo 1)

        echo ""
        echo -e " ${M}╔${HR}╗${N}"
        box_empty "$M"
        if ((INNER_W >= 38)); then
            box_center "$M" "${C}${BOLD}█▀█ █ █ █▄ █   █ █ █▄ ▄█    ▄█${N}"
            box_center "$M" "${V}${BOLD}█▀▄ █ █ █ ▀█   ▀▄▀ █ ▀ █     █${N}"
            box_center "$M" "${B}${BOLD}▀ ▀ ▀▀▀ ▀  ▀    ▀  ▀   ▀   ▀▀▀${N}"
        else
            box_center "$M" "${C}${BOLD}VM-1 KVM${N} ${D}|${N} ${Y}${BOLD}SKA${N}"
        fi
        box_empty "$M"
        echo -e " ${M}╠${HR}╣${N}"
        box_center "$M" "${G}● KVM ACCEL${N} ${D}|${N} ${C}${mem_str:-N/A}${N} ${D}|${N} ${C}${cpu_cnt} vCPU${N} ${D}|${N} ${M}SPARK TECH | SKA${N}"
        echo -e " ${M}╚${HR}╝${N}\n"
    }

    check_image_lock() {
        local img_file="$1" vm_name="$2"
        if command -v lsof >/dev/null 2>&1 && lsof "$img_file" 2>/dev/null | grep -q qemu-system; then
            print_status "WARN" "Image file $img_file is already in use by another QEMU process"
            local pid
            pid=$(lsof "$img_file" 2>/dev/null | grep qemu-system | awk '{print $2}' | head -1)
            if [[ -n "$pid" ]]; then
                print_status "INFO" "Process ID using image: $pid"
                if ps -p "$pid" -o cmd= 2>/dev/null | grep -q "$vm_name"; then
                    read -rp "$(print_status "INPUT" "Kill existing process and restart? (y/N): ")" kill_choice
                    if [[ "$kill_choice" =~ ^[Yy]$ ]]; then
                        kill "$pid" 2>/dev/null || true
                        sleep 2
                        kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null || true
                        return 0
                    fi
                    return 1
                fi
                print_status "ERROR" "Another QEMU instance is using this image"
                return 1
            fi
            return 1
        fi

        local lock_file="${img_file}.lock"
        if [[ -f "$lock_file" ]]; then
            print_status "WARN" "Lock file found: $lock_file"
            read -rp "$(print_status "INPUT" "Remove lock file? (y/N): ")" remove_lock
            if [[ "$remove_lock" =~ ^[Yy]$ ]]; then
                rm -f "$lock_file"
                print_status "SUCCESS" "Removed lock file"
                return 0
            fi
            return 1
        fi
        return 0
    }

    validate_input() {
        local type="$1" value="$2"
        case "$type" in
            number)   [[ "$value" =~ ^[0-9]+$ && "$value" -gt 0 ]] || { print_status "ERROR" "Must be a positive number"; return 1; } ;;
            size)     [[ "$value" =~ ^[0-9]+[GgMm]$ ]] || { print_status "ERROR" "Must be a size with unit (e.g., 20G, 512M)"; return 1; } ;;
            port)     [[ "$value" =~ ^[0-9]+$ && "$value" -ge 23 && "$value" -le 65535 ]] || { print_status "ERROR" "Valid port required (23-65535)"; return 1; } ;;
            name)     [[ "$value" =~ ^[a-zA-Z0-9_-]+$ ]] || { print_status "ERROR" "Letters, numbers, hyphens, underscores only"; return 1; } ;;
            username) [[ "$value" =~ ^[a-z_][a-z0-9_-]*$ ]] || { print_status "ERROR" "Invalid Linux username"; return 1; } ;;
        esac
        return 0
    }

    check_dependencies() {
        local deps=("qemu-system-x86_64" "wget" "cloud-localds" "qemu-img" "openssl")
        local missing=() d
        for d in "${deps[@]}"; do
            command -v "$d" >/dev/null 2>&1 || missing+=("$d")
        done
        if ((${#missing[@]} > 0)); then
            display_header
            echo -e " ${R}╔${HR}╗${N}"
            box_center "$R" "${R}${BOLD}✕ MISSING DEPENDENCIES${N}"
            echo -e " ${R}╠${HR}╣${N}"
            box_row "$R" " ${D}Missing :${N} ${W}${missing[*]}${N}"
            box_row "$R" " ${D}Install :${N} ${C}sudo apt install qemu-system cloud-image-utils wget lsof openssl${N}"
            echo -e " ${R}╚${HR}╝${N}\n"
            exit 1
        fi
    }

    get_vm_list() {
        find "$VM_DIR" -maxdepth 1 -name "*.conf" -type f -exec basename {} .conf \; 2>/dev/null | sort
    }

    load_vm_config() {
        local vm_name="$1"
        local config_file="$VM_DIR/$vm_name.conf"
        if [[ -f "$config_file" ]]; then
            unset VM_NAME OS_TYPE CODENAME IMG_URL HOSTNAME USERNAME PASSWORD
            unset DISK_SIZE MEMORY CPUS SSH_PORT GUI_MODE PORT_FORWARDS IMG_FILE SEED_FILE CREATED
            # shellcheck disable=SC1090
            source "$config_file"
            return 0
        else
            print_status "ERROR" "Configuration for VM '$vm_name' not found"
            return 1
        fi
    }

    save_vm_config() {
        local config_file="$VM_DIR/$VM_NAME.conf"
        cat > "$config_file" <<EOF
VM_NAME="$VM_NAME"
OS_TYPE="$OS_TYPE"
CODENAME="$CODENAME"
IMG_URL="$IMG_URL"
HOSTNAME="$HOSTNAME"
USERNAME="$USERNAME"
PASSWORD="$PASSWORD"
DISK_SIZE="$DISK_SIZE"
MEMORY="$MEMORY"
CPUS="$CPUS"
SSH_PORT="$SSH_PORT"
GUI_MODE="$GUI_MODE"
PORT_FORWARDS="$PORT_FORWARDS"
IMG_FILE="$IMG_FILE"
SEED_FILE="$SEED_FILE"
CREATED="$CREATED"
EOF
        chmod 600 "$config_file"
        print_status "SUCCESS" "Configuration saved to $config_file"
    }

    is_vm_running() {
        local vm_name="$1"
        if pgrep -f "qemu-system.*$vm_name" >/dev/null 2>&1; then
            return 0
        fi
        if load_vm_config "$vm_name" 2>/dev/null; then
            if [[ -n "${IMG_FILE:-}" ]] && pgrep -f "qemu-system.*$IMG_FILE" >/dev/null 2>&1; then
                return 0
            fi
        fi
        return 1
    }

    setup_vm_image() {
        print_status "INFO" "Downloading and preparing image..."
        mkdir -p "$VM_DIR"

        if [[ -f "$IMG_FILE" ]]; then
            print_status "INFO" "Image file already exists. Skipping download."
        else
            print_status "INFO" "Downloading from $IMG_URL..."
            if ! wget --progress=bar:force "$IMG_URL" -O "$IMG_FILE.tmp"; then
                print_status "ERROR" "Failed to download image from $IMG_URL"
                rm -f "$IMG_FILE.tmp"
                return 1
            fi
            mv "$IMG_FILE.tmp" "$IMG_FILE"
        fi

        if ! qemu-img resize "$IMG_FILE" "$DISK_SIZE" 2>/dev/null; then
            print_status "WARN" "Could not resize image directly — continuing with original image size."
        fi

        local ud="$VM_DIR/.user-data.$$"
        local md="$VM_DIR/.meta-data.$$"
        cat > "$ud" <<EOF
#cloud-config
hostname: $HOSTNAME
ssh_pwauth: true
disable_root: false
users:
  - name: $USERNAME
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    lock_passwd: false
    password: $(openssl passwd -6 "$PASSWORD" | tr -d '\n')
chpasswd:
  list: |
    root:$PASSWORD
    $USERNAME:$PASSWORD
  expire: false
runcmd:
  - sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
  - sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
  - systemctl restart sshd || systemctl restart ssh || true
EOF

        cat > "$md" <<EOF
instance-id: iid-$VM_NAME
local-hostname: $HOSTNAME
EOF

        if ! cloud-localds "$SEED_FILE" "$ud" "$md"; then
            print_status "ERROR" "Failed to create cloud-init seed image"
            rm -f "$ud" "$md"
            return 1
        fi
        rm -f "$ud" "$md"

        echo ""
        echo -e " ${G}╔${HR}╗${N}"
        box_center "$G" "${G}${BOLD}✓ VM '${VM_NAME}' CREATED SUCCESSFULLY${N}"
        echo -e " ${G}╠${HR}╣${N}"
        box_row "$G" " ${C}▸${N} ${D}Login :${N} ${W}${USERNAME}${N} ${D}/${N} ${Y}${PASSWORD}${N}"
        box_row "$G" " ${C}▸${N} ${D}SSH   :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@localhost${N}"
        echo -e " ${G}╚${HR}╝${N}"
    }

    create_new_vm() {
        display_header
        echo -e " ${C}╔${HR}╗${N}"
        box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT OPERATING SYSTEM${N}" "${D}1-${#OS_KEYS[@]}${N}"
        echo -e " ${C}╠${HR}╣${N}"
        local i
        for i in "${!OS_KEYS[@]}"; do
            box_row "$C" " ${G}${BOLD}[$(printf '%2d' $((i+1)))]${N} ${W}${OS_KEYS[$i]}${N}"
        done
        echo -e " ${C}╚${HR}╝${N}\n"

        while true; do
            read -rp "$(print_status "INPUT" "Enter your choice (1-${#OS_KEYS[@]}): ")" choice
            if [[ "$choice" =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= ${#OS_KEYS[@]})); then
                local os="${OS_KEYS[$((choice-1))]}"
                IFS='|' read -r OS_TYPE CODENAME IMG_URL DEFAULT_HOSTNAME DEFAULT_USERNAME DEFAULT_PASSWORD <<< "${OS_OPTIONS[$os]}"
                break
            else
                print_status "ERROR" "Invalid selection. Try again."
            fi
        done

        while true; do
            read -rp "$(print_status "INPUT" "VM name [Default: $DEFAULT_HOSTNAME]: ")" VM_NAME
            VM_NAME="${VM_NAME:-$DEFAULT_HOSTNAME}"
            if validate_input "name" "$VM_NAME"; then
                if [[ -f "$VM_DIR/$VM_NAME.conf" ]]; then
                    print_status "ERROR" "VM '$VM_NAME' already exists"
                else
                    break
                fi
            fi
        done

        while true; do
            read -rp "$(print_status "INPUT" "Hostname [Default: $VM_NAME]: ")" HOSTNAME
            HOSTNAME="${HOSTNAME:-$VM_NAME}"
            validate_input "name" "$HOSTNAME" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "Username [Default: $DEFAULT_USERNAME]: ")" USERNAME
            USERNAME="${USERNAME:-$DEFAULT_USERNAME}"
            validate_input "username" "$USERNAME" && break
        done

        while true; do
            read -rsp "$(print_status "INPUT" "Password [Default: $DEFAULT_PASSWORD]: ")" PASSWORD
            PASSWORD="${PASSWORD:-$DEFAULT_PASSWORD}"
            echo ""
            [[ -n "$PASSWORD" ]] && break || print_status "ERROR" "Password cannot be empty"
        done

        while true; do
            read -rp "$(print_status "INPUT" "Disk size [Default: 20G]: ")" DISK_SIZE
            DISK_SIZE="${DISK_SIZE:-20G}"
            validate_input "size" "$DISK_SIZE" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "Memory in MB [Default: 2048]: ")" MEMORY
            MEMORY="${MEMORY:-2048}"
            validate_input "number" "$MEMORY" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "Number of CPUs [Default: 2]: ")" CPUS
            CPUS="${CPUS:-2}"
            validate_input "number" "$CPUS" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "SSH Port [Default: 2222]: ")" SSH_PORT
            SSH_PORT="${SSH_PORT:-2222}"
            if validate_input "port" "$SSH_PORT"; then
                if ss -tln 2>/dev/null | grep -q ":$SSH_PORT "; then
                    print_status "ERROR" "Port $SSH_PORT is already in use"
                else
                    break
                fi
            fi
        done

        while true; do
            read -rp "$(print_status "INPUT" "Enable GUI mode? (y/n) [Default: n]: ")" gui_input
            GUI_MODE=false
            gui_input="${gui_input:-n}"
            if [[ "$gui_input" =~ ^[Yy]$ ]]; then
                GUI_MODE=true; break
            elif [[ "$gui_input" =~ ^[Nn]$ ]]; then
                break
            else
                print_status "ERROR" "Please answer y or n"
            fi
        done

        read -rp "$(print_status "INPUT" "Additional port forwards (e.g. 8080:80, blank=none): ")" PORT_FORWARDS

        IMG_FILE="$VM_DIR/$VM_NAME.img"
        SEED_FILE="$VM_DIR/$VM_NAME-seed.iso"
        CREATED="$(date '+%Y-%m-%d %H:%M:%S')"

        setup_vm_image && save_vm_config
    }

    start_vm() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            if ! check_image_lock "$IMG_FILE" "$vm_name"; then
                print_status "ERROR" "Cannot start VM: Image file is locked"
                read -rp "$(print_status "INPUT" "Force kill QEMU processes using this image? (y/N): ")" force_kill
                if [[ "$force_kill" =~ ^[Yy]$ ]]; then
                    pkill -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                    sleep 2
                    pgrep -f "qemu-system.*$IMG_FILE" >/dev/null 2>&1 && pkill -9 -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                    rm -f "${IMG_FILE}.lock" 2>/dev/null || true
                else
                    return 1
                fi
            fi

            if is_vm_running "$vm_name"; then
                print_status "WARN" "VM '$vm_name' is already running"
                read -rp "$(print_status "INPUT" "Stop and restart? (y/N): ")" restart_choice
                if [[ "$restart_choice" =~ ^[Yy]$ ]]; then
                    stop_vm "$vm_name"
                    sleep 2
                else
                    return 1
                fi
            fi

            if [[ ! -f "$IMG_FILE" ]]; then
                print_status "ERROR" "VM image file not found: $IMG_FILE"
                return 1
            fi
            if [[ ! -f "$SEED_FILE" ]]; then
                print_status "WARN" "Seed file not found, recreating..."
                setup_vm_image || return 1
            fi

            local net_cfg="user,id=n0,hostfwd=tcp::$SSH_PORT-:22"
            if [[ -n "$PORT_FORWARDS" ]]; then
                local forwards forward host_port guest_port
                IFS=',' read -ra forwards <<< "$PORT_FORWARDS"
                for forward in "${forwards[@]}"; do
                    forward=$(echo "$forward" | xargs)
                    if [[ "$forward" =~ ^([0-9]+):([0-9]+)$ ]]; then
                        host_port="${BASH_REMATCH[1]}"
                        guest_port="${BASH_REMATCH[2]}"
                        net_cfg+=",hostfwd=tcp::$host_port-:$guest_port"
                    fi
                done
            fi

        local qemu_cmd=(
            qemu-system-x86_64
            -enable-kvm
            -m "$MEMORY"
            -smp "$CPUS"
            -cpu host
            -drive "file=$IMG_FILE,format=qcow2,if=virtio"
            -drive "file=$SEED_FILE,format=raw,if=virtio"
            -boot order=c
            -device virtio-net-pci,netdev=n0
            -netdev "$net_cfg"
        )

            if [[ "$GUI_MODE" == true ]]; then
                qemu_cmd+=(-vga virtio -display gtk,gl=on)
                print_status "INFO" "Starting in GUI mode..."
            else
                qemu_cmd+=(-nographic -serial mon:stdio)
                print_status "INFO" "Starting in console mode (Press Ctrl+A then X to exit)"
            fi

        qemu_cmd+=(
            -device virtio-balloon-pci
            -object rng-random,filename=/dev/urandom,id=rng0
            -device virtio-rng-pci,rng=rng0
        )

            echo ""
            print_status "INFO" "Starting VM: $vm_name (${MEMORY}MB RAM, ${CPUS} CPUs, ${DISK_SIZE})"
            print_status "INFO" "Hardware acceleration: KVM (-enable-kvm -cpu host)"
            print_status "INFO" "SSH: ssh -p $SSH_PORT $USERNAME@localhost  |  Pass: $PASSWORD"
            echo ""

            if ! "${qemu_cmd[@]}"; then
                print_status "ERROR" "Failed to start VM."
                rm -f "${IMG_FILE}.lock" 2>/dev/null || true
                return 1
            fi
            print_status "INFO" "VM $vm_name has been shut down"
        fi
    }

    stop_vm() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            if is_vm_running "$vm_name"; then
                print_status "INFO" "Stopping VM: $vm_name"
                pkill -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                sleep 2
                if is_vm_running "$vm_name"; then
                    print_status "WARN" "Forcing termination..."
                    pkill -9 -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                    sleep 1
                fi
                rm -f "${IMG_FILE}.lock" 2>/dev/null || true
                print_status "SUCCESS" "VM $vm_name stopped"
            else
                print_status "INFO" "VM $vm_name is not running"
                rm -f "${IMG_FILE}.lock" 2>/dev/null || true
            fi
        fi
    }

    show_vm_info() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            display_header
            local st lock_st
            is_vm_running "$vm_name" && st="${G}● RUNNING${N}" || st="${D}○ STOPPED${N}"
            check_image_lock "$IMG_FILE" "$vm_name" >/dev/null 2>&1 && lock_st="${G}Unlocked${N}" || lock_st="${Y}Locked${N}"

            echo -e " ${V}╔${HR}╗${N}"
            box_split "$V" "${M}◈${N} ${W}${BOLD}VM INFO: ${vm_name}${N}" "${st}"
            echo -e " ${V}╠${HR}╣${N}"
            box_row "$V" " ${D}OS        :${N} ${W}${OS_TYPE} (${CODENAME})${N}"
            box_row "$V" " ${D}Hostname  :${N} ${W}${HOSTNAME}${N}"
            box_row "$V" " ${D}Login     :${N} ${C}${USERNAME}${N} ${D}/${N} ${Y}${PASSWORD}${N}"
            box_row "$V" " ${D}SSH       :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@localhost${N}"
            box_row "$V" " ${D}Specs     :${N} ${C}${MEMORY}MB RAM${N} ${D}|${N} ${C}${CPUS} CPUs${N} ${D}|${N} ${Y}${DISK_SIZE}${N}"
            box_row "$V" " ${D}GUI Mode  :${N} ${W}${GUI_MODE}${N}  ${D}|  Forwards:${N} ${W}${PORT_FORWARDS:-None}${N}"
            box_row "$V" " ${D}Image     :${N} ${D}${IMG_FILE} (${lock_st}${D})${N}"
            box_row "$V" " ${D}Created   :${N} ${D}${CREATED}${N}"
            echo -e " ${V}╚${HR}╝${N}"
        fi
    }

    edit_vm_config() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            while true; do
                display_header
                echo -e " ${C}╔${HR}╗${N}"
                box_split "$C" "${M}◈${N} ${W}${BOLD}EDIT VM: ${vm_name}${N}" "${D}Select 0-9${N}"
                echo -e " ${C}╠${HR}╣${N}"
                box_split "$C" " ${G}[1]${N} ${W}Hostname${N}" "${D}${HOSTNAME}${N}"
                box_split "$C" " ${G}[2]${N} ${W}Username${N}" "${D}${USERNAME}${N}"
                box_split "$C" " ${G}[3]${N} ${W}Password${N}" "${D}******${N}"
                box_split "$C" " ${C}[4]${N} ${W}SSH Port${N}" "${D}${SSH_PORT}${N}"
                box_split "$C" " ${C}[5]${N} ${W}GUI Mode${N}" "${D}${GUI_MODE}${N}"
                box_split "$C" " ${C}[6]${N} ${W}Port Forwards${N}" "${D}${PORT_FORWARDS:-None}${N}"
                box_split "$C" " ${Y}[7]${N} ${W}Memory (RAM)${N}" "${D}${MEMORY} MB${N}"
                box_split "$C" " ${Y}[8]${N} ${W}CPU Count${N}" "${D}${CPUS}${N}"
                box_split "$C" " ${Y}[9]${N} ${W}Disk Size${N}" "${D}${DISK_SIZE}${N}"
                box_divider "$C"
                box_split "$C" " ${D}[0]${N} ${D}Back to Main Menu${N}" "${D}Return${N}"
                echo -e " ${C}╚${HR}╝${N}\n"

                read -rp "$(print_status "INPUT" "Enter your choice (0-9): ")" edit_choice
                case "$edit_choice" in
                    1) read -rp "$(print_status "INPUT" "New hostname [$HOSTNAME]: ")" v; [[ -n "$v" ]] && validate_input name "$v" && HOSTNAME="$v" ;;
                    2) read -rp "$(print_status "INPUT" "New username [$USERNAME]: ")" v; [[ -n "$v" ]] && validate_input username "$v" && USERNAME="$v" ;;
                    3) read -rsp "$(print_status "INPUT" "New password: ")" v; echo ""; [[ -n "$v" ]] && PASSWORD="$v" ;;
                    4) read -rp "$(print_status "INPUT" "New SSH port [$SSH_PORT]: ")" v; [[ -n "$v" ]] && validate_input port "$v" && SSH_PORT="$v" ;;
                    5) read -rp "$(print_status "INPUT" "Enable GUI? (y/n) [$GUI_MODE]: ")" v; [[ "$v" =~ ^[Yy]$ ]] && GUI_MODE=true; [[ "$v" =~ ^[Nn]$ ]] && GUI_MODE=false ;;
                    6) read -rp "$(print_status "INPUT" "Port forwards [${PORT_FORWARDS:-None}]: ")" v; PORT_FORWARDS="$v" ;;
                    7) read -rp "$(print_status "INPUT" "Memory MB [$MEMORY]: ")" v; [[ -n "$v" ]] && validate_input number "$v" && MEMORY="$v" ;;
                    8) read -rp "$(print_status "INPUT" "CPU count [$CPUS]: ")" v; [[ -n "$v" ]] && validate_input number "$v" && CPUS="$v" ;;
                    9) read -rp "$(print_status "INPUT" "Disk size [$DISK_SIZE]: ")" v; [[ -n "$v" ]] && validate_input size "$v" && DISK_SIZE="$v" ;;
                    0|"") return 0 ;;
                    *) print_status "ERROR" "Invalid selection"; sleep 1; continue ;;
                esac

                if [[ "$edit_choice" =~ ^[123]$ ]]; then
                    setup_vm_image
                fi
                save_vm_config
                read -rp "$(print_status "INPUT" "Continue editing? (y/N): ")" cont
                [[ ! "$cont" =~ ^[Yy]$ ]] && break
            done
        fi
    }

    delete_vm() {
        local vm_name="$1"
        print_status "WARN" "This will permanently delete VM '$vm_name' and all its data!"
        read -rp "$(print_status "INPUT" "Are you sure? (y/N): ")" confirm
        if [[ "$confirm" =~ ^[Yy]$ ]]; then
            if load_vm_config "$vm_name"; then
                is_vm_running "$vm_name" && stop_vm "$vm_name"
                rm -f "$IMG_FILE" "$SEED_FILE" "$VM_DIR/$vm_name.conf" "${IMG_FILE}.lock" 2>/dev/null || true
                print_status "SUCCESS" "VM '$vm_name' deleted"
            fi
        else
            print_status "INFO" "Deletion cancelled"
        fi
    }

    resize_vm_disk() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            if is_vm_running "$vm_name"; then
                print_status "ERROR" "Stop VM '$vm_name' before resizing disk."
                return 1
            fi
            print_status "INFO" "Current disk size: $DISK_SIZE"
            read -rp "$(print_status "INPUT" "New disk size (e.g. 50G): ")" new_disk_size
            validate_input "size" "$new_disk_size" || return 1
            if qemu-img resize "$IMG_FILE" "$new_disk_size"; then
                DISK_SIZE="$new_disk_size"
                save_vm_config
                print_status "SUCCESS" "Disk resized to $new_disk_size"
            else
                print_status "ERROR" "Failed to resize disk"
            fi
        fi
    }

    show_vm_performance() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            display_header
            echo -e " ${V}╔${HR}╗${N}"
            box_center "$V" "${W}${BOLD}PERFORMANCE METRICS: ${vm_name}${N}"
            echo -e " ${V}╠${HR}╣${N}"
            if is_vm_running "$vm_name"; then
                local qemu_pid
                qemu_pid=$(pgrep -f "qemu-system.*$IMG_FILE" | head -n 1 || true)
                if [[ -n "$qemu_pid" ]]; then
                    local pstat
                    pstat=$(ps -p "$qemu_pid" -o pid,%cpu,%mem,rss --no-headers 2>/dev/null | awk '{printf "PID: %s | CPU: %s%% | MEM: %s%% | RSS: %dMB", $1, $2, $3, $4/1024}')
                    box_row "$V" " ${G}▸${N} ${W}${pstat}${N}"
                fi
            else
                box_row "$V" " ${Y}▸${N} ${D}VM is stopped (${MEMORY}MB RAM | ${CPUS} CPUs | ${DISK_SIZE})${N}"
            fi
            local dsz
            dsz=$(du -h "$IMG_FILE" 2>/dev/null | awk '{print $1}')
            box_row "$V" " ${C}▸${N} ${D}Image Usage :${N} ${W}${dsz:-N/A}${N}"
            echo -e " ${V}╚${HR}╝${N}"
        fi
    }

    fix_vm_issues() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            display_header
            echo -e " ${Y}╔${HR}╗${N}"
            box_split "$Y" "${M}◈${N} ${W}${BOLD}FIX ISSUES: ${vm_name}${N}" "${D}Repair Tools${N}"
            echo -e " ${Y}╠${HR}╣${N}"
            box_row "$Y" " ${G}[1]${N} ${W}Remove lock files${N}"
            box_row "$Y" " ${C}[2]${N} ${W}Recreate seed image${N}"
            box_row "$Y" " ${B}[3]${N} ${W}Recreate configuration${N}"
            box_row "$Y" " ${R}[4]${N} ${W}Kill stuck processes${N}"
            box_divider "$Y"
            box_row "$Y" " ${D}[0]${N} ${D}Back${N}"
            echo -e " ${Y}╚${HR}╝${N}\n"

            read -rp "$(print_status "INPUT" "Enter your choice (0-4): ")" fix_choice
            case "$fix_choice" in
                1) rm -f "${IMG_FILE}.lock" "${IMG_FILE}"*.lock 2>/dev/null || true; print_status "SUCCESS" "Lock files removed" ;;
                2) rm -f "$SEED_FILE"; setup_vm_image ;;
                3) save_vm_config ;;
                4) pkill -9 -f "qemu-system.*$IMG_FILE" 2>/dev/null || true; print_status "SUCCESS" "Stuck processes terminated" ;;
                0|"") return 0 ;;
                *) print_status "ERROR" "Invalid selection" ;;
            esac
        fi
    }

    main_menu() {
        while true; do
            display_header

            local vms=() vm
            while IFS= read -r vm; do
                [[ -n "$vm" ]] && vms+=("$vm")
            done < <(get_vm_list)
            local vm_count=${#vms[@]}

            if ((vm_count > 0)); then
                echo -e " ${V}╔${HR}╗${N}"
                box_split "$V" "${M}◈${N} ${W}${BOLD}EXISTING VIRTUAL MACHINES${N}" "${D}Total: ${vm_count}${N}"
                echo -e " ${V}╠${HR}╣${N}"
                local i st
                for i in "${!vms[@]}"; do
                    is_vm_running "${vms[$i]}" && st="${G}● RUNNING${N}" || st="${D}○ STOPPED${N}"
                    box_split "$V" " ${C}[$(printf '%2d' $((i+1)))]${N} ${W}${vms[$i]}${N}" "${st}"
                done
                echo -e " ${V}╚${HR}╝${N}\n"
            fi

            echo -e " ${C}╔${HR}╗${N}"
            box_split "$C" "${M}◈${N} ${W}${BOLD}MAIN MENU${N}" "${D}[ SPARK TECH | SKA ]${N}"
            echo -e " ${C}╠${HR}╣${N}"
            box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Create a new VM${N}" "${D}14 OS Cloud Images${N}"
            if ((vm_count > 0)); then
                box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start a VM${N}" "${D}Boot Selected VM${N}"
                box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop a VM${N}" "${D}Shutdown Selected VM${N}"
                box_split "$C" " ${C}${BOLD}[4]${N} ${C}▸${N} ${W}Show VM info${N}" "${D}Credentials & Specs${N}"
                box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Edit VM configuration${N}" "${D}RAM, CPU, Ports, Pass${N}"
                box_split "$C" " ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Delete a VM${N}" "${D}Remove Disk & Config${N}"
                box_split "$C" " ${V}${BOLD}[7]${N} ${V}▸${N} ${W}Resize VM disk${N}" "${D}Expand qcow2 Storage${N}"
                box_split "$C" " ${C}${BOLD}[8]${N} ${C}▸${N} ${W}Show VM performance${N}" "${D}CPU, RAM & Disk Stats${N}"
                box_split "$C" " ${Y}${BOLD}[9]${N} ${Y}▸${N} ${W}Fix VM issues${N}" "${D}Locks, Seed & Processes${N}"
            fi
            box_divider "$C"
            box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Development Menu${N}" "${D}Return${N}"
            echo -e " ${C}╚${HR}╝${N}\n"

            echo -e " ${C}╔═[${M}${BOLD}VM-1 KVM${N}${C}]═[${D}SELECT 0-9${C}]${N}"
            echo -ne " ${C}╚═${M}❯ ${W}"
            read -r choice
            printf "${N}"

            case "$choice" in
                1) create_new_vm ;;
                2|3|4|5|6|7|8|9)
                    if ((vm_count == 0)); then
                        print_status "ERROR" "No VMs found! Create one first."
                    else
                        read -rp "$(print_status "INPUT" "Enter VM number (1-${vm_count}): ")" vm_num
                        if [[ "$vm_num" =~ ^[0-9]+$ ]] && ((vm_num >= 1 && vm_num <= vm_count)); then
                            local sel="${vms[$((vm_num-1))]}"
                            case "$choice" in
                                2) start_vm "$sel" ;;
                                3) stop_vm "$sel" ;;
                                4) show_vm_info "$sel" ;;
                                5) edit_vm_config "$sel" ;;
                                6) delete_vm "$sel" ;;
                                7) resize_vm_disk "$sel" ;;
                                8) show_vm_performance "$sel" ;;
                                9) fix_vm_issues "$sel" ;;
                            esac
                        else
                            print_status "ERROR" "Invalid VM number"
                        fi
                    fi
                    ;;
                0|q|Q|exit)
                    exit 0
                    ;;
                *)
                    print_status "ERROR" "Invalid option"
                    ;;
            esac
            echo ""
            read -rp " Press Enter to continue..."
        done
    }

    OS_KEYS=(
        "Ubuntu 18.04 LTS" "Ubuntu 20.04 LTS" "Ubuntu 22.04 LTS" "Ubuntu 24.04 LTS"
        "Debian 10 (Buster)" "Debian 11 (Bullseye)" "Debian 12 (Bookworm)" "Debian 13 (Trixie)"
        "Fedora 40" "Fedora 39" "CentOS Stream 9" "AlmaLinux 9" "Rocky Linux 9" "Proxmox VE 8"
    )

    declare -A OS_OPTIONS=(
        ["Ubuntu 18.04 LTS"]="ubuntu|bionic|https://cloud-images.ubuntu.com/bionic/current/bionic-server-cloudimg-amd64.img|ubuntu18|ubuntu|ubuntu"
        ["Ubuntu 20.04 LTS"]="ubuntu|focal|https://cloud-images.ubuntu.com/focal/current/focal-server-cloudimg-amd64.img|ubuntu20|ubuntu|ubuntu"
        ["Ubuntu 22.04 LTS"]="ubuntu|jammy|https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img|ubuntu22|ubuntu|ubuntu"
        ["Ubuntu 24.04 LTS"]="ubuntu|noble|https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img|ubuntu24|ubuntu|ubuntu"
        ["Debian 10 (Buster)"]="debian|buster|https://cloud.debian.org/images/cloud/buster/latest/debian-10-generic-amd64.qcow2|debian10|debian|debian"
        ["Debian 11 (Bullseye)"]="debian|bullseye|https://cloud.debian.org/images/cloud/bullseye/latest/debian-11-generic-amd64.qcow2|debian11|debian|debian"
        ["Debian 12 (Bookworm)"]="debian|bookworm|https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-generic-amd64.qcow2|debian12|debian|debian"
        ["Debian 13 (Trixie)"]="debian|trixie|https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2|debian13|debian|debian"
        ["Fedora 40"]="fedora|40|https://download.fedoraproject.org/pub/fedora/linux/releases/40/Cloud/x86_64/images/Fedora-Cloud-Base-40-1.14.x86_64.qcow2|fedora40|fedora|fedora"
        ["Fedora 39"]="fedora|39|https://download.fedoraproject.org/pub/fedora/linux/releases/39/Cloud/x86_64/images/Fedora-Cloud-Base-39-1.5.x86_64.qcow2|fedora39|fedora|fedora"
        ["CentOS Stream 9"]="centos|stream9|https://cloud.centos.org/centos/9-stream/x86_64/images/CentOS-Stream-GenericCloud-9-latest.x86_64.qcow2|centos9|centos|centos"
        ["AlmaLinux 9"]="almalinux|9|https://repo.almalinux.org/almalinux/9/cloud/x86_64/images/AlmaLinux-9-GenericCloud-latest.x86_64.qcow2|almalinux9|alma|alma"
        ["Rocky Linux 9"]="rockylinux|9|https://download.rockylinux.org/pub/rocky/9/images/x86_64/Rocky-9-GenericCloud.latest.x86_64.qcow2|rocky9|rocky|rocky"
        ["Proxmox VE 8"]="proxmox|8|https://enterprise.proxmox.com/iso/proxmox-ve_8.4-1.iso|proxmox8|proxmox|proxmox"
    )

    check_dependencies
    mkdir -p "$VM_DIR"
    main_menu

)

# ==============================================================================
# EMBEDDED MODULE: [3] VM 2 — PURE QEMU / NO-KVM MANAGER (Runs in isolated subshell)
# ==============================================================================
run_vm2_nokvm() (

    VM_DIR="${VM_DIR:-$HOME/vms}"

    cleanup_vm() {
        printf "\e[?25h\e[0m"
        rm -f "$VM_DIR/.user-data.$$" "$VM_DIR/.meta-data.$$"
    }
    trap 'cleanup_vm; echo ""; exit 0' INT TERM
    trap 'cleanup_vm' EXIT

    display_header() {
        clear
        refresh_box_dims
        local mem_str cpu_cnt
        mem_str=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$3); gsub(/i/,"",$2); print $3"/"$2}')
        cpu_cnt=$(nproc 2>/dev/null || echo 1)

        echo ""
        echo -e " ${M}╔${HR}╗${N}"
        box_empty "$M"
        if ((INNER_W >= 38)); then
            box_center "$M" "${C}${BOLD}█▀█ █ █ █▄ █   █ █ █▄ ▄█   ▀█▀${N}"
            box_center "$M" "${V}${BOLD}█▀▄ █ █ █ ▀█   ▀▄▀ █ ▀ █   ▄▀ ${N}"
            box_center "$M" "${B}${BOLD}▀ ▀ ▀▀▀ ▀  ▀    ▀  ▀   ▀   ▀▀▀${N}"
        else
            box_center "$M" "${C}${BOLD}VM-2 NO-KVM${N} ${D}|${N} ${Y}${BOLD}SKA${N}"
        fi
        box_empty "$M"
        echo -e " ${M}╠${HR}╣${N}"
        box_center "$M" "${Y}● PURE QEMU (NO-KVM)${N} ${D}|${N} ${C}${mem_str:-N/A}${N} ${D}|${N} ${C}${cpu_cnt} vCPU${N} ${D}|${N} ${M}SPARK TECH | SKA${N}"
        echo -e " ${M}╚${HR}╝${N}\n"
    }

    check_image_lock() {
        local img_file="$1" vm_name="$2"
        if command -v lsof >/dev/null 2>&1 && lsof "$img_file" 2>/dev/null | grep -q qemu-system; then
            print_status "WARN" "Image file $img_file is already in use by another QEMU process"
            local pid
            pid=$(lsof "$img_file" 2>/dev/null | grep qemu-system | awk '{print $2}' | head -1)
            if [[ -n "$pid" ]]; then
                print_status "INFO" "Process ID using image: $pid"
                if ps -p "$pid" -o cmd= 2>/dev/null | grep -q "$vm_name"; then
                    read -rp "$(print_status "INPUT" "Kill existing process and restart? (y/N): ")" kill_choice
                    if [[ "$kill_choice" =~ ^[Yy]$ ]]; then
                        kill "$pid" 2>/dev/null || true
                        sleep 2
                        kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null || true
                        return 0
                    fi
                    return 1
                fi
                print_status "ERROR" "Another QEMU instance is using this image"
                return 1
            fi
            return 1
        fi

        local lock_file="${img_file}.lock"
        if [[ -f "$lock_file" ]]; then
            print_status "WARN" "Lock file found: $lock_file"
            read -rp "$(print_status "INPUT" "Remove lock file? (y/N): ")" remove_lock
            if [[ "$remove_lock" =~ ^[Yy]$ ]]; then
                rm -f "$lock_file"
                print_status "SUCCESS" "Removed lock file"
                return 0
            fi
            return 1
        fi
        return 0
    }

    validate_input() {
        local type="$1" value="$2"
        case "$type" in
            number)   [[ "$value" =~ ^[0-9]+$ && "$value" -gt 0 ]] || { print_status "ERROR" "Must be a positive number"; return 1; } ;;
            size)     [[ "$value" =~ ^[0-9]+[GgMm]$ ]] || { print_status "ERROR" "Must be a size with unit (e.g., 20G, 512M)"; return 1; } ;;
            port)     [[ "$value" =~ ^[0-9]+$ && "$value" -ge 23 && "$value" -le 65535 ]] || { print_status "ERROR" "Valid port required (23-65535)"; return 1; } ;;
            name)     [[ "$value" =~ ^[a-zA-Z0-9_-]+$ ]] || { print_status "ERROR" "Letters, numbers, hyphens, underscores only"; return 1; } ;;
            username) [[ "$value" =~ ^[a-z_][a-z0-9_-]*$ ]] || { print_status "ERROR" "Invalid Linux username"; return 1; } ;;
        esac
        return 0
    }

    check_dependencies() {
        local deps=("qemu-system-x86_64" "wget" "cloud-localds" "qemu-img" "openssl")
        local missing=() d
        for d in "${deps[@]}"; do
            command -v "$d" >/dev/null 2>&1 || missing+=("$d")
        done
        if ((${#missing[@]} > 0)); then
            display_header
            echo -e " ${R}╔${HR}╗${N}"
            box_center "$R" "${R}${BOLD}✕ MISSING DEPENDENCIES${N}"
            echo -e " ${R}╠${HR}╣${N}"
            box_row "$R" " ${D}Missing :${N} ${W}${missing[*]}${N}"
            box_row "$R" " ${D}Install :${N} ${C}sudo apt install qemu-system cloud-image-utils wget lsof openssl${N}"
            echo -e " ${R}╚${HR}╝${N}\n"
            exit 1
        fi
    }

    get_vm_list() {
        find "$VM_DIR" -maxdepth 1 -name "*.conf" -type f -exec basename {} .conf \; 2>/dev/null | sort
    }

    load_vm_config() {
        local vm_name="$1"
        local config_file="$VM_DIR/$vm_name.conf"
        if [[ -f "$config_file" ]]; then
            unset VM_NAME OS_TYPE CODENAME IMG_URL HOSTNAME USERNAME PASSWORD
            unset DISK_SIZE MEMORY CPUS SSH_PORT GUI_MODE PORT_FORWARDS IMG_FILE SEED_FILE CREATED
            # shellcheck disable=SC1090
            source "$config_file"
            return 0
        else
            print_status "ERROR" "Configuration for VM '$vm_name' not found"
            return 1
        fi
    }

    save_vm_config() {
        local config_file="$VM_DIR/$VM_NAME.conf"
        cat > "$config_file" <<EOF
VM_NAME="$VM_NAME"
OS_TYPE="$OS_TYPE"
CODENAME="$CODENAME"
IMG_URL="$IMG_URL"
HOSTNAME="$HOSTNAME"
USERNAME="$USERNAME"
PASSWORD="$PASSWORD"
DISK_SIZE="$DISK_SIZE"
MEMORY="$MEMORY"
CPUS="$CPUS"
SSH_PORT="$SSH_PORT"
GUI_MODE="$GUI_MODE"
PORT_FORWARDS="$PORT_FORWARDS"
IMG_FILE="$IMG_FILE"
SEED_FILE="$SEED_FILE"
CREATED="$CREATED"
EOF
        chmod 600 "$config_file"
        print_status "SUCCESS" "Configuration saved to $config_file"
    }

    is_vm_running() {
        local vm_name="$1"
        if pgrep -f "qemu-system.*$vm_name" >/dev/null 2>&1; then
            return 0
        fi
        if load_vm_config "$vm_name" 2>/dev/null; then
            if [[ -n "${IMG_FILE:-}" ]] && pgrep -f "qemu-system.*$IMG_FILE" >/dev/null 2>&1; then
                return 0
            fi
        fi
        return 1
    }

    setup_vm_image() {
        print_status "INFO" "Downloading and preparing image..."
        mkdir -p "$VM_DIR"

        if [[ -f "$IMG_FILE" ]]; then
            print_status "INFO" "Image file already exists. Skipping download."
        else
            print_status "INFO" "Downloading from $IMG_URL..."
            if ! wget --progress=bar:force "$IMG_URL" -O "$IMG_FILE.tmp"; then
                print_status "ERROR" "Failed to download image from $IMG_URL"
                rm -f "$IMG_FILE.tmp"
                return 1
            fi
            mv "$IMG_FILE.tmp" "$IMG_FILE"
        fi

        if ! qemu-img resize "$IMG_FILE" "$DISK_SIZE" 2>/dev/null; then
            print_status "WARN" "Could not resize image directly — continuing with original image size."
        fi

        local ud="$VM_DIR/.user-data.$$"
        local md="$VM_DIR/.meta-data.$$"
        cat > "$ud" <<EOF
#cloud-config
hostname: $HOSTNAME
ssh_pwauth: true
disable_root: false
users:
  - name: $USERNAME
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    lock_passwd: false
    password: $(openssl passwd -6 "$PASSWORD" | tr -d '\n')
chpasswd:
  list: |
    root:$PASSWORD
    $USERNAME:$PASSWORD
  expire: false
runcmd:
  - sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
  - sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
  - systemctl restart sshd || systemctl restart ssh || true
EOF

        cat > "$md" <<EOF
instance-id: iid-$VM_NAME
local-hostname: $HOSTNAME
EOF

        if ! cloud-localds "$SEED_FILE" "$ud" "$md"; then
            print_status "ERROR" "Failed to create cloud-init seed image"
            rm -f "$ud" "$md"
            return 1
        fi
        rm -f "$ud" "$md"

        echo ""
        echo -e " ${G}╔${HR}╗${N}"
        box_center "$G" "${G}${BOLD}✓ VM '${VM_NAME}' CREATED SUCCESSFULLY${N}"
        echo -e " ${G}╠${HR}╣${N}"
        box_row "$G" " ${C}▸${N} ${D}Login :${N} ${W}${USERNAME}${N} ${D}/${N} ${Y}${PASSWORD}${N}"
        box_row "$G" " ${C}▸${N} ${D}SSH   :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@localhost${N}"
        echo -e " ${G}╚${HR}╝${N}"
    }

    create_new_vm() {
        display_header
        echo -e " ${C}╔${HR}╗${N}"
        box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT OPERATING SYSTEM${N}" "${D}1-${#OS_KEYS[@]}${N}"
        echo -e " ${C}╠${HR}╣${N}"
        local i
        for i in "${!OS_KEYS[@]}"; do
            box_row "$C" " ${G}${BOLD}[$(printf '%2d' $((i+1)))]${N} ${W}${OS_KEYS[$i]}${N}"
        done
        echo -e " ${C}╚${HR}╝${N}\n"

        while true; do
            read -rp "$(print_status "INPUT" "Enter your choice (1-${#OS_KEYS[@]}): ")" choice
            if [[ "$choice" =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= ${#OS_KEYS[@]})); then
                local os="${OS_KEYS[$((choice-1))]}"
                IFS='|' read -r OS_TYPE CODENAME IMG_URL DEFAULT_HOSTNAME DEFAULT_USERNAME DEFAULT_PASSWORD <<< "${OS_OPTIONS[$os]}"
                break
            else
                print_status "ERROR" "Invalid selection. Try again."
            fi
        done

        while true; do
            read -rp "$(print_status "INPUT" "VM name [Default: $DEFAULT_HOSTNAME]: ")" VM_NAME
            VM_NAME="${VM_NAME:-$DEFAULT_HOSTNAME}"
            if validate_input "name" "$VM_NAME"; then
                if [[ -f "$VM_DIR/$VM_NAME.conf" ]]; then
                    print_status "ERROR" "VM '$VM_NAME' already exists"
                else
                    break
                fi
            fi
        done

        while true; do
            read -rp "$(print_status "INPUT" "Hostname [Default: $VM_NAME]: ")" HOSTNAME
            HOSTNAME="${HOSTNAME:-$VM_NAME}"
            validate_input "name" "$HOSTNAME" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "Username [Default: $DEFAULT_USERNAME]: ")" USERNAME
            USERNAME="${USERNAME:-$DEFAULT_USERNAME}"
            validate_input "username" "$USERNAME" && break
        done

        while true; do
            read -rsp "$(print_status "INPUT" "Password [Default: $DEFAULT_PASSWORD]: ")" PASSWORD
            PASSWORD="${PASSWORD:-$DEFAULT_PASSWORD}"
            echo ""
            [[ -n "$PASSWORD" ]] && break || print_status "ERROR" "Password cannot be empty"
        done

        while true; do
            read -rp "$(print_status "INPUT" "Disk size [Default: 20G]: ")" DISK_SIZE
            DISK_SIZE="${DISK_SIZE:-20G}"
            validate_input "size" "$DISK_SIZE" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "Memory in MB [Default: 2048]: ")" MEMORY
            MEMORY="${MEMORY:-2048}"
            validate_input "number" "$MEMORY" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "Number of CPUs [Default: 2]: ")" CPUS
            CPUS="${CPUS:-2}"
            validate_input "number" "$CPUS" && break
        done

        while true; do
            read -rp "$(print_status "INPUT" "SSH Port [Default: 2222]: ")" SSH_PORT
            SSH_PORT="${SSH_PORT:-2222}"
            if validate_input "port" "$SSH_PORT"; then
                if ss -tln 2>/dev/null | grep -q ":$SSH_PORT "; then
                    print_status "ERROR" "Port $SSH_PORT is already in use"
                else
                    break
                fi
            fi
        done

        while true; do
            read -rp "$(print_status "INPUT" "Enable GUI mode? (y/n) [Default: n]: ")" gui_input
            GUI_MODE=false
            gui_input="${gui_input:-n}"
            if [[ "$gui_input" =~ ^[Yy]$ ]]; then
                GUI_MODE=true; break
            elif [[ "$gui_input" =~ ^[Nn]$ ]]; then
                break
            else
                print_status "ERROR" "Please answer y or n"
            fi
        done

        read -rp "$(print_status "INPUT" "Additional port forwards (e.g. 8080:80, blank=none): ")" PORT_FORWARDS

        IMG_FILE="$VM_DIR/$VM_NAME.img"
        SEED_FILE="$VM_DIR/$VM_NAME-seed.iso"
        CREATED="$(date '+%Y-%m-%d %H:%M:%S')"

        setup_vm_image && save_vm_config
    }

    start_vm() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            if ! check_image_lock "$IMG_FILE" "$vm_name"; then
                print_status "ERROR" "Cannot start VM: Image file is locked"
                read -rp "$(print_status "INPUT" "Force kill QEMU processes using this image? (y/N): ")" force_kill
                if [[ "$force_kill" =~ ^[Yy]$ ]]; then
                    pkill -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                    sleep 2
                    pgrep -f "qemu-system.*$IMG_FILE" >/dev/null 2>&1 && pkill -9 -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                    rm -f "${IMG_FILE}.lock" 2>/dev/null || true
                else
                    return 1
                fi
            fi

            if is_vm_running "$vm_name"; then
                print_status "WARN" "VM '$vm_name' is already running"
                read -rp "$(print_status "INPUT" "Stop and restart? (y/N): ")" restart_choice
                if [[ "$restart_choice" =~ ^[Yy]$ ]]; then
                    stop_vm "$vm_name"
                    sleep 2
                else
                    return 1
                fi
            fi

            if [[ ! -f "$IMG_FILE" ]]; then
                print_status "ERROR" "VM image file not found: $IMG_FILE"
                return 1
            fi
            if [[ ! -f "$SEED_FILE" ]]; then
                print_status "WARN" "Seed file not found, recreating..."
                setup_vm_image || return 1
            fi

            local net_cfg="user,id=n0,hostfwd=tcp::$SSH_PORT-:22"
            if [[ -n "$PORT_FORWARDS" ]]; then
                local forwards forward host_port guest_port
                IFS=',' read -ra forwards <<< "$PORT_FORWARDS"
                for forward in "${forwards[@]}"; do
                    forward=$(echo "$forward" | xargs)
                    if [[ "$forward" =~ ^([0-9]+):([0-9]+)$ ]]; then
                        host_port="${BASH_REMATCH[1]}"
                        guest_port="${BASH_REMATCH[2]}"
                        net_cfg+=",hostfwd=tcp::$host_port-:$guest_port"
                    fi
                done
            fi

        local qemu_cmd=(
            qemu-system-x86_64
            -m "$MEMORY"
            -smp "$CPUS"
            -cpu qemu64
            -machine type=pc,accel=tcg
            -drive "file=$IMG_FILE,format=qcow2,if=virtio"
            -drive "file=$SEED_FILE,format=raw,if=virtio"
            -boot order=c
            -device virtio-net-pci,netdev=n0
            -netdev "$net_cfg"
        )

            if [[ "$GUI_MODE" == true ]]; then
                qemu_cmd+=(-vga virtio -display gtk,gl=on)
                print_status "INFO" "Starting in GUI mode..."
            else
                qemu_cmd+=(-nographic -serial mon:stdio)
                print_status "INFO" "Starting in console mode (Press Ctrl+A then X to exit)"
            fi

        qemu_cmd+=(
            -device virtio-balloon-pci
            -object rng-random,filename=/dev/urandom,id=rng0
            -device virtio-rng-pci,rng=rng0
            -no-hpet
            -rtc base=utc,clock=host
        )

            echo ""
            print_status "INFO" "Starting VM: $vm_name (${MEMORY}MB RAM, ${CPUS} CPUs, ${DISK_SIZE})"
            print_status "WARN" "Running in pure software emulation mode (No KVM / TCG)"
            print_status "INFO" "SSH: ssh -p $SSH_PORT $USERNAME@localhost  |  Pass: $PASSWORD"
            echo ""

            if ! "${qemu_cmd[@]}"; then
                print_status "ERROR" "Failed to start VM."
                rm -f "${IMG_FILE}.lock" 2>/dev/null || true
                return 1
            fi
            print_status "INFO" "VM $vm_name has been shut down"
        fi
    }

    stop_vm() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            if is_vm_running "$vm_name"; then
                print_status "INFO" "Stopping VM: $vm_name"
                pkill -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                sleep 2
                if is_vm_running "$vm_name"; then
                    print_status "WARN" "Forcing termination..."
                    pkill -9 -f "qemu-system.*$IMG_FILE" 2>/dev/null || true
                    sleep 1
                fi
                rm -f "${IMG_FILE}.lock" 2>/dev/null || true
                print_status "SUCCESS" "VM $vm_name stopped"
            else
                print_status "INFO" "VM $vm_name is not running"
                rm -f "${IMG_FILE}.lock" 2>/dev/null || true
            fi
        fi
    }

    show_vm_info() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            display_header
            local st lock_st
            is_vm_running "$vm_name" && st="${G}● RUNNING${N}" || st="${D}○ STOPPED${N}"
            check_image_lock "$IMG_FILE" "$vm_name" >/dev/null 2>&1 && lock_st="${G}Unlocked${N}" || lock_st="${Y}Locked${N}"

            echo -e " ${V}╔${HR}╗${N}"
            box_split "$V" "${M}◈${N} ${W}${BOLD}VM INFO: ${vm_name}${N}" "${st}"
            echo -e " ${V}╠${HR}╣${N}"
            box_row "$V" " ${D}OS        :${N} ${W}${OS_TYPE} (${CODENAME})${N}"
            box_row "$V" " ${D}Hostname  :${N} ${W}${HOSTNAME}${N}"
            box_row "$V" " ${D}Login     :${N} ${C}${USERNAME}${N} ${D}/${N} ${Y}${PASSWORD}${N}"
            box_row "$V" " ${D}SSH       :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@localhost${N}"
            box_row "$V" " ${D}Specs     :${N} ${C}${MEMORY}MB RAM${N} ${D}|${N} ${C}${CPUS} CPUs${N} ${D}|${N} ${Y}${DISK_SIZE}${N}"
            box_row "$V" " ${D}GUI Mode  :${N} ${W}${GUI_MODE}${N}  ${D}|  Forwards:${N} ${W}${PORT_FORWARDS:-None}${N}"
            box_row "$V" " ${D}Image     :${N} ${D}${IMG_FILE} (${lock_st}${D})${N}"
            box_row "$V" " ${D}Created   :${N} ${D}${CREATED}${N}"
            echo -e " ${V}╚${HR}╝${N}"
        fi
    }

    edit_vm_config() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            while true; do
                display_header
                echo -e " ${C}╔${HR}╗${N}"
                box_split "$C" "${M}◈${N} ${W}${BOLD}EDIT VM: ${vm_name}${N}" "${D}Select 0-9${N}"
                echo -e " ${C}╠${HR}╣${N}"
                box_split "$C" " ${G}[1]${N} ${W}Hostname${N}" "${D}${HOSTNAME}${N}"
                box_split "$C" " ${G}[2]${N} ${W}Username${N}" "${D}${USERNAME}${N}"
                box_split "$C" " ${G}[3]${N} ${W}Password${N}" "${D}******${N}"
                box_split "$C" " ${C}[4]${N} ${W}SSH Port${N}" "${D}${SSH_PORT}${N}"
                box_split "$C" " ${C}[5]${N} ${W}GUI Mode${N}" "${D}${GUI_MODE}${N}"
                box_split "$C" " ${C}[6]${N} ${W}Port Forwards${N}" "${D}${PORT_FORWARDS:-None}${N}"
                box_split "$C" " ${Y}[7]${N} ${W}Memory (RAM)${N}" "${D}${MEMORY} MB${N}"
                box_split "$C" " ${Y}[8]${N} ${W}CPU Count${N}" "${D}${CPUS}${N}"
                box_split "$C" " ${Y}[9]${N} ${W}Disk Size${N}" "${D}${DISK_SIZE}${N}"
                box_divider "$C"
                box_split "$C" " ${D}[0]${N} ${D}Back to Main Menu${N}" "${D}Return${N}"
                echo -e " ${C}╚${HR}╝${N}\n"

                read -rp "$(print_status "INPUT" "Enter your choice (0-9): ")" edit_choice
                case "$edit_choice" in
                    1) read -rp "$(print_status "INPUT" "New hostname [$HOSTNAME]: ")" v; [[ -n "$v" ]] && validate_input name "$v" && HOSTNAME="$v" ;;
                    2) read -rp "$(print_status "INPUT" "New username [$USERNAME]: ")" v; [[ -n "$v" ]] && validate_input username "$v" && USERNAME="$v" ;;
                    3) read -rsp "$(print_status "INPUT" "New password: ")" v; echo ""; [[ -n "$v" ]] && PASSWORD="$v" ;;
                    4) read -rp "$(print_status "INPUT" "New SSH port [$SSH_PORT]: ")" v; [[ -n "$v" ]] && validate_input port "$v" && SSH_PORT="$v" ;;
                    5) read -rp "$(print_status "INPUT" "Enable GUI? (y/n) [$GUI_MODE]: ")" v; [[ "$v" =~ ^[Yy]$ ]] && GUI_MODE=true; [[ "$v" =~ ^[Nn]$ ]] && GUI_MODE=false ;;
                    6) read -rp "$(print_status "INPUT" "Port forwards [${PORT_FORWARDS:-None}]: ")" v; PORT_FORWARDS="$v" ;;
                    7) read -rp "$(print_status "INPUT" "Memory MB [$MEMORY]: ")" v; [[ -n "$v" ]] && validate_input number "$v" && MEMORY="$v" ;;
                    8) read -rp "$(print_status "INPUT" "CPU count [$CPUS]: ")" v; [[ -n "$v" ]] && validate_input number "$v" && CPUS="$v" ;;
                    9) read -rp "$(print_status "INPUT" "Disk size [$DISK_SIZE]: ")" v; [[ -n "$v" ]] && validate_input size "$v" && DISK_SIZE="$v" ;;
                    0|"") return 0 ;;
                    *) print_status "ERROR" "Invalid selection"; sleep 1; continue ;;
                esac

                if [[ "$edit_choice" =~ ^[123]$ ]]; then
                    setup_vm_image
                fi
                save_vm_config
                read -rp "$(print_status "INPUT" "Continue editing? (y/N): ")" cont
                [[ ! "$cont" =~ ^[Yy]$ ]] && break
            done
        fi
    }

    delete_vm() {
        local vm_name="$1"
        print_status "WARN" "This will permanently delete VM '$vm_name' and all its data!"
        read -rp "$(print_status "INPUT" "Are you sure? (y/N): ")" confirm
        if [[ "$confirm" =~ ^[Yy]$ ]]; then
            if load_vm_config "$vm_name"; then
                is_vm_running "$vm_name" && stop_vm "$vm_name"
                rm -f "$IMG_FILE" "$SEED_FILE" "$VM_DIR/$vm_name.conf" "${IMG_FILE}.lock" 2>/dev/null || true
                print_status "SUCCESS" "VM '$vm_name' deleted"
            fi
        else
            print_status "INFO" "Deletion cancelled"
        fi
    }

    resize_vm_disk() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            if is_vm_running "$vm_name"; then
                print_status "ERROR" "Stop VM '$vm_name' before resizing disk."
                return 1
            fi
            print_status "INFO" "Current disk size: $DISK_SIZE"
            read -rp "$(print_status "INPUT" "New disk size (e.g. 50G): ")" new_disk_size
            validate_input "size" "$new_disk_size" || return 1
            if qemu-img resize "$IMG_FILE" "$new_disk_size"; then
                DISK_SIZE="$new_disk_size"
                save_vm_config
                print_status "SUCCESS" "Disk resized to $new_disk_size"
            else
                print_status "ERROR" "Failed to resize disk"
            fi
        fi
    }

    show_vm_performance() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            display_header
            echo -e " ${V}╔${HR}╗${N}"
            box_center "$V" "${W}${BOLD}PERFORMANCE METRICS: ${vm_name}${N}"
            echo -e " ${V}╠${HR}╣${N}"
            if is_vm_running "$vm_name"; then
                local qemu_pid
                qemu_pid=$(pgrep -f "qemu-system.*$IMG_FILE" | head -n 1 || true)
                if [[ -n "$qemu_pid" ]]; then
                    local pstat
                    pstat=$(ps -p "$qemu_pid" -o pid,%cpu,%mem,rss --no-headers 2>/dev/null | awk '{printf "PID: %s | CPU: %s%% | MEM: %s%% | RSS: %dMB", $1, $2, $3, $4/1024}')
                    box_row "$V" " ${G}▸${N} ${W}${pstat}${N}"
                fi
            else
                box_row "$V" " ${Y}▸${N} ${D}VM is stopped (${MEMORY}MB RAM | ${CPUS} CPUs | ${DISK_SIZE})${N}"
            fi
            local dsz
            dsz=$(du -h "$IMG_FILE" 2>/dev/null | awk '{print $1}')
            box_row "$V" " ${C}▸${N} ${D}Image Usage :${N} ${W}${dsz:-N/A}${N}"
            echo -e " ${V}╚${HR}╝${N}"
        fi
    }

    fix_vm_issues() {
        local vm_name="$1"
        if load_vm_config "$vm_name"; then
            display_header
            echo -e " ${Y}╔${HR}╗${N}"
            box_split "$Y" "${M}◈${N} ${W}${BOLD}FIX ISSUES: ${vm_name}${N}" "${D}Repair Tools${N}"
            echo -e " ${Y}╠${HR}╣${N}"
            box_row "$Y" " ${G}[1]${N} ${W}Remove lock files${N}"
            box_row "$Y" " ${C}[2]${N} ${W}Recreate seed image${N}"
            box_row "$Y" " ${B}[3]${N} ${W}Recreate configuration${N}"
            box_row "$Y" " ${R}[4]${N} ${W}Kill stuck processes${N}"
            box_divider "$Y"
            box_row "$Y" " ${D}[0]${N} ${D}Back${N}"
            echo -e " ${Y}╚${HR}╝${N}\n"

            read -rp "$(print_status "INPUT" "Enter your choice (0-4): ")" fix_choice
            case "$fix_choice" in
                1) rm -f "${IMG_FILE}.lock" "${IMG_FILE}"*.lock 2>/dev/null || true; print_status "SUCCESS" "Lock files removed" ;;
                2) rm -f "$SEED_FILE"; setup_vm_image ;;
                3) save_vm_config ;;
                4) pkill -9 -f "qemu-system.*$IMG_FILE" 2>/dev/null || true; print_status "SUCCESS" "Stuck processes terminated" ;;
                0|"") return 0 ;;
                *) print_status "ERROR" "Invalid selection" ;;
            esac
        fi
    }

    main_menu() {
        while true; do
            display_header

            local vms=() vm
            while IFS= read -r vm; do
                [[ -n "$vm" ]] && vms+=("$vm")
            done < <(get_vm_list)
            local vm_count=${#vms[@]}

            if ((vm_count > 0)); then
                echo -e " ${V}╔${HR}╗${N}"
                box_split "$V" "${M}◈${N} ${W}${BOLD}EXISTING VIRTUAL MACHINES${N}" "${D}Total: ${vm_count}${N}"
                echo -e " ${V}╠${HR}╣${N}"
                local i st
                for i in "${!vms[@]}"; do
                    is_vm_running "${vms[$i]}" && st="${G}● RUNNING${N}" || st="${D}○ STOPPED${N}"
                    box_split "$V" " ${C}[$(printf '%2d' $((i+1)))]${N} ${W}${vms[$i]}${N}" "${st}"
                done
                echo -e " ${V}╚${HR}╝${N}\n"
            fi

            echo -e " ${C}╔${HR}╗${N}"
            box_split "$C" "${M}◈${N} ${W}${BOLD}MAIN MENU${N}" "${D}[ SPARK TECH | SKA ]${N}"
            echo -e " ${C}╠${HR}╣${N}"
            box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Create a new VM${N}" "${D}14 OS Cloud Images${N}"
            if ((vm_count > 0)); then
                box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start a VM${N}" "${D}Boot Selected VM${N}"
                box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop a VM${N}" "${D}Shutdown Selected VM${N}"
                box_split "$C" " ${C}${BOLD}[4]${N} ${C}▸${N} ${W}Show VM info${N}" "${D}Credentials & Specs${N}"
                box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Edit VM configuration${N}" "${D}RAM, CPU, Ports, Pass${N}"
                box_split "$C" " ${R}${BOLD}[6]${N} ${R}▸${N} ${W}Delete a VM${N}" "${D}Remove Disk & Config${N}"
                box_split "$C" " ${V}${BOLD}[7]${N} ${V}▸${N} ${W}Resize VM disk${N}" "${D}Expand qcow2 Storage${N}"
                box_split "$C" " ${C}${BOLD}[8]${N} ${C}▸${N} ${W}Show VM performance${N}" "${D}CPU, RAM & Disk Stats${N}"
                box_split "$C" " ${Y}${BOLD}[9]${N} ${Y}▸${N} ${W}Fix VM issues${N}" "${D}Locks, Seed & Processes${N}"
            fi
            box_divider "$C"
            box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Development Menu${N}" "${D}Return${N}"
            echo -e " ${C}╚${HR}╝${N}\n"

            echo -e " ${C}╔═[${M}${BOLD}VM-2 NO-KVM${N}${C}]═[${D}SELECT 0-9${C}]${N}"
            echo -ne " ${C}╚═${M}❯ ${W}"
            read -r choice
            printf "${N}"

            case "$choice" in
                1) create_new_vm ;;
                2|3|4|5|6|7|8|9)
                    if ((vm_count == 0)); then
                        print_status "ERROR" "No VMs found! Create one first."
                    else
                        read -rp "$(print_status "INPUT" "Enter VM number (1-${vm_count}): ")" vm_num
                        if [[ "$vm_num" =~ ^[0-9]+$ ]] && ((vm_num >= 1 && vm_num <= vm_count)); then
                            local sel="${vms[$((vm_num-1))]}"
                            case "$choice" in
                                2) start_vm "$sel" ;;
                                3) stop_vm "$sel" ;;
                                4) show_vm_info "$sel" ;;
                                5) edit_vm_config "$sel" ;;
                                6) delete_vm "$sel" ;;
                                7) resize_vm_disk "$sel" ;;
                                8) show_vm_performance "$sel" ;;
                                9) fix_vm_issues "$sel" ;;
                            esac
                        else
                            print_status "ERROR" "Invalid VM number"
                        fi
                    fi
                    ;;
                0|q|Q|exit)
                    exit 0
                    ;;
                *)
                    print_status "ERROR" "Invalid option"
                    ;;
            esac
            echo ""
            read -rp " Press Enter to continue..."
        done
    }

    OS_KEYS=(
        "Ubuntu 18.04 LTS" "Ubuntu 20.04 LTS" "Ubuntu 22.04 LTS" "Ubuntu 24.04 LTS"
        "Debian 10 (Buster)" "Debian 11 (Bullseye)" "Debian 12 (Bookworm)" "Debian 13 (Trixie)"
        "Fedora 40" "Fedora 39" "CentOS Stream 9" "AlmaLinux 9" "Rocky Linux 9" "Proxmox VE 8"
    )

    declare -A OS_OPTIONS=(
        ["Ubuntu 18.04 LTS"]="ubuntu|bionic|https://cloud-images.ubuntu.com/bionic/current/bionic-server-cloudimg-amd64.img|ubuntu18|ubuntu|ubuntu"
        ["Ubuntu 20.04 LTS"]="ubuntu|focal|https://cloud-images.ubuntu.com/focal/current/focal-server-cloudimg-amd64.img|ubuntu20|ubuntu|ubuntu"
        ["Ubuntu 22.04 LTS"]="ubuntu|jammy|https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img|ubuntu22|ubuntu|ubuntu"
        ["Ubuntu 24.04 LTS"]="ubuntu|noble|https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img|ubuntu24|ubuntu|ubuntu"
        ["Debian 10 (Buster)"]="debian|buster|https://cloud.debian.org/images/cloud/buster/latest/debian-10-generic-amd64.qcow2|debian10|debian|debian"
        ["Debian 11 (Bullseye)"]="debian|bullseye|https://cloud.debian.org/images/cloud/bullseye/latest/debian-11-generic-amd64.qcow2|debian11|debian|debian"
        ["Debian 12 (Bookworm)"]="debian|bookworm|https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-generic-amd64.qcow2|debian12|debian|debian"
        ["Debian 13 (Trixie)"]="debian|trixie|https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2|debian13|debian|debian"
        ["Fedora 40"]="fedora|40|https://download.fedoraproject.org/pub/fedora/linux/releases/40/Cloud/x86_64/images/Fedora-Cloud-Base-40-1.14.x86_64.qcow2|fedora40|fedora|fedora"
        ["Fedora 39"]="fedora|39|https://download.fedoraproject.org/pub/fedora/linux/releases/39/Cloud/x86_64/images/Fedora-Cloud-Base-39-1.5.x86_64.qcow2|fedora39|fedora|fedora"
        ["CentOS Stream 9"]="centos|stream9|https://cloud.centos.org/centos/9-stream/x86_64/images/CentOS-Stream-GenericCloud-9-latest.x86_64.qcow2|centos9|centos|centos"
        ["AlmaLinux 9"]="almalinux|9|https://repo.almalinux.org/almalinux/9/cloud/x86_64/images/AlmaLinux-9-GenericCloud-latest.x86_64.qcow2|almalinux9|alma|alma"
        ["Rocky Linux 9"]="rockylinux|9|https://download.rockylinux.org/pub/rocky/9/images/x86_64/Rocky-9-GenericCloud.latest.x86_64.qcow2|rocky9|rocky|rocky"
        ["Proxmox VE 8"]="proxmox|8|https://enterprise.proxmox.com/iso/proxmox-ve_8.4-1.iso|proxmox8|proxmox|proxmox"
    )

    check_dependencies
    mkdir -p "$VM_DIR"
    main_menu

)

# ==============================================================================
# EMBEDDED MODULE: [4] VM 3 — ALL SETUP + NOVNC MANAGER (Runs in isolated subshell)
# ==============================================================================
run_vm3_allsetup() (

    export PATH="$HOME/.local/bin:$PATH"
    VM_DIR="${VM_DIR:-$HOME/vms}"
    KVM_AVAILABLE=false

    cleanup_vm3() {
        printf "\e[?25h\e[0m"
        rm -f "$VM_DIR/.user-data.$$" "$VM_DIR/.meta-data.$$"
    }
    trap 'cleanup_vm3; echo ""; print_status "SUCCESS" "VMs & noVNC keep running in background."; exit 0' INT TERM
    trap 'cleanup_vm3' EXIT

    run_priv() {
        if [[ "$EUID" -eq 0 ]]; then "$@"
        elif command -v sudo >/dev/null 2>&1; then sudo "$@"
        else "$@"; fi
    }

    sed_escape() {
        printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
    }

    check_kvm_support() {
        if [[ -e /dev/kvm && -r /dev/kvm && -w /dev/kvm ]]; then
            if grep -qE 'vmx|svm' /proc/cpuinfo 2>/dev/null || [[ -c /dev/kvm ]]; then
                KVM_AVAILABLE=true
                return 0
            fi
        fi
        KVM_AVAILABLE=false
        return 1
    }

    display_header() {
        clear
        refresh_box_dims
        check_kvm_support || true

        local kvm_badge run_cnt tot_cnt mem_tot cpu_cnt
        if [[ "$KVM_AVAILABLE" == true ]]; then
            kvm_badge="${G}● KVM:ON${N}"
        else
            kvm_badge="${Y}○ KVM:OFF (TCG)${N}"
        fi
        run_cnt=$(pgrep -f "process=vm-" 2>/dev/null | wc -l || echo 0)
        tot_cnt=$(find "$VM_DIR" -maxdepth 1 -name "*.conf" 2>/dev/null | wc -l || echo 0)
        mem_tot=$(free -h 2>/dev/null | awk '/^Mem:/ {gsub(/i/,"",$2); print $2}' || echo "N/A")
        cpu_cnt=$(nproc 2>/dev/null || echo 1)

        echo ""
        echo -e " ${M}╔${HR}╗${N}"
        box_empty "$M"
        if ((INNER_W >= 40)); then
            box_center "$M" "${C}${BOLD}█▀█ █ █ █▄ █   █ █ █▄ ▄█   ▀▀█${N}"
            box_center "$M" "${V}${BOLD}█▀▄ █ █ █ ▀█   ▀▄▀ █ ▀ █    ▀▄${N}"
            box_center "$M" "${B}${BOLD}▀ ▀ ▀▀▀ ▀  ▀    ▀  ▀   ▀   ▀▀ ${N}"
        else
            box_center "$M" "${C}${BOLD}VM-3 ALL SETUP${N} ${D}|${N} ${Y}${BOLD}SKA${N}"
        fi
        box_empty "$M"
        echo -e " ${M}╠${HR}╣${N}"
        box_split "$M" " ${kvm_badge} ${D}|${N} ${G}${run_cnt}${N}${D}/${C}${tot_cnt} VMs${N}" "${C}RAM:${mem_tot}${N} ${D}|${N} ${C}${cpu_cnt}c${N}"
        echo -e " ${M}╚${HR}╝${N}\n"
    }

    validate_input() {
        local type="$1" val="$2"
        case "$type" in
            number)   [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] || { print_status "ERROR" "Must be a positive number"; return 1; } ;;
            size)     [[ "$val" =~ ^[0-9]+[GgMmTt]?$ ]] || { print_status "ERROR" "Use format like 20G, 512M, or 20"; return 1; } ;;
            port)     [[ "$val" =~ ^[0-9]+$ && "$val" -ge 1024 && "$val" -le 65535 ]] || { print_status "ERROR" "Port must be 1024-65535"; return 1; } ;;
            name)     [[ "$val" =~ ^[a-zA-Z0-9_-]+$ ]] || { print_status "ERROR" "Letters, numbers, hyphens, underscores only"; return 1; } ;;
            username) [[ "$val" =~ ^[a-z_][a-z0-9_-]*$ ]] || { print_status "ERROR" "Invalid Linux username"; return 1; } ;;
        esac
        return 0
    }

    normalize_disk_size() {
        [[ "$1" =~ ^[0-9]+$ ]] && echo "${1}G" || echo "${1^^}"
    }

    check_port_available() {
        local port="$1"
        if command -v ss >/dev/null 2>&1; then
            ss -tln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)" && return 1
        elif command -v netstat >/dev/null 2>&1; then
            netstat -tln 2>/dev/null | grep -qE "[:.]${port}([[:space:]]|$)" && return 1
        fi
        return 0
    }

    find_available_port() {
        local p="$1" max="$2"
        while ((p <= max)); do
            check_port_available "$p" && { echo "$p"; return 0; }
            ((p++))
        done
        echo "$1"
    }

    check_dependencies() {
        local deps=("qemu-system-x86_64" "wget" "cloud-localds" "qemu-img" "openssl")
        local missing=() d
        for d in "${deps[@]}"; do
            command -v "$d" >/dev/null 2>&1 || missing+=("$d")
        done
        if ((${#missing[@]} > 0)); then
            display_header
            echo -e " ${R}╔${HR}╗${N}"
            box_center "$R" "${R}${BOLD}✕ MISSING DEPENDENCIES${N}"
            echo -e " ${R}╠${HR}╣${N}"
            box_row "$R" " ${D}Missing :${N} ${W}${missing[*]}${N}"
            box_row "$R" " ${D}Install :${N} ${C}sudo apt install qemu-system cloud-image-utils wget openssl${N}"
            echo -e " ${R}╚${HR}╝${N}\n"
            exit 1
        fi
    }

    get_vm_list() {
        [[ -d "$VM_DIR" ]] || return 0
        find "$VM_DIR" -maxdepth 1 -name "*.conf" -type f -exec basename {} .conf \; 2>/dev/null | sort
    }

    load_vm_config() {
        local vm_name="$1"
        local cf="$VM_DIR/$vm_name.conf"
        [[ -f "$cf" ]] || { print_status "ERROR" "Config not found: $cf"; return 1; }

        unset VM_NAME OS_TYPE CODENAME IMG_URL HOSTNAME USERNAME PASSWORD
        unset DISK_SIZE MEMORY CPUS SSH_PORT GUI_MODE PORT_FORWARDS IMG_FILE SEED_FILE CREATED
        unset CPU_MODEL CUSTOM_CPU_STRING VNC_PORT NOVNC_PORT VNC_USERNAME VNC_PASSWORD
        unset SMBIOS_MANUFACTURER SMBIOS_PRODUCT SMBIOS_VERSION AUTOSTART

        # shellcheck disable=SC1090
        source "$cf" 2>/dev/null || return 1
        CPU_MODEL="${CPU_MODEL:-Host CPU (Passthrough)}"
        SMBIOS_MANUFACTURER="${SMBIOS_MANUFACTURER:-VM}"
        SMBIOS_PRODUCT="${SMBIOS_PRODUCT:-VM}"
        SMBIOS_VERSION="${SMBIOS_VERSION:-1.0}"
        AUTOSTART="${AUTOSTART:-false}"
        [[ -n "${CUSTOM_CPU_STRING:-}" && -z "${CPU_MODELS[$CPU_MODEL]:-}" ]] && CPU_MODELS["$CPU_MODEL"]="$CUSTOM_CPU_STRING"
        return 0
    }

    save_vm_config() {
        local cf="$VM_DIR/$VM_NAME.conf"
        local cpu_str="${CPU_MODELS[$CPU_MODEL]:-${CUSTOM_CPU_STRING:-host}}"
        cat > "$cf" <<EOF
VM_NAME="$VM_NAME"
OS_TYPE="$OS_TYPE"
CODENAME="$CODENAME"
IMG_URL="$IMG_URL"
HOSTNAME="$HOSTNAME"
USERNAME="$USERNAME"
PASSWORD="$PASSWORD"
DISK_SIZE="$DISK_SIZE"
MEMORY="$MEMORY"
CPUS="$CPUS"
SSH_PORT="$SSH_PORT"
GUI_MODE="${GUI_MODE:-false}"
VNC_PORT="${VNC_PORT:-}"
NOVNC_PORT="${NOVNC_PORT:-}"
VNC_USERNAME="${VNC_USERNAME:-}"
VNC_PASSWORD="${VNC_PASSWORD:-}"
PORT_FORWARDS="${PORT_FORWARDS:-}"
IMG_FILE="$IMG_FILE"
SEED_FILE="${SEED_FILE:-}"
CREATED="$CREATED"
CPU_MODEL="$CPU_MODEL"
CUSTOM_CPU_STRING="$cpu_str"
SMBIOS_MANUFACTURER="${SMBIOS_MANUFACTURER:-VM}"
SMBIOS_PRODUCT="${SMBIOS_PRODUCT:-VM}"
SMBIOS_VERSION="${SMBIOS_VERSION:-1.0}"
AUTOSTART="${AUTOSTART:-false}"
EOF
        chmod 600 "$cf"
        print_status "SUCCESS" "Configuration saved"
    }

    is_vm_running() {
        local vm_name="$1"
        local pid_file="$VM_DIR/pids/$vm_name.pid"
        if [[ -f "$pid_file" ]]; then
            local p
            p=$(cat "$pid_file" 2>/dev/null || true)
            [[ -n "$p" ]] && kill -0 "$p" 2>/dev/null && return 0
        fi
        pgrep -f "process=vm-${vm_name}" >/dev/null 2>&1 && return 0
        pgrep -f "qemu-system-x86_64.*${VM_DIR}/${vm_name}\.img" >/dev/null 2>&1 && return 0
        return 1
    }

    select_cpu_model() {
        echo ""
        echo -e " ${C}╔${HR}╗${N}"
        box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT CPU MODEL${N}" "${D}1-${#CPU_KEYS[@]}${N}"
        echo -e " ${C}╠${HR}╣${N}"
        local i
        for i in "${!CPU_KEYS[@]}"; do
            box_row "$C" " ${G}[$(printf '%2d' $((i+1)))]${N} ${W}${CPU_KEYS[$i]}${N}"
        done
        echo -e " ${C}╚${HR}╝${N}\n"

        read -rp "$(print_status "INPUT" "Select CPU model (1-${#CPU_KEYS[@]}) [Default: 1]: ")" cch
        cch="${cch:-1}"
        if [[ ! "$cch" =~ ^[0-9]+$ ]] || ((cch < 1 || cch > ${#CPU_KEYS[@]})); then
            cch=1
        fi
        CPU_MODEL="${CPU_KEYS[$((cch-1))]}"
        if [[ "$CPU_MODEL" == "Custom CPU Model" ]]; then
            read -rp "$(print_status "INPUT" "Enter custom QEMU -cpu string: ")" CUSTOM_CPU_STRING
            CUSTOM_CPU_STRING="${CUSTOM_CPU_STRING:-host}"
            read -rp "$(print_status "INPUT" "Friendly name [Default: Custom CPU]: ")" cname
            CPU_MODEL="${cname:-Custom CPU}"
            CPU_MODELS["$CPU_MODEL"]="$CUSTOM_CPU_STRING"
        else
            CUSTOM_CPU_STRING="${CPU_MODELS[$CPU_MODEL]}"
        fi
        print_status "SUCCESS" "Selected CPU: $CPU_MODEL"
    }

    setup_vm_image() {
        mkdir -p "$VM_DIR/.iso_cache" "$VM_DIR/pids" "$VM_DIR/logs" "$VM_DIR/monitors"
        local cache_file="$VM_DIR/.iso_cache/${OS_TYPE}-${CODENAME}.img"

        if [[ -f "$cache_file" ]]; then
            print_status "SUCCESS" "Using cached image: ${OS_TYPE}-${CODENAME}.img"
            [[ -f "$IMG_FILE" ]] || cp "$cache_file" "$IMG_FILE"
        else
            if [[ ! -f "$IMG_FILE" ]]; then
                print_status "INFO" "Downloading cloud image (cached for future VMs)..."
                if ! wget --progress=bar:force "$IMG_URL" -O "$IMG_FILE.tmp"; then
                    print_status "ERROR" "Failed to download image"
                    rm -f "$IMG_FILE.tmp"
                    return 1
                fi
                mv "$IMG_FILE.tmp" "$IMG_FILE"
                cp "$IMG_FILE" "$cache_file"
                print_status "SUCCESS" "Image downloaded & cached"
            fi
        fi

        qemu-img resize "$IMG_FILE" "$DISK_SIZE" >/dev/null 2>&1 || true

        local hashed_pw ud="$VM_DIR/.user-data.$$" md="$VM_DIR/.meta-data.$$"
        hashed_pw=$(openssl passwd -6 "$PASSWORD" 2>/dev/null | tr -d '\n')

        cat > "$ud" <<EOF
#cloud-config
hostname: $HOSTNAME
ssh_pwauth: true
disable_root: false
chpasswd:
  expire: false
  list: |
    root:$PASSWORD
    $USERNAME:$PASSWORD
runcmd:
  - sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
  - sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
  - systemctl restart sshd || systemctl restart ssh || true
users:
  - name: root
    lock_passwd: false
    hashed_passwd: $hashed_pw
  - name: $USERNAME
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    lock_passwd: false
    hashed_passwd: $hashed_pw
    groups: sudo,adm,dialout,cdrom,floppy,audio,dip,video,plugdev,netdev
EOF

        cat > "$md" <<EOF
instance-id: iid-$VM_NAME
local-hostname: $HOSTNAME
EOF

        cloud-localds "$SEED_FILE" "$ud" "$md" >/dev/null 2>&1 || { rm -f "$ud" "$md"; print_status "ERROR" "cloud-localds failed"; return 1; }
        rm -f "$ud" "$md"
        print_status "SUCCESS" "Cloud-init seed created"
    }

    setup_proxmox_vm() {
        mkdir -p "$VM_DIR/.iso_cache" "$VM_DIR/pids" "$VM_DIR/logs" "$VM_DIR/monitors"
        local cache_file="$VM_DIR/.iso_cache/proxmox-ve-8.iso"

        if [[ -f "$cache_file" ]]; then
            print_status "SUCCESS" "Using cached Proxmox ISO"
            [[ -f "$IMG_FILE" ]] || cp "$cache_file" "$IMG_FILE"
        else
            if [[ ! -f "$IMG_FILE" ]]; then
                print_status "INFO" "Downloading Proxmox VE 8 ISO (~1GB, cached for future VMs)..."
                if ! wget --progress=bar:force "$IMG_URL" -O "$IMG_FILE.tmp"; then
                    print_status "ERROR" "Failed to download Proxmox ISO"
                    rm -f "$IMG_FILE.tmp"
                    return 1
                fi
                mv "$IMG_FILE.tmp" "$IMG_FILE"
                cp "$IMG_FILE" "$cache_file"
                print_status "SUCCESS" "Proxmox ISO downloaded & cached"
            fi
        fi

        local pve_disk="$VM_DIR/$VM_NAME-disk.qcow2"
        [[ -f "$pve_disk" ]] || qemu-img create -f qcow2 "$pve_disk" "$DISK_SIZE" >/dev/null 2>&1
        SEED_FILE=""
        print_status "SUCCESS" "Proxmox disk created ($DISK_SIZE)"
    }

    install_novnc() {
        local novnc_dir="$VM_DIR/novnc"
        if ! command -v websockify >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/websockify" ]]; then
            print_status "INFO" "Installing websockify..."
            if command -v pip3 >/dev/null 2>&1; then
                pip3 install --user --break-system-packages websockify >/dev/null 2>&1 || pip3 install --user websockify >/dev/null 2>&1 || true
                export PATH="$HOME/.local/bin:$PATH"
            elif command -v apt-get >/dev/null 2>&1; then
                run_priv apt-get install -y -qq websockify >/dev/null 2>&1 || true
            fi
        fi

        if [[ ! -f "$novnc_dir/vnc.html" ]]; then
            print_status "INFO" "Downloading noVNC to $novnc_dir..."
            rm -rf "$novnc_dir"
            if command -v git >/dev/null 2>&1; then
                git clone --depth 1 https://github.com/novnc/noVNC.git "$novnc_dir" >/dev/null 2>&1 || return 1
            else
                local t="/tmp/novnc_$$.tar.gz"
                curl -fsSL "https://github.com/novnc/noVNC/archive/refs/tags/v1.4.0.tar.gz" -o "$t" || return 1
                mkdir -p "$novnc_dir"
                tar -xzf "$t" -C /tmp && cp -r /tmp/noVNC-1.4.0/* "$novnc_dir/" && rm -rf "$t" /tmp/noVNC-1.4.0
            fi
        fi

        if [[ -f "$novnc_dir/vnc.html" ]]; then
            print_status "SUCCESS" "noVNC & websockify ready ($novnc_dir)"
            return 0
        fi
        print_status "ERROR" "Failed to set up noVNC"
        return 1
    }

    create_vnc_control_panel() {
        local vm_name="$1"
        local web_dir="$VM_DIR/web/$vm_name"
        mkdir -p "$web_dir"

        local src="" d
        for d in "$VM_DIR/novnc" "$HOME/.novnc" "/usr/share/novnc"; do
            [[ -f "$d/vnc.html" ]] && { src="$d"; break; }
        done
        [[ -z "$src" ]] && return 1

        local item base
        for item in "$src"/*; do
            base=$(basename "$item")
            if [[ "$base" == "vnc.html" ]]; then
                cp "$item" "$web_dir/vnc_real.html" 2>/dev/null || true
            elif [[ ! -e "$web_dir/$base" ]]; then
                ln -sf "$item" "$web_dir/$base" 2>/dev/null || cp -r "$item" "$web_dir/$base" 2>/dev/null || true
            fi
        done

        local auth_enabled="false"
        [[ -n "${VNC_USERNAME:-}" && -n "${VNC_PASSWORD:-}" ]] && auth_enabled="true"

        cat > "$web_dir/auth.js" <<'EOFAUTH'
const AUTH_ENABLED = '__AUTH_ENABLED__';
const VNC_USERNAME = '__VNC_USER__';
const VNC_PASSWORD = '__VNC_PASS__';
function isAuthenticated() {
    if (AUTH_ENABLED !== 'true') return true;
    const raw = sessionStorage.getItem('vnc_auth');
    if (!raw) return false;
    try {
        const [u, p] = atob(raw).split(':');
        return u === VNC_USERNAME && p === VNC_PASSWORD;
    } catch { return false; }
}
function doLogin(u, p) {
    if (AUTH_ENABLED !== 'true' || (u === VNC_USERNAME && p === VNC_PASSWORD)) {
        sessionStorage.setItem('vnc_auth', btoa(u + ':' + p));
        return true;
    }
    return false;
}
function doLogout() { sessionStorage.clear(); window.location.replace('/login.html'); }
EOFAUTH

        cat > "$web_dir/login.html" <<'EOFLOGIN'
<!DOCTYPE html>
<html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>VNC Login - __VM_NAME__</title><script src="/auth.js"></script>
<style>
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#0b1020;color:#e5e7eb;font-family:system-ui,sans-serif}
.card{background:rgba(17,24,39,.9);border:1px solid rgba(56,189,248,.4);box-shadow:0 0 30px rgba(139,92,246,.25);border-radius:16px;padding:32px;width:90%;max-width:360px}
h2{margin:0 0 6px;text-align:center;color:#38bdf8}.sub{text-align:center;color:#a78bfa;margin-bottom:20px;font-size:14px}
input{width:100%;box-sizing:border-box;padding:12px;margin:8px 0 14px;border-radius:8px;border:1px solid #334155;background:#0f172a;color:#fff}
button{width:100%;padding:12px;border:0;border-radius:8px;background:linear-gradient(135deg,#06b6d4,#8b5cf6);color:#fff;font-weight:700;cursor:pointer}
.err{display:none;background:#450a0a;color:#fca5a5;padding:10px;border-radius:8px;text-align:center;margin-bottom:12px}
.ft{margin-top:16px;text-align:center;font-size:12px;color:#64748b}
</style></head><body><div class="card">
<h2>VNC Authentication</h2><div class="sub">__VM_NAME__</div>
<div class="err" id="err">Invalid username or password</div>
<form onsubmit="return go(event)">
<label>Username</label><input id="u" required autofocus>
<label>Password</label><input id="p" type="password" required>
<button type="submit">Access VNC Console</button></form>
<div class="ft">SPARK TECH | SKA</div></div>
<script>
if(isAuthenticated()) window.location.replace('/vnc.html');
function go(e){e.preventDefault();if(doLogin(u.value,p.value)){window.location.replace('/vnc.html');}else{err.style.display='block';p.value='';}return false;}
</script></body></html>
EOFLOGIN

        cat > "$web_dir/vnc.html" <<'EOFVNC'
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>VNC - __VM_NAME__</title><script src="/auth.js"></script>
<script>if(!isAuthenticated()) window.location.replace('/login.html');</script></head>
<body style="margin:0;background:#0b1020;overflow:hidden">
<iframe id="f" style="width:100%;height:100vh;border:0"></iframe>
<script>if(isAuthenticated()) f.src='/vnc_real.html?autoconnect=true&resize=scale';</script>
</body></html>
EOFVNC

        cp "$web_dir/vnc.html" "$web_dir/index.html"

        local e_vm e_en e_u e_p f
        e_vm=$(sed_escape "$vm_name")
        e_en=$(sed_escape "$auth_enabled")
        e_u=$(sed_escape "${VNC_USERNAME:-}")
        e_p=$(sed_escape "${VNC_PASSWORD:-}")
        for f in "$web_dir/auth.js" "$web_dir/login.html" "$web_dir/vnc.html" "$web_dir/index.html"; do
            sed -i "s|__VM_NAME__|${e_vm}|g; s|__AUTH_ENABLED__|${e_en}|g; s|__VNC_USER__|${e_u}|g; s|__VNC_PASS__|${e_p}|g" "$f"
        done
    }

    start_novnc_proxy() {
        local vm_name="$1" vnc_port="$2" novnc_port="$3"
        local pid_file="$VM_DIR/pids/$vm_name-novnc.pid"
        if [[ -f "$pid_file" ]]; then
            local old_pid
            old_pid=$(cat "$pid_file" 2>/dev/null || true)
            [[ -n "$old_pid" ]] && kill -0 "$old_pid" 2>/dev/null && return 0
            rm -f "$pid_file"
        fi

        install_novnc || return 1
        create_vnc_control_panel "$vm_name" || return 1

        local ws_cmd=""
        if command -v websockify >/dev/null 2>&1; then ws_cmd=$(command -v websockify)
        elif [[ -x "$HOME/.local/bin/websockify" ]]; then ws_cmd="$HOME/.local/bin/websockify"
        else print_status "ERROR" "websockify not found"; return 1; fi

        mkdir -p "$VM_DIR/logs" "$VM_DIR/pids"
        nohup "$ws_cmd" --web="$VM_DIR/web/$vm_name" "0.0.0.0:$novnc_port" "127.0.0.1:$vnc_port" \
            >> "$VM_DIR/logs/$vm_name-novnc.log" 2>&1 &
        echo "$!" > "$pid_file"
        sleep 1
        kill -0 "$(cat "$pid_file")" 2>/dev/null && print_status "SUCCESS" "noVNC listening on :$novnc_port" || print_status "WARN" "noVNC failed to start"
    }

    stop_novnc_proxy() {
        local vm_name="$1"
        local pf="$VM_DIR/pids/$vm_name-novnc.pid"
        if [[ -f "$pf" ]]; then
            local p
            p=$(cat "$pf" 2>/dev/null || true)
            [[ -n "$p" ]] && kill "$p" 2>/dev/null || true
            rm -f "$pf"
        fi
    }

    create_new_vm() {
        display_header
        echo -e " ${C}╔${HR}╗${N}"
        box_split "$C" "${M}◈${N} ${W}${BOLD}SELECT OPERATING SYSTEM${N}" "${D}1-${#OS_KEYS[@]}${N}"
        echo -e " ${C}╠${HR}╣${N}"
        local i
        for i in "${!OS_KEYS[@]}"; do
            box_row "$C" " ${G}[$(printf '%2d' $((i+1)))]${N} ${W}${OS_KEYS[$i]}${N}"
        done
        echo -e " ${C}╚${HR}╝${N}\n"

        while true; do
            read -rp "$(print_status "INPUT" "Select OS (1-${#OS_KEYS[@]}): ")" choice
            if [[ "$choice" =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= ${#OS_KEYS[@]})); then
                local os="${OS_KEYS[$((choice-1))]}"
                IFS='|' read -r OS_TYPE CODENAME IMG_URL DEF_HOST DEF_USER DEF_PASS <<< "${OS_OPTIONS[$os]}"
                break
            fi
            print_status "ERROR" "Invalid selection"
        done

        local IS_PROXMOX=false
        [[ "$OS_TYPE" == "proxmox" ]] && IS_PROXMOX=true

        while true; do
            read -rp "$(print_status "INPUT" "VM name [Default: $DEF_HOST]: ")" VM_NAME
            VM_NAME="${VM_NAME:-$DEF_HOST}"
            if validate_input "name" "$VM_NAME"; then
                [[ -f "$VM_DIR/$VM_NAME.conf" ]] && print_status "ERROR" "VM '$VM_NAME' already exists" || break
            fi
        done

        if [[ "$IS_PROXMOX" == true ]]; then
            HOSTNAME="$VM_NAME"; USERNAME="root"; PASSWORD="proxmox"
        else
            while true; do
                read -rp "$(print_status "INPUT" "Hostname [Default: $VM_NAME]: ")" HOSTNAME
                HOSTNAME="${HOSTNAME:-$VM_NAME}"
                validate_input "name" "$HOSTNAME" && break
            done
            while true; do
                read -rp "$(print_status "INPUT" "Username [Default: $DEF_USER]: ")" USERNAME
                USERNAME="${USERNAME:-$DEF_USER}"
                validate_input "username" "$USERNAME" && break
            done
            while true; do
                read -rsp "$(print_status "INPUT" "Password [Default: $DEF_PASS]: ")" PASSWORD
                PASSWORD="${PASSWORD:-$DEF_PASS}"
                echo ""
                [[ -n "$PASSWORD" ]] && break || print_status "ERROR" "Password cannot be empty"
            done
        fi

        local def_disk="20G" def_ram="2048" def_cpu="2"
        [[ "$IS_PROXMOX" == true ]] && { def_disk="32G"; def_ram="4096"; def_cpu="4"; }

        while true; do
            read -rp "$(print_status "INPUT" "Disk size [Default: $def_disk]: ")" DISK_SIZE
            DISK_SIZE=$(normalize_disk_size "${DISK_SIZE:-$def_disk}")
            validate_input "size" "$DISK_SIZE" && break
        done
        while true; do
            read -rp "$(print_status "INPUT" "Memory in MB [Default: $def_ram]: ")" MEMORY
            MEMORY="${MEMORY:-$def_ram}"
            validate_input "number" "$MEMORY" && break
        done
        while true; do
            read -rp "$(print_status "INPUT" "CPUs [Default: $def_cpu]: ")" CPUS
            CPUS="${CPUS:-$def_cpu}"
            validate_input "number" "$CPUS" && break
        done

        select_cpu_model

        local def_ssh
        def_ssh=$(find_available_port 2222 2999)
        while true; do
            read -rp "$(print_status "INPUT" "SSH Port [Default: $def_ssh]: ")" SSH_PORT
            SSH_PORT="${SSH_PORT:-$def_ssh}"
            if validate_input "port" "$SSH_PORT"; then
                check_port_available "$SSH_PORT" && break || print_status "ERROR" "Port $SSH_PORT in use"
            fi
        done

        VNC_PORT=""; NOVNC_PORT=""; VNC_USERNAME=""; VNC_PASSWORD=""; GUI_MODE="false"
        local want_vnc="n"
        if [[ "$IS_PROXMOX" == true ]]; then
            want_vnc="y"
        else
            read -rp "$(print_status "INPUT" "Enable VNC/noVNC web console? (y/n) [Default: n]: ")" want_vnc
        fi

        if [[ "$want_vnc" =~ ^[Yy]$ ]]; then
            GUI_MODE="true"
            local sv sn
            sv=$(find_available_port 5900 5999)
            sn=$(find_available_port 6080 6199)
            while true; do
                read -rp "$(print_status "INPUT" "VNC Port (5900+) [Default: $sv]: ")" VNC_PORT
                VNC_PORT="${VNC_PORT:-$sv}"
                if [[ "$VNC_PORT" =~ ^[0-9]+$ && "$VNC_PORT" -ge 5900 && "$VNC_PORT" -le 65535 ]] && check_port_available "$VNC_PORT"; then
                    break
                fi
                print_status "ERROR" "Enter free port >= 5900"
            done
            while true; do
                read -rp "$(print_status "INPUT" "noVNC Web Port [Default: $sn]: ")" NOVNC_PORT
                NOVNC_PORT="${NOVNC_PORT:-$sn}"
                if validate_input "port" "$NOVNC_PORT" && check_port_available "$NOVNC_PORT"; then
                    break
                fi
                print_status "ERROR" "Port $NOVNC_PORT unavailable"
            done

            read -rp "$(print_status "INPUT" "Enable VNC password protection? (y/n) [Default: y]: ")" va
            va="${va:-y}"
            if [[ "$va" =~ ^[Yy]$ ]]; then
                read -rp "$(print_status "INPUT" "VNC Username [Default: admin]: ")" VNC_USERNAME
                VNC_USERNAME="${VNC_USERNAME:-admin}"
                while true; do
                    read -rsp "$(print_status "INPUT" "VNC Password (min 6 chars): ")" VNC_PASSWORD
                    echo ""
                    ((${#VNC_PASSWORD} >= 6)) && break || print_status "ERROR" "Min 6 characters required"
                done
            fi
        fi

        if [[ "$IS_PROXMOX" == true ]]; then
            read -rp "$(print_status "INPUT" "Proxmox Web Port [Default: 8006:8006]: ")" pw
            PORT_FORWARDS="${pw:-8006:8006}"
            read -rp "$(print_status "INPUT" "Additional port forwards [blank=none]: ")" ap
            [[ -n "$ap" ]] && PORT_FORWARDS="${PORT_FORWARDS},${ap}"
        else
            read -rp "$(print_status "INPUT" "Additional port forwards (e.g. 8080:80) [blank=none]: ")" PORT_FORWARDS
        fi

        read -rp "$(print_status "INPUT" "SMBIOS Manufacturer [Default: VM]: ")" SMBIOS_MANUFACTURER
        SMBIOS_MANUFACTURER="${SMBIOS_MANUFACTURER:-VM}"
        read -rp "$(print_status "INPUT" "SMBIOS Product [Default: VM]: ")" SMBIOS_PRODUCT
        SMBIOS_PRODUCT="${SMBIOS_PRODUCT:-VM}"
        read -rp "$(print_status "INPUT" "SMBIOS Version [Default: 1.0]: ")" SMBIOS_VERSION
        SMBIOS_VERSION="${SMBIOS_VERSION:-1.0}"

        IMG_FILE="$VM_DIR/$VM_NAME.img"
        SEED_FILE="$VM_DIR/$VM_NAME-seed.iso"
        CREATED="$(date '+%Y-%m-%d %H:%M:%S')"
        AUTOSTART="false"

        if [[ "$IS_PROXMOX" == true ]]; then
            setup_proxmox_vm || return 1
        else
            setup_vm_image || return 1
        fi
        save_vm_config
        print_status "SUCCESS" "VM '$VM_NAME' created!"
    }

    start_vm() {
        local vm_name="$1"
        load_vm_config "$vm_name" || return 1

        if is_vm_running "$vm_name"; then
            print_status "WARN" "VM '$vm_name' is already running"
            return 0
        fi
        [[ -f "$IMG_FILE" ]] || { print_status "ERROR" "Image missing: $IMG_FILE"; return 1; }
        if [[ "$OS_TYPE" != "proxmox" && ! -f "$SEED_FILE" ]]; then
            setup_vm_image || return 1
        fi
        check_port_available "$SSH_PORT" || { print_status "ERROR" "SSH port $SSH_PORT in use"; return 1; }

        local machine_type="pc" avail_m
        avail_m=$(qemu-system-x86_64 -machine help 2>/dev/null | grep -E "^pc-i440fx" | head -n 1 | awk '{print $1}' || true)
        [[ -n "$avail_m" ]] && machine_type="$avail_m"

        local qemu_cmd=(qemu-system-x86_64 -machine "$machine_type" -name "VM-$VM_NAME,process=vm-$VM_NAME")
        if [[ "$KVM_AVAILABLE" == true ]]; then
            local cpu_str="${CPU_MODELS[$CPU_MODEL]:-${CUSTOM_CPU_STRING:-host}}"
            qemu_cmd+=(-enable-kvm -cpu "$cpu_str")
        else
            qemu_cmd+=(-cpu qemu64)
        fi
        qemu_cmd+=(-m "$MEMORY" -smp "$CPUS")

        local reboot_marker="$VM_DIR/.$VM_NAME.rebooted"
        if [[ "$OS_TYPE" == "proxmox" ]]; then
            local pve_disk="$VM_DIR/$VM_NAME-disk.qcow2"
            [[ -f "$pve_disk" ]] || qemu-img create -f qcow2 "$pve_disk" "$DISK_SIZE" >/dev/null 2>&1
            if [[ -f "$reboot_marker" ]]; then
                qemu_cmd+=(-drive "file=$pve_disk,format=qcow2,if=virtio,cache=writeback" -boot order=c,menu=on)
            else
                qemu_cmd+=(-drive "file=$IMG_FILE,media=cdrom,readonly=on,index=0" -drive "file=$pve_disk,format=qcow2,if=virtio,cache=writeback,index=1" -boot order=d,menu=on)
            fi
        else
            qemu_cmd+=(-drive "file=$IMG_FILE,format=qcow2,if=virtio,cache=writeback" -drive "file=$SEED_FILE,format=raw,if=virtio" -boot order=c,menu=on)
        fi

        local net_cfg="user,id=n0,hostfwd=tcp::$SSH_PORT-:22"
        if [[ -n "$PORT_FORWARDS" ]]; then
            local forwards f hp gp
            IFS=',' read -ra forwards <<< "$PORT_FORWARDS"
            for f in "${forwards[@]}"; do
                f=$(echo "$f" | xargs)
                if [[ "$f" =~ ^([0-9]+):([0-9]+)$ ]]; then
                    hp="${BASH_REMATCH[1]}"; gp="${BASH_REMATCH[2]}"
                    check_port_available "$hp" && net_cfg+=",hostfwd=tcp::$hp-:$gp"
                fi
            done
        fi
        qemu_cmd+=(-device virtio-net-pci,netdev=n0 -netdev "$net_cfg")

        local vm_uuid
        vm_uuid=$(uuidgen 2>/dev/null || printf '00000000-0000-0000-0000-%012d' "$$")
        qemu_cmd+=(
            -smbios "type=0,vendor=${SMBIOS_MANUFACTURER},version=${SMBIOS_VERSION}"
            -smbios "type=1,manufacturer=${SMBIOS_MANUFACTURER},product=${SMBIOS_PRODUCT},version=${SMBIOS_VERSION},serial=${VM_NAME}-$(date +%s),uuid=${vm_uuid}"
            -smbios "type=2,manufacturer=${SMBIOS_MANUFACTURER},product=${SMBIOS_PRODUCT} Motherboard,version=${SMBIOS_VERSION}"
        )

        mkdir -p "$VM_DIR/pids" "$VM_DIR/logs" "$VM_DIR/monitors"
        if [[ -n "${VNC_PORT:-}" && "$VNC_PORT" -ge 5900 ]]; then
            qemu_cmd+=(-vnc "0.0.0.0:$((VNC_PORT - 5900))")
        else
            qemu_cmd+=(-display none)
        fi

        qemu_cmd+=(
            -daemonize
            -pidfile "$VM_DIR/pids/$VM_NAME.pid"
            -serial "file:$VM_DIR/logs/$VM_NAME.log"
            -monitor "unix:$VM_DIR/monitors/$VM_NAME.sock,server,nowait"
            -device virtio-balloon-pci
            -object rng-random,filename=/dev/urandom,id=rng0
            -device virtio-rng-pci,rng=rng0
            -device qemu-xhci,id=xhci
            -device usb-tablet
        )

        if "${qemu_cmd[@]}" 2>>"$VM_DIR/logs/$VM_NAME.log"; then
            sleep 2
            if [[ -n "${VNC_PORT:-}" && -n "${NOVNC_PORT:-}" ]]; then
                start_novnc_proxy "$vm_name" "$VNC_PORT" "$NOVNC_PORT" || true
            fi
            echo ""
            echo -e " ${G}╔${HR}╗${N}"
            box_center "$G" "${G}${BOLD}✓ VM '${vm_name}' STARTED IN BACKGROUND${N}"
            echo -e " ${G}╠${HR}╣${N}"
            box_row "$G" " ${C}▸${N} ${D}SSH User  :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@localhost${N}  ${D}Pass:${N} ${Y}${PASSWORD}${N}"
            box_row "$G" " ${C}▸${N} ${D}SSH Root  :${N} ${W}ssh -p ${SSH_PORT} root@localhost${N}"
            [[ -n "${NOVNC_PORT:-}" ]] && box_row "$G" " ${C}▸${N} ${D}noVNC Web :${N} ${G}http://localhost:${NOVNC_PORT}/vnc.html${N}"
            [[ "$OS_TYPE" == "proxmox" ]] && box_row "$G" " ${C}▸${N} ${D}Proxmox   :${N} ${C}https://localhost:8006${N}"
            echo -e " ${G}╚${HR}╝${N}"
        else
            print_status "ERROR" "Failed to start VM. Check $VM_DIR/logs/$VM_NAME.log"
        fi
    }

    stop_vm() {
        local vm_name="$1"
        load_vm_config "$vm_name" || return 1
        stop_novnc_proxy "$vm_name"
        command -v systemctl >/dev/null 2>&1 && run_priv systemctl stop "vm-${vm_name}-novnc.service" 2>/dev/null || true

        local pids=() p pf="$VM_DIR/pids/$vm_name.pid"
        if [[ -f "$pf" ]]; then
            p=$(cat "$pf" 2>/dev/null || true)
            [[ -n "$p" ]] && kill -0 "$p" 2>/dev/null && pids+=("$p")
        fi
        while IFS= read -r p; do [[ -n "$p" ]] && pids+=("$p"); done < <(pgrep -f "process=vm-${vm_name}" 2>/dev/null || true)

        if ((${#pids[@]} > 0)); then
            for p in "${pids[@]}"; do kill -TERM "$p" 2>/dev/null || true; done
            sleep 2
            for p in "${pids[@]}"; do kill -0 "$p" 2>/dev/null && kill -9 "$p" 2>/dev/null || true; done
            rm -f "$pf"
            print_status "SUCCESS" "VM '$vm_name' stopped"
        else
            rm -f "$pf"
            print_status "INFO" "VM '$vm_name' is not running"
        fi
    }

    show_vm_info() {
        local vm_name="$1"
        load_vm_config "$vm_name" || return 1
        display_header
        local st
        is_vm_running "$vm_name" && st="${G}● RUNNING${N}" || st="${D}○ STOPPED${N}"

        echo -e " ${V}╔${HR}╗${N}"
        box_split "$V" "${M}◈${N} ${W}${BOLD}VM INFO: ${vm_name}${N}" "${st}"
        echo -e " ${V}╠${HR}╣${N}"
        box_row "$V" " ${D}OS        :${N} ${W}${OS_TYPE} (${CODENAME})${N}"
        box_row "$V" " ${D}Specs     :${N} ${C}${MEMORY}MB RAM${N} ${D}|${N} ${C}${CPUS} CPUs${N} ${D}|${N} ${Y}${DISK_SIZE}${N}"
        box_row "$V" " ${D}CPU Model :${N} ${W}${CPU_MODEL}${N}"
        box_row "$V" " ${D}SMBIOS    :${N} ${D}${SMBIOS_MANUFACTURER} / ${SMBIOS_PRODUCT} (${SMBIOS_VERSION})${N}"
        box_row "$V" " ${D}Autostart :${N} ${W}${AUTOSTART}${N}   ${D}|  Created:${N} ${D}${CREATED}${N}"
        box_divider "$V"
        box_row "$V" " ${D}SSH User  :${N} ${C}ssh -p ${SSH_PORT} ${USERNAME}@localhost${N}  ${D}Pass:${N} ${Y}${PASSWORD}${N}"
        box_row "$V" " ${D}SSH Root  :${N} ${W}ssh -p ${SSH_PORT} root@localhost${N}"
        box_row "$V" " ${D}Forwards  :${N} ${W}${PORT_FORWARDS:-None}${N}"
        if [[ -n "${NOVNC_PORT:-}" ]]; then
            box_row "$V" " ${D}noVNC Web :${N} ${G}http://localhost:${NOVNC_PORT}/vnc.html${N} ${D}(VNC :${VNC_PORT})${N}"
            box_row "$V" " ${D}VNC Auth  :${N} ${Y}${VNC_USERNAME:-Disabled}${N}"
        fi
        echo -e " ${V}╚${HR}╝${N}"
    }

    edit_vm_config() {
        local vm_name="$1"
        load_vm_config "$vm_name" || return 1
        while true; do
            display_header
            echo -e " ${C}╔${HR}╗${N}"
            box_split "$C" "${M}◈${N} ${W}${BOLD}EDIT VM: ${vm_name}${N}" "${D}Select 0-12${N}"
            echo -e " ${C}╠${HR}╣${N}"
            box_split "$C" " ${G}[ 1]${N} ${W}Hostname${N}" "${D}${HOSTNAME}${N}"
            box_split "$C" " ${G}[ 2]${N} ${W}Username${N}" "${D}${USERNAME}${N}"
            box_split "$C" " ${G}[ 3]${N} ${W}Password${N}" "${D}******${N}"
            box_split "$C" " ${C}[ 4]${N} ${W}SSH Port${N}" "${D}${SSH_PORT}${N}"
            box_split "$C" " ${C}[ 5]${N} ${W}CPU Model${N}" "${D}${CPU_MODEL}${N}"
            box_split "$C" " ${C}[ 6]${N} ${W}GUI Mode${N}" "${D}${GUI_MODE}${N}"
            box_split "$C" " ${Y}[ 7]${N} ${W}Port Forwards${N}" "${D}${PORT_FORWARDS:-None}${N}"
            box_split "$C" " ${Y}[ 8]${N} ${W}Memory${N}" "${D}${MEMORY} MB${N}"
            box_split "$C" " ${Y}[ 9]${N} ${W}CPU Count${N}" "${D}${CPUS}${N}"
            box_split "$C" " ${B}[10]${N} ${W}Disk Size${N}" "${D}${DISK_SIZE}${N}"
            box_split "$C" " ${M}[11]${N} ${W}SMBIOS Branding${N}" "${D}${SMBIOS_MANUFACTURER}${N}"
            [[ -n "${VNC_PORT:-}" && -n "${NOVNC_PORT:-}" ]] && box_split "$C" " ${V}[12]${N} ${W}VNC Authentication${N}" "${D}${VNC_USERNAME:-Disabled}${N}"
            box_divider "$C"
            box_split "$C" " ${D}[ 0]${N} ${D}Back to Main Menu${N}" "${D}Return${N}"
            echo -e " ${C}╚${HR}╝${N}\n"

            read -rp "$(print_status "INPUT" "Select option: ")" ec
            local seed_upd=false
            case "$ec" in
                1) read -rp "$(print_status "INPUT" "New hostname [$HOSTNAME]: ")" v; [[ -n "$v" ]] && validate_input name "$v" && { HOSTNAME="$v"; seed_upd=true; } ;;
                2) read -rp "$(print_status "INPUT" "New username [$USERNAME]: ")" v; [[ -n "$v" ]] && validate_input username "$v" && { USERNAME="$v"; seed_upd=true; } ;;
                3) read -rsp "$(print_status "INPUT" "New password: ")" v; echo ""; [[ -n "$v" ]] && { PASSWORD="$v"; seed_upd=true; } ;;
                4) read -rp "$(print_status "INPUT" "New SSH port [$SSH_PORT]: ")" v; [[ -n "$v" ]] && validate_input port "$v" && SSH_PORT="$v" ;;
                5) select_cpu_model ;;
                6) read -rp "$(print_status "INPUT" "Enable GUI? (y/n) [$GUI_MODE]: ")" v; [[ "$v" =~ ^[Yy]$ ]] && GUI_MODE=true; [[ "$v" =~ ^[Nn]$ ]] && GUI_MODE=false ;;
                7) read -rp "$(print_status "INPUT" "Port forwards [${PORT_FORWARDS:-None}]: ")" v; PORT_FORWARDS="$v" ;;
                8) read -rp "$(print_status "INPUT" "Memory MB [$MEMORY]: ")" v; [[ -n "$v" ]] && validate_input number "$v" && MEMORY="$v" ;;
                9) read -rp "$(print_status "INPUT" "CPUs [$CPUS]: ")" v; [[ -n "$v" ]] && validate_input number "$v" && CPUS="$v" ;;
                10)
                    read -rp "$(print_status "INPUT" "New disk size [$DISK_SIZE]: ")" v
                    if [[ -n "$v" ]]; then
                        v=$(normalize_disk_size "$v")
                        validate_input size "$v" && qemu-img resize "$IMG_FILE" "$v" >/dev/null 2>&1 && DISK_SIZE="$v"
                    fi
                    ;;
                11)
                    read -rp "$(print_status "INPUT" "Manufacturer [$SMBIOS_MANUFACTURER]: ")" v; SMBIOS_MANUFACTURER="${v:-$SMBIOS_MANUFACTURER}"
                    read -rp "$(print_status "INPUT" "Product [$SMBIOS_PRODUCT]: ")" v; SMBIOS_PRODUCT="${v:-$SMBIOS_PRODUCT}"
                    read -rp "$(print_status "INPUT" "Version [$SMBIOS_VERSION]: ")" v; SMBIOS_VERSION="${v:-$SMBIOS_VERSION}"
                    ;;
                12)
                    read -rp "$(print_status "INPUT" "Enable VNC password? (y/n): ")" v
                    if [[ "$v" =~ ^[Yy]$ ]]; then
                        read -rp "$(print_status "INPUT" "VNC Username [${VNC_USERNAME:-admin}]: ")" u; VNC_USERNAME="${u:-${VNC_USERNAME:-admin}}"
                        read -rsp "$(print_status "INPUT" "VNC Password (min 6 chars): ")" p; echo ""
                        ((${#p} >= 6)) && VNC_PASSWORD="$p" || print_status "ERROR" "Password too short"
                    else
                        VNC_USERNAME=""; VNC_PASSWORD=""
                    fi
                    ;;
                0|"") return 0 ;;
                *) print_status "ERROR" "Invalid selection"; sleep 1; continue ;;
            esac

            [[ "$seed_upd" == true && "$OS_TYPE" != "proxmox" ]] && setup_vm_image
            save_vm_config
            read -rp "$(print_status "INPUT" "Continue editing? (y/N): ")" cont
            [[ ! "$cont" =~ ^[Yy]$ ]] && break
        done
    }

    clone_vm() {
        local vm_name="$1"
        load_vm_config "$vm_name" || return 1
        read -rp "$(print_status "INPUT" "New VM name: ")" new_name
        validate_input name "$new_name" || return 1
        [[ -f "$VM_DIR/$new_name.conf" ]] && { print_status "ERROR" "VM exists"; return 1; }
        local def_p
        def_p=$(find_available_port $((SSH_PORT + 1)) 2999)
        read -rp "$(print_status "INPUT" "New SSH port [Default: $def_p]: ")" new_p
        new_p="${new_p:-$def_p}"

        print_status "INFO" "Cloning image..."
        cp "$IMG_FILE" "$VM_DIR/$new_name.img" || return 1
        [[ -f "$SEED_FILE" ]] && cp "$SEED_FILE" "$VM_DIR/$new_name-seed.iso"
        VM_NAME="$new_name"; HOSTNAME="$new_name"; SSH_PORT="$new_p"
        IMG_FILE="$VM_DIR/$new_name.img"; SEED_FILE="$VM_DIR/$new_name-seed.iso"
        CREATED="$(date '+%Y-%m-%d %H:%M:%S')"
        save_vm_config
        print_status "SUCCESS" "Cloned as '$new_name'"
    }

    delete_vm() {
        local vm_name="$1"
        load_vm_config "$vm_name" || return 1
        print_status "WARN" "Permanently delete '$vm_name' and ALL its files!"
        read -rp "$(print_status "INPUT" "Type 'yes' to confirm: ")" conf
        [[ "$conf" != "yes" ]] && { print_status "INFO" "Cancelled"; return 0; }

        is_vm_running "$vm_name" && stop_vm "$vm_name"
        rm -rf "$IMG_FILE" "$VM_DIR/$vm_name-disk.qcow2" "$SEED_FILE" "$VM_DIR/$vm_name.conf" \
               "$VM_DIR/pids/$vm_name.pid" "$VM_DIR/pids/$vm_name-novnc.pid" \
               "$VM_DIR/logs/$vm_name.log" "$VM_DIR/logs/$vm_name-novnc.log" \
               "$VM_DIR/monitors/$vm_name.sock" "$VM_DIR/web/$vm_name" \
               "$VM_DIR/.$vm_name.installed" "$VM_DIR/.$vm_name.rebooted"
        if [[ -f "/etc/systemd/system/vm-${vm_name}.service" ]]; then
            run_priv systemctl disable --now "vm-${vm_name}.service" 2>/dev/null || true
            run_priv rm -f "/etc/systemd/system/vm-${vm_name}.service"
            run_priv systemctl daemon-reload 2>/dev/null || true
        fi
        print_status "SUCCESS" "VM '$vm_name' deleted"
    }

    manage_autostart() {
        display_header
        if ! command -v systemctl >/dev/null 2>&1 || [[ ! -d /run/systemd/system ]]; then
            print_status "ERROR" "systemd is not running in this environment"
            return 1
        fi
        local vms=() vm
        while IFS= read -r vm; do [[ -n "$vm" ]] && vms+=("$vm"); done < <(get_vm_list)
        ((${#vms[@]} == 0)) && { print_status "ERROR" "No VMs found"; return 1; }

        echo -e " ${V}╔${HR}╗${N}"
        box_split "$V" "${M}◈${N} ${W}${BOLD}AUTOSTART (SYSTEMD SERVICES)${N}" "${D}Boot Mgmt${N}"
        echo -e " ${V}╠${HR}╣${N}"
        local i st
        for i in "${!vms[@]}"; do
            if systemctl is-enabled --quiet "vm-${vms[$i]}.service" 2>/dev/null; then
                st="${G}● Enabled${N}"
            else
                st="${D}○ Disabled${N}"
            fi
            box_split "$V" " ${C}[$(printf '%2d' $((i+1)))]${N} ${W}${vms[$i]}${N}" "${st}"
        done
        box_divider "$V"
        box_row "$V" " ${D}[0]${N} ${D}Back to Main Menu${N}"
        echo -e " ${V}╚${HR}╝${N}\n"

        read -rp "$(print_status "INPUT" "Select VM number to toggle (0-${#vms[@]}): ")" ch
        [[ "$ch" == "0" || -z "$ch" ]] && return 0
        if [[ "$ch" =~ ^[0-9]+$ ]] && ((ch >= 1 && ch <= ${#vms[@]})); then
            local target="${vms[$((ch-1))]}"
            local svc="vm-${target}.service"
            if [[ -f "/etc/systemd/system/$svc" ]]; then
                run_priv systemctl disable --now "$svc" 2>/dev/null || true
                run_priv rm -f "/etc/systemd/system/$svc"
                run_priv systemctl daemon-reload
                load_vm_config "$target" && { AUTOSTART="false"; save_vm_config; }
                print_status "SUCCESS" "Autostart disabled for $target"
            else
                load_vm_config "$target" || return 1
                cat > "$VM_DIR/start-${target}.sh" <<EOF
#!/usr/bin/env bash
$(declare -f load_vm_config check_port_available start_vm start_novnc_proxy install_novnc create_vnc_control_panel sed_escape is_vm_running print_status)
VM_DIR="${VM_DIR}"
KVM_AVAILABLE="${KVM_AVAILABLE}"
start_vm "${target}"
EOF
                chmod +x "$VM_DIR/start-${target}.sh"
                run_priv tee "/etc/systemd/system/$svc" >/dev/null <<EOF
[Unit]
Description=VM - ${target}
After=network.target

[Service]
Type=forking
PIDFile=${VM_DIR}/pids/${target}.pid
ExecStart=${VM_DIR}/start-${target}.sh
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
                run_priv systemctl daemon-reload
                run_priv systemctl enable "$svc" 2>/dev/null || true
                AUTOSTART="true"; save_vm_config
                print_status "SUCCESS" "Autostart enabled: $svc"
            fi
        fi
    }

    open_vm_console() {
        local vm_name="$1"
        load_vm_config "$vm_name" || return 1
        display_header
        echo -e " ${C}╔${HR}╗${N}"
        box_split "$C" "${M}◈${N} ${W}${BOLD}VM CONSOLE: ${vm_name}${N}" "${D}Access Methods${N}"
        echo -e " ${C}╠${HR}╣${N}"
        box_row "$C" " ${G}[1]${N} ${W}SSH (ssh -p ${SSH_PORT} ${USERNAME}@localhost)${N}"
        box_row "$C" " ${Y}[2]${N} ${W}QEMU Monitor Socket${N}"
        box_row "$C" " ${B}[3]${N} ${W}View Serial Logs${N}"
        box_divider "$C"
        box_row "$C" " ${D}[0]${N} ${D}Cancel${N}"
        echo -e " ${C}╚${HR}╝${N}\n"

        read -rp "$(print_status "INPUT" "Select method (0-3): ")" m
        case "$m" in
            1) ssh -p "$SSH_PORT" "${USERNAME}@localhost" || true ;;
            2)
                local s="$VM_DIR/monitors/$vm_name.sock"
                if [[ -S "$s" ]] && command -v socat >/dev/null 2>&1; then socat - "UNIX-CONNECT:$s" || true
                else print_status "ERROR" "Monitor socket unavailable or socat not installed"; fi
                ;;
            3)
                local lf="$VM_DIR/logs/$vm_name.log"
                if [[ -f "$lf" ]]; then
                    trap 'echo ""' INT
                    tail -n 50 -f "$lf" || true
                    trap 'cleanup_vm3; echo ""; exit 0' INT TERM
                else print_status "WARN" "No logs found"; fi
                ;;
        esac
    }

    mark_vm_installed() {
        local vm_name="$1"
        local rm_m="$VM_DIR/.$vm_name.rebooted"
        if [[ -f "$rm_m" ]]; then
            rm -f "$rm_m" "$VM_DIR/.$vm_name.installed"
            print_status "INFO" "Reset to ISO boot for next start"
        else
            touch "$rm_m" "$VM_DIR/.$vm_name.installed"
            print_status "SUCCESS" "Marked '$vm_name' as installed — ISO will detach on next start"
        fi
    }

    manage_iso_cache() {
        local cdir="$VM_DIR/.iso_cache"
        display_header
        echo -e " ${C}╔${HR}╗${N}"
        box_split "$C" "${M}◈${N} ${W}${BOLD}ISO CACHE MANAGEMENT${N}" "${D}${cdir}${N}"
        echo -e " ${C}╠${HR}╣${N}"
        if [[ ! -d "$cdir" ]] || [[ -z "$(ls -A "$cdir" 2>/dev/null)" ]]; then
            box_row "$C" " ${D}(Cache is empty)${N}"
            echo -e " ${C}╚${HR}╝${N}"
            return 0
        fi
        local files=() f sz
        for f in "$cdir"/*; do
            [[ -f "$f" ]] || continue
            files+=("$(basename "$f")")
            sz=$(du -h "$f" 2>/dev/null | awk '{print $1}')
            box_split "$C" " ${C}[${#files[@]}]${N} ${W}$(basename "$f")${N}" "${Y}${sz}${N}"
        done
        box_divider "$C"
        box_row "$C" " ${R}[1]${N} Clear all cache   ${Y}[2]${N} Delete specific   ${B}[3]${N} Cache path   ${D}[0] Back${N}"
        echo -e " ${C}╚${HR}╝${N}\n"

        read -rp "$(print_status "INPUT" "Select option (0-3): ")" ch
        case "$ch" in
            1)
                read -rp "$(print_status "INPUT" "Clear all cache? (y/N): ")" cf
                [[ "$cf" =~ ^[Yy]$ ]] && rm -rf "${cdir:?}/"* && print_status "SUCCESS" "Cache cleared"
                ;;
            2)
                read -rp "$(print_status "INPUT" "ISO number (1-${#files[@]}): ")" n
                if [[ "$n" =~ ^[0-9]+$ ]] && ((n >= 1 && n <= ${#files[@]})); then
                    rm -f "$cdir/${files[$((n-1))]}" && print_status "SUCCESS" "Deleted ${files[$((n-1))]}"
                fi
                ;;
            3) print_status "INFO" "Cache location: $cdir" ;;
        esac
    }

    main_menu() {
        while true; do
            display_header

            local vms=() vm
            while IFS= read -r vm; do [[ -n "$vm" ]] && vms+=("$vm"); done < <(get_vm_list)
            local vm_count=${#vms[@]}

            if ((vm_count > 0)); then
                echo -e " ${V}╔${HR}╗${N}"
                box_split "$V" "${M}◈${N} ${W}${BOLD}VIRTUAL MACHINES${N}" "${D}Total: ${vm_count}${N}"
                echo -e " ${V}╠${HR}╣${N}"
                local i st
                for i in "${!vms[@]}"; do
                    is_vm_running "${vms[$i]}" && st="${G}● Running${N}" || st="${R}○ Stopped${N}"
                    box_split "$V" " ${C}[$(printf '%2d' $((i+1)))]${N} ${W}${vms[$i]}${N}" "${st}"
                done
                echo -e " ${V}╚${HR}╝${N}\n"
            fi

            echo -e " ${C}╔${HR}╗${N}"
            box_split "$C" "${M}◈${N} ${W}${BOLD}MAIN MENU (ALL SETUP)${N}" "${D}[ SPARK TECH | SKA ]${N}"
            echo -e " ${C}╠${HR}╣${N}"
            box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}Create a new VM${N}" "${D}14 OS + CPU Spoof + noVNC${N}"
            if ((vm_count > 0)); then
                box_split "$C" " ${G}${BOLD}[2]${N} ${G}▸${N} ${W}Start a VM${N}" "${D}Background Daemon + noVNC${N}"
                box_split "$C" " ${Y}${BOLD}[3]${N} ${Y}▸${N} ${W}Stop a VM${N}" "${D}Stop VM & noVNC Proxy${N}"
                box_split "$C" " ${C}${BOLD}[4]${N} ${C}▸${N} ${W}Show VM info${N}" "${D}SSH, noVNC & SMBIOS${N}"
                box_split "$C" " ${B}${BOLD}[5]${N} ${B}▸${N} ${W}Edit VM configuration${N}" "${D}12 Settings + VNC Auth${N}"
                box_split "$C" " ${B}${BOLD}[6]${N} ${B}▸${N} ${W}Clone a VM${N}" "${D}Duplicate VM Instance${N}"
                box_split "$C" " ${R}${BOLD}[7]${N} ${R}▸${N} ${W}Delete a VM${N}" "${D}Remove Disk & Service${N}"
                box_split "$C" " ${M}${BOLD}[8]${N} ${M}▸${N} ${W}Manage Autostart${N}" "${D}Systemd Boot Services${N}"
                box_split "$C" " ${C}${BOLD}[9]${N} ${C}▸${N} ${W}Open VM Console${N}" "${D}SSH / Monitor / Logs${N}"
                box_split "$C" " ${G}${BOLD}[m]${N} ${G}▸${N} ${W}Mark VM as Installed${N}" "${D}Detach ISO on Next Boot${N}"
            fi
            box_divider "$C"
            box_split "$C" " ${M}${BOLD}[i]${N} ${M}▸${N} ${W}Install/Check noVNC${N}" "${D}noVNC + websockify${N}"
            box_split "$C" " ${B}${BOLD}[c]${N} ${B}▸${N} ${W}Manage ISO Cache${N}" "${D}View / Clear Cached ISOs${N}"
            box_split "$C" " ${D}${BOLD}[0]${N} ${D}▸ Back to Development Menu${N}" "${G}VMs Keep Running${N}"
            echo -e " ${C}╚${HR}╝${N}\n"

            echo -e " ${C}╔═[${M}${BOLD}VM-3 ALL SETUP${N}${C}]═[${D}SELECT 0-9 / m / i / c${C}]${N}"
            echo -ne " ${C}╚═${M}❯ ${W}"
            read -r choice
            printf "${N}"

            case "$choice" in
                1) create_new_vm ;;
                2|3|4|5|6|7|9|m|M)
                    if ((vm_count == 0)); then
                        print_status "ERROR" "No VMs available. Create one first."
                    else
                        read -rp "$(print_status "INPUT" "Enter VM number (1-${vm_count}): ")" vm_num
                        if [[ "$vm_num" =~ ^[0-9]+$ ]] && ((vm_num >= 1 && vm_num <= vm_count)); then
                            local sel="${vms[$((vm_num-1))]}"
                            case "$choice" in
                                2) start_vm "$sel" ;;
                                3) stop_vm "$sel" ;;
                                4) show_vm_info "$sel" ;;
                                5) edit_vm_config "$sel" ;;
                                6) clone_vm "$sel" ;;
                                7) delete_vm "$sel" ;;
                                9) open_vm_console "$sel" ;;
                                m|M) mark_vm_installed "$sel" ;;
                            esac
                        else
                            print_status "ERROR" "Invalid VM number"
                        fi
                    fi
                    ;;
                8) manage_autostart ;;
                i|I) install_novnc ;;
                c|C) manage_iso_cache ;;
                0|q|Q|exit)
                    exit 0
                    ;;
                *) print_status "ERROR" "Invalid option" ;;
            esac
            echo ""
            read -rp " Press Enter to continue..."
        done
    }

    OS_KEYS=(
        "Ubuntu 18.04 LTS" "Ubuntu 20.04 LTS" "Ubuntu 22.04 LTS" "Ubuntu 24.04 LTS"
        "Debian 10 (Buster)" "Debian 11 (Bullseye)" "Debian 12 (Bookworm)" "Debian 13 (Trixie)"
        "Fedora 40" "Fedora 39" "CentOS Stream 9" "AlmaLinux 9" "Rocky Linux 9" "Proxmox VE 8"
    )

    declare -A OS_OPTIONS=(
        ["Ubuntu 18.04 LTS"]="ubuntu|bionic|https://cloud-images.ubuntu.com/bionic/current/bionic-server-cloudimg-amd64.img|ubuntu18|ubuntu|ubuntu"
        ["Ubuntu 20.04 LTS"]="ubuntu|focal|https://cloud-images.ubuntu.com/focal/current/focal-server-cloudimg-amd64.img|ubuntu20|ubuntu|ubuntu"
        ["Ubuntu 22.04 LTS"]="ubuntu|jammy|https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img|ubuntu22|ubuntu|ubuntu"
        ["Ubuntu 24.04 LTS"]="ubuntu|noble|https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img|ubuntu24|ubuntu|ubuntu"
        ["Debian 10 (Buster)"]="debian|buster|https://cloud.debian.org/images/cloud/buster/latest/debian-10-generic-amd64.qcow2|debian10|debian|debian"
        ["Debian 11 (Bullseye)"]="debian|bullseye|https://cloud.debian.org/images/cloud/bullseye/latest/debian-11-generic-amd64.qcow2|debian11|debian|debian"
        ["Debian 12 (Bookworm)"]="debian|bookworm|https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-generic-amd64.qcow2|debian12|debian|debian"
        ["Debian 13 (Trixie)"]="debian|trixie|https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2|debian13|debian|debian"
        ["Fedora 40"]="fedora|40|https://download.fedoraproject.org/pub/fedora/linux/releases/40/Cloud/x86_64/images/Fedora-Cloud-Base-40-1.14.x86_64.qcow2|fedora40|fedora|fedora"
        ["Fedora 39"]="fedora|39|https://download.fedoraproject.org/pub/fedora/linux/releases/39/Cloud/x86_64/images/Fedora-Cloud-Base-39-1.5.x86_64.qcow2|fedora39|fedora|fedora"
        ["CentOS Stream 9"]="centos|stream9|https://cloud.centos.org/centos/9-stream/x86_64/images/CentOS-Stream-GenericCloud-9-latest.x86_64.qcow2|centos9|centos|centos"
        ["AlmaLinux 9"]="almalinux|9|https://repo.almalinux.org/almalinux/9/cloud/x86_64/images/AlmaLinux-9-GenericCloud-latest.x86_64.qcow2|almalinux9|alma|alma"
        ["Rocky Linux 9"]="rockylinux|9|https://download.rockylinux.org/pub/rocky/9/images/x86_64/Rocky-9-GenericCloud.latest.x86_64.qcow2|rocky9|rocky|rocky"
        ["Proxmox VE 8"]="proxmox|8|https://enterprise.proxmox.com/iso/proxmox-ve_8.4-1.iso|proxmox8|root|proxmox"
    )

    CPU_KEYS=(
        "Host CPU (Passthrough)" "QEMU Default (qemu64)"
        "AMD Ryzen 9 7950X3D" "AMD Ryzen 9 7950X" "AMD Ryzen 9 7900X" "AMD Ryzen 9 5950X" "AMD Ryzen 9 5900X"
        "AMD Ryzen 7 7800X3D" "AMD Ryzen 7 7700X" "AMD Ryzen 7 5800X3D" "AMD Ryzen 7 5800X" "AMD Ryzen 5 7600X" "AMD Ryzen 5 5600X"
        "AMD Ryzen Threadripper PRO 5995WX" "AMD Ryzen Threadripper PRO 5975WX" "AMD Ryzen Threadripper 3990X" "AMD Ryzen Threadripper 3970X"
        "AMD EPYC 9654" "AMD EPYC 9554" "AMD EPYC 7763" "AMD EPYC 7713" "AMD EPYC 7543" "AMD EPYC 7443"
        "Intel Core i9-14900K" "Intel Core i9-14900KS" "Intel Core i9-13900K" "Intel Core i9-13900KS" "Intel Core i9-12900K"
        "Intel Core i7-14700K" "Intel Core i7-13700K" "Intel Core i7-12700K" "Intel Core i5-14600K" "Intel Core i5-13600K"
        "Intel Xeon Platinum 8480+" "Intel Xeon Platinum 8380" "Intel Xeon Gold 6348" "Intel Xeon Gold 6338"
        "Intel Xeon Silver 4314" "Intel Xeon E5-2690 v4" "Intel Xeon E5-2680 v4" "Intel Xeon E-2388G"
        "Custom CPU Model"
    )

    declare -A CPU_MODELS=(
        ["Host CPU (Passthrough)"]="host"
        ["QEMU Default (qemu64)"]="qemu64"
        ["AMD Ryzen 9 7950X3D"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 7950X3D 16-Core Processor"
        ["AMD Ryzen 9 7950X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 7950X 16-Core Processor"
        ["AMD Ryzen 9 7900X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 7900X 12-Core Processor"
        ["AMD Ryzen 9 5950X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 5950X 16-Core Processor"
        ["AMD Ryzen 9 5900X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 9 5900X 12-Core Processor"
        ["AMD Ryzen 7 7800X3D"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 7 7800X3D 8-Core Processor"
        ["AMD Ryzen 7 7700X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 7 7700X 8-Core Processor"
        ["AMD Ryzen 7 5800X3D"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 7 5800X3D 8-Core Processor"
        ["AMD Ryzen 7 5800X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 7 5800X 8-Core Processor"
        ["AMD Ryzen 5 7600X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 5 7600X 6-Core Processor"
        ["AMD Ryzen 5 5600X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen 5 5600X 6-Core Processor"
        ["AMD Ryzen Threadripper PRO 5995WX"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen Threadripper PRO 5995WX 64-Cores"
        ["AMD Ryzen Threadripper PRO 5975WX"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen Threadripper PRO 5975WX 32-Cores"
        ["AMD Ryzen Threadripper 3990X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen Threadripper 3990X 64-Core Processor"
        ["AMD Ryzen Threadripper 3970X"]="EPYC,vendor=AuthenticAMD,model-id=AMD Ryzen Threadripper 3970X 32-Core Processor"
        ["AMD EPYC 9654"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 9654 96-Core Processor"
        ["AMD EPYC 9554"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 9554 64-Core Processor"
        ["AMD EPYC 7763"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 7763 64-Core Processor"
        ["AMD EPYC 7713"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 7713 64-Core Processor"
        ["AMD EPYC 7543"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 7543 32-Core Processor"
        ["AMD EPYC 7443"]="EPYC,vendor=AuthenticAMD,model-id=AMD EPYC 7443 24-Core Processor"
        ["Intel Core i9-14900K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i9-14900K"
        ["Intel Core i9-14900KS"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i9-14900KS"
        ["Intel Core i9-13900K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i9-13900K"
        ["Intel Core i9-13900KS"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i9-13900KS"
        ["Intel Core i9-12900K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i9-12900K"
        ["Intel Core i7-14700K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i7-14700K"
        ["Intel Core i7-13700K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i7-13700K"
        ["Intel Core i7-12700K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i7-12700K"
        ["Intel Core i5-14600K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i5-14600K"
        ["Intel Core i5-13600K"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Core i5-13600K"
        ["Intel Xeon Platinum 8480+"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon Platinum 8480+"
        ["Intel Xeon Platinum 8380"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon Platinum 8380"
        ["Intel Xeon Gold 6348"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon Gold 6348"
        ["Intel Xeon Gold 6338"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon Gold 6338"
        ["Intel Xeon Silver 4314"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon Silver 4314"
        ["Intel Xeon E5-2690 v4"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon E5-2690 v4"
        ["Intel Xeon E5-2680 v4"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon E5-2680 v4"
        ["Intel Xeon E-2388G"]="Skylake-Server,vendor=GenuineIntel,model-id=Intel Xeon E-2388G"
        ["Custom CPU Model"]="custom"
    )

    check_kvm_support || true
    check_dependencies
    mkdir -p "$VM_DIR"
    main_menu

)

# ==============================================================================
# MAIN DEVELOPMENT MENU
# ==============================================================================
SYS_OS="Linux"
SYS_KVM=0

get_sys_info() {
    [[ -e /dev/kvm ]] && SYS_KVM=1 || SYS_KVM=0
    if [[ -f /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        SYS_OS=$(printf '%s' "${NAME:-Linux}" | LC_ALL=C tr -cd '\040-\176')
        SYS_OS="${SYS_OS%% *}"
        [[ -n "${VERSION_ID:-}" ]] && SYS_OS="${SYS_OS} ${VERSION_ID}"
    fi
    SYS_OS="${SYS_OS:0:14}"
}

show_header() {
    clear
    refresh_box_dims
    get_sys_info

    local kvm_stat
    ((SYS_KVM == 1)) && kvm_stat="${G}● KVM:ON${N}" || kvm_stat="${Y}○ KVM:OFF${N}"

    echo ""
    echo -e " ${M}╔${HR}╗${N}"
    box_empty "$M"
    if ((INNER_W >= 40)); then
        box_center "$M" "${C}${BOLD}█▀▄ █▀▀ █ █   █▄ ▄█ █▀▀ █▄ █ █ █${N}"
        box_center "$M" "${V}${BOLD}█ █ █▀▀ ▀▄▀   █ ▀ █ █▀▀ █ ▀█ █ █${N}"
        box_center "$M" "${B}${BOLD}▀▀  ▀▀▀  ▀    ▀   ▀ ▀▀▀ ▀  ▀ ▀▀▀${N}"
    else
        box_center "$M" "${C}${BOLD}DEVELOPMENT MENU${N} ${D}|${N} ${Y}${BOLD}SKA${N}"
    fi
    box_empty "$M"
    echo -e " ${M}╠${HR}╣${N}"
    box_center "$M" "${kvm_stat} ${D}|${N} ${W}${SYS_OS}${N} ${D}|${N} ${M}SPARK TECH | SKA${N}"
    echo -e " ${M}╚${HR}╝${N}\n"
}

show_menu() {
    refresh_box_dims
    echo -e " ${C}╔${HR}╗${N}"
    box_split "$C" "${M}◈${N} ${W}${BOLD}DEVELOPMENT MENU${N}" "${D}[ SPARK TECH | SKA ]${N}"
    echo -e " ${C}╠${HR}╣${N}"
    box_empty "$C"
    box_split "$C" " ${G}${BOLD}[1]${N} ${G}▸${N} ${W}RDX Tool${N}" "${D}IDX .idx/dev.nix Setup${N}"
    box_split "$C" " ${Y}${BOLD}[2]${N} ${Y}▸${N} ${W}Run vm 1 Kvm${N}" "${D}Built-in KVM Multi-VM${N}"
    box_split "$C" " ${B}${BOLD}[3]${N} ${B}▸${N} ${W}Run vm 2 No Kvm${N}" "${D}Built-in Pure QEMU (No-KVM)${N}"
    box_split "$C" " ${V}${BOLD}[4]${N} ${V}▸${N} ${W}Run vm 3 ALL SETUP${N}" "${D}Built-in All-in-One + noVNC${N}"
    box_empty "$C"
    box_divider "$C"
    box_split "$C" " ${R}${BOLD}[5]${N} ${R}▸${N} ${D}Exit${N}" "${D}Close Session${N}"
    echo -e " ${C}╚${HR}╝${N}\n"
}

while true; do
    show_header
    show_menu

    echo -e " ${C}╔═[${M}${BOLD}DEV MENU${N}${C}]═[${D}SELECT 1-5${C}]${N}"
    echo -ne " ${C}╚═${M}❯ ${W}"
    read -r op
    printf "${N}"

    case "$op" in
        1)
            show_header
            print_status "INFO" "Running IDX Tool Setup..."
            echo ""

            print_status "INFO" "Cleaning up old files..."
            cd "$HOME" || true
            rm -rf myapp flutter

            mkdir -p "$HOME/vm"
            cd "$HOME/vm" || true

            if [[ ! -d ".idx" ]]; then
                print_status "INFO" "Creating .idx directory..."
                mkdir -p .idx
                cd .idx || true

                print_status "INFO" "Creating dev.nix configuration..."
                cat << 'EOF' > dev.nix
{ pkgs, ... }: {
  channel = "stable-24.05";

  packages = with pkgs; [
    unzip
    openssh
    git
    qemu_kvm
    sudo
    cdrkit
    cloud-utils
    qemu
  ];

  env = {
    EDITOR = "nano";
  };

  idx = {
    extensions = [
      "Dart-Code.flutter"
      "Dart-Code.dart-code"
    ];

    workspace = {
      onCreate = { };
      onStart = { };
    };

    previews = {
      enable = false;
    };
  };
}
EOF

                echo ""
                echo -e " ${G}╔${HR}╗${N}"
                box_center "$G" "${G}${BOLD}✓ IDX TOOL SETUP COMPLETE${N}"
                echo -e " ${G}╠${HR}╣${N}"
                box_row "$G" " ${C}▸${N} ${D}Status   :${N} ${Y}Ready to use${N}"
                box_row "$G" " ${C}▸${N} ${D}Location :${N} ${W}~/vm/.idx/dev.nix${N}"
                echo -e " ${G}╚${HR}╝${N}"
            else
                echo ""
                print_status "WARN" "Directory .idx already exists — skipping."
            fi

            echo ""
            read -rp " Press Enter to return to menu..."
            ;;

        2)
            run_vm1_kvm
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;

        3)
            run_vm2_nokvm
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;

        4)
            run_vm3_allsetup
            echo ""
            read -rp " Press Enter to return to menu..."
            ;;

        5|0|q|Q|exit)
            echo -e "\n ${C}Thank you for using ${W}${BOLD}DEVELOPMENT MENU ${M}|${Y} SPARK TECH | SKA${N}\n"
            exit 0
            ;;

        *)
            echo -e "\n ${R}✕ Invalid Option! Choose 1-5.${N}"
            sleep 0.9
            ;;
    esac
done
