#!/usr/bin/env bash
# chesnok-shell o'rnatuvchi: Void Linux + mangowm
#   ./install.sh               hammasi (paket, shrift, fayl, keybind)
#   ./install.sh --binds-only  faqat fayl va keybind
set -euo pipefail

SRC=$(cd "$(dirname "$0")" && pwd)
CONF=${XDG_CONFIG_HOME:-$HOME/.config}
DEST=$CONF/quickshell/chesnok-shell
MANGO=$CONF/mango/config.conf
OURS=$CONF/mango/chesnok-shell.conf
warn() { printf '!! %s\n' "$*" >&2; }

packages() {
    command -v xbps-install >/dev/null || { warn "xbps-install topilmadi: bu skript Void Linux uchun"; exit 1; }
    sudo xbps-install -S || warn "repo ro'yxati yangilanmadi"
    local p failed=()
    # bittalab: bitta paket topilmasa qolganlari o'rnatilaveradi
    for p in mangowc grim quickshell qt6-svg \
        nerd-fonts-symbols-ttf noto-fonts-emoji \
        NetworkManager bluez brightnessctl pipewire wireplumber \
        wl-clipboard cliphist libnotify slurp wf-recorder wlsunset \
        power-profiles-daemon awww pywal foot; do
        xbps-query "$p" >/dev/null 2>&1 && continue
        sudo xbps-install -y "$p" || failed+=("$p")
    done
    command -v fc-cache >/dev/null && fc-cache -f >/dev/null
    ((${#failed[@]})) && warn "o'rnatilmadi: ${failed[*]}"

    local s
    for s in dbus bluetoothd power-profiles-daemon NetworkManager; do
        [[ -d /etc/sv/$s && ! -e /var/service/$s ]] || continue
        # boshqa tarmoq xizmati ishlayotgan bo'lsa internet uzilib qolmasin
        if [[ $s == NetworkManager && ( -e /var/service/dhcpcd || -e /var/service/wpa_supplicant ) ]]; then
            warn "NetworkManager yoqilmadi: avval dhcpcd/wpa_supplicant ni o'chiring, keyin: sudo ln -s /etc/sv/NetworkManager /var/service/"
            continue
        fi
        sudo ln -s "/etc/sv/$s" /var/service/ || warn "$s yoqilmadi"
    done
}

copy_files() {
    mkdir -p "$(dirname "$DEST")" "$HOME/Pictures/wallpapers"
    if [[ -d $SRC/assets/wallpapers ]]; then
        cp -n "$SRC"/assets/wallpapers/* "$HOME/Pictures/wallpapers"/ 2>/dev/null || true
    fi
    [[ $SRC -ef $DEST ]] && return
    if [[ -e $DEST ]]; then
        local bak="$CONF/chesnok-shell.bak-$(date +%s)"
        mv "$DEST" "$bak"
        echo "Eski nusxa: $bak"
    fi
    mkdir -p "$DEST"
    cp "$SRC"/shell/*.qml "$SRC"/shell/*.js "$SRC"/shell/emoji.json "$SRC"/LICENSE "$DEST"/
}

# asosiy config va unga include qilingan fayllar (o'zimiznikidan tashqari)
config_files() {
    local f=$1 inc
    [[ -f $f && $f != "$OURS" ]] || return 0
    echo "$f"
    while IFS= read -r inc; do
        inc=${inc/#\~/$HOME}
        [[ $inc == /* ]] || inc=$(dirname "$f")/$inc
        config_files "$inc"
    done < <(sed -nE 's/^[[:space:]]*source(_optional|-optional)?[[:space:]]*=[[:space:]]*([^#]*[^#[:space:]]).*/\2/p' "$f")
}

# SUPER+SHIFT,E va shift+super,e bir xil bo'lishi uchun
norm() {
    local mods=${1%%,*} key=${1#*,} m
    mods=$(for m in $(tr '+' ' ' <<< "${mods,,}"); do
        case $m in control) m=ctrl ;; none) continue ;; esac
        echo "$m"
    done | sort -u | tr '\n' '+')
    echo "$mods${key,,}"
}

# bind=MODS,tugma,... qatorlaridagi band tugmalar
used_keys() {
    sed -nE 's/^[[:space:]]*bind[a-z]*[[:space:]]*=[[:space:]]*([^,]+),[[:space:]]*([^,[:space:]]+).*/\1,\2/p' "$@" | tr -d ' '
}

binds() {
    if [[ ! -f $MANGO ]]; then
        # o'z config'i bo'lmasa standartini ko'chiramiz, aks holda standart tugmalar yo'qoladi
        [[ -f /etc/mango/config.conf ]] || { warn "/etc/mango/config.conf yo'q. mangowc o'rnatilganini tekshiring"; return; }
        mkdir -p "$(dirname "$MANGO")"
        cp /etc/mango/config.conf "$MANGO"
    fi
    local files=() k
    mapfile -t files < <(config_files "$MANGO")
    declare -A used=()
    while IFS= read -r k; do used[$(norm "$k")]=1; done < <(used_keys "${files[@]}")

    local tmp=$OURS.new old=$OURS.old
    {
        echo "# chesnok-shell install.sh yaratgan. Qayta ishga tushirilsa ustidan yoziladi."
        grep -qsE '^[[:space:]]*exec[^=]*=.*chesnok-shell' "${files[@]}" ||
            echo 'exec_once=qs -c chesnok-shell'
        grep -qsE '^[[:space:]]*exec[^=]*=.*awww-daemon' "${files[@]}" ||
            echo 'exec_once=awww-daemon'
        grep -qsE '^[[:space:]]*exec[^=]*=.*cliphist store' "${files[@]}" ||
            echo 'exec_once=wl-paste --watch cliphist store'
    } > "$tmp"

    local want target fn mods key extra cand found
    while read -r want target fn; do
        # foydalanuvchi bu amalni o'zi bog'lagan bo'lsa tegmaymiz
        if grep -qsE "^[[:space:]]*bind.*chesnok-shell ipc call $target $fn" "${files[@]}"; then
            echo "  $target: allaqachon bog'langan"
            continue
        fi
        found=
        mods=${want%,*} key=${want#*,}
        for extra in "" ALT SHIFT CTRL ALT+SHIFT CTRL+ALT CTRL+SHIFT; do
            cand=$mods${extra:++$extra},$key
            # SHIFT ikki marta qo'shilmasin
            [[ $(tr '+' '\n' <<< "${cand%,*}" | sort | uniq -d) ]] && continue
            if [[ -z ${used[$(norm "$cand")]:-} ]]; then found=$cand; break; fi
        done
        if [[ -z $found ]]; then warn "$target: bo'sh tugma topilmadi"; continue; fi
        used[$(norm "$found")]=1
        printf 'bind=%s,spawn,qs -c chesnok-shell ipc call %s %s\n' "$found" "$target" "$fn" >> "$tmp"
        echo "  $target: $found"
    done <<'LIST'
SUPER+SHIFT,e power toggle
SUPER+SHIFT,l lock lock
SUPER+ALT,v clipboard toggle
SUPER,p wallpaper toggle
SUPER,period emoji toggle
SUPER,comma settings toggle
SUPER+SHIFT,r record toggle
LIST

    cp "$MANGO" "$MANGO.bak-$(date +%s)"
    local had_ours= main_before
    [[ -f $OURS ]] && { cp "$OURS" "$old"; had_ours=1; }
    main_before=$(mktemp); cp "$MANGO" "$main_before"
    mv "$tmp" "$OURS"
    grep -qE '^source=.*chesnok-shell\.conf' "$MANGO" || printf '\nsource=%s\n' "$OURS" >> "$MANGO"

    if command -v mango >/dev/null && ! mango -p -c "$MANGO"; then
        warn "mango config xato berdi, o'zgarishlar qaytarildi"
        cat "$main_before" > "$MANGO"
        if [[ $had_ours ]]; then mv "$old" "$OURS"; else rm -f "$OURS"; fi
    fi
    rm -f "$old" "$main_before"
}

[[ ${1:-} == --binds-only ]] || packages
copy_files
binds
echo "Tayyor. Qayta kiring (logout/login). waybar ishlayotgan bo'lsa, config dan uning spawn qatorini o'chiring."
