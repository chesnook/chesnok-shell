#!/usr/bin/env bash
# chesnok-shell o'rnatuvchi: Void Linux + niri
#   ./install.sh               hammasi (paket, shrift, fayl, keybind)
#   ./install.sh --binds-only  faqat fayl va keybind
set -euo pipefail

SRC=$(cd "$(dirname "$0")" && pwd)
CONF=${XDG_CONFIG_HOME:-$HOME/.config}
DEST=$CONF/quickshell/chesnok-shell
NIRI=$CONF/niri/config.kdl
OURS=$CONF/niri/chesnok-shell.kdl
warn() { printf '!! %s\n' "$*" >&2; }

packages() {
    command -v xbps-install >/dev/null || { warn "xbps-install topilmadi: bu skript Void Linux uchun"; exit 1; }
    sudo xbps-install -S || warn "repo ro'yxati yangilanmadi"
    local p failed=()
    # bittalab: bitta paket topilmasa qolganlari o'rnatilaveradi
    for p in niri quickshell qt6-svg \
        nerd-fonts-symbols-ttf noto-fonts-emoji \
        NetworkManager bluez brightnessctl pipewire wireplumber \
        wl-clipboard cliphist libnotify grim slurp satty hyprpicker \
        wf-recorder wlsunset power-profiles-daemon awww pywal foot; do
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
    cp "$SRC"/shell/*.qml "$SRC"/shell/*.js "$SRC"/shell/emoji.json "$SRC"/shell/shot.sh "$SRC"/LICENSE "$DEST"/
    chmod +x "$DEST"/shot.sh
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
    done < <(sed -nE 's/^[[:space:]]*include[[:space:]].*"([^"]+)".*/\1/p' "$f")
}

# Mod+Shift+E va Shift+Mod+e bir xil bo'lishi uchun
norm() {
    local IFS='+' parts key mods
    read -ra parts <<< "${1,,}"
    key=${parts[-1]}
    unset 'parts[-1]'
    mods=$(for m in "${parts[@]}"; do
        case $m in super|win) m=mod ;; control) m=ctrl ;; esac
        echo "$m"
    done | sort -u | tr '\n' '+')
    echo "$mods$key"
}

# binds { } ichidagi tugmalar ro'yxati
used_keys() {
    awk '
        /^[[:space:]]*\/\// { next }
        { line=$0; gsub(/"([^"\\]|\\.)*"/, "\"\"", line); sub(/\/\/.*/, "", line) }
        !inb && line ~ /^[[:space:]]*binds([[:space:]]|\{|$)/ { inb=1; depth=0 }
        inb {
            if (depth==1 && match(line, /^[[:space:]]*[A-Za-z0-9_+]+/)) {
                k=substr(line, RSTART, RLENGTH); gsub(/[[:space:]]/, "", k); print k
            }
            o=gsub(/\{/, "{", line); c=gsub(/\}/, "}", line); depth+=o-c
            if (o+c && depth<=0) inb=0
        }
    ' "$@"
}

binds() {
    if [[ ! -f $NIRI ]]; then
        warn "$NIRI yo'q. niri ni bir marta ishga tushiring, keyin: ./install.sh --binds-only"
        return
    fi
    local files=() k f line tmpf b
    mapfile -t files < <(config_files "$NIRI")
    local backups=()
    # eski liquidbar/swaylock spawn/bindlari, power-off-monitors, eski Mod+P, Mod+Space, Mod+Shift+P, Mod+Shift+S va Mod+Alt+L ni izohga olamiz
    for f in "${files[@]}"; do
        tmpf=$(mktemp)
        while IFS= read -r line || [[ -n $line ]]; do
            if [[ ! $line =~ ^[[:space:]]*// ]] \
                && { grep -qE 'liquidbar|swaylock|power-off-monitors' <<< "$line" \
                    || grep -qE '^[[:space:]]*(Mod|Super)\+(P|Space|Shift\+P|Shift\+S|Alt\+L)([[:space:]]|\{)' <<< "$line"; }; then
                line="// [chesnok-shell] $line"
            fi
            printf '%s\n' "$line"
        done < "$f" > "$tmpf"
        if ! cmp -s "$f" "$tmpf"; then
            b="$f.bak-$(date +%s)"
            cp "$f" "$b"
            backups+=("$b:$f")
            cat "$tmpf" > "$f"
        fi
        rm -f "$tmpf"
    done
    declare -A used=()
    while IFS= read -r k; do used[$(norm "$k")]=1; done < <(used_keys "${files[@]}")

    local tmp=$OURS.new old=$OURS.old
    {
        echo "// chesnok-shell install.sh yaratgan. Qayta ishga tushirilsa ustidan yoziladi."
        grep -qsE '^[[:space:]]*spawn(-sh)?-at-startup.*chesnok-shell' "${files[@]}" ||
            echo 'spawn-at-startup "qs" "-c" "chesnok-shell"'
        grep -qs '^[[:space:]]*spawn.*awww-daemon' "${files[@]}" ||
            echo 'spawn-at-startup "awww-daemon"'
        grep -qs '^[[:space:]]*spawn.*cliphist store' "${files[@]}" ||
            echo 'spawn-at-startup "sh" "-c" "wl-paste --watch cliphist store"'
        echo "binds {"
    } > "$tmp"

    local want target fn base extra cand found
    while read -r want target fn; do
        # foydalanuvchi bu amalni o'zi bog'lagan bo'lsa tegmaymiz
        if grep -qsE "^[^/]*chesnok-shell.*\"$target\"[[:space:]]+\"$fn\"" "${files[@]}"; then
            echo "  $target: allaqachon bog'langan"
            continue
        fi
        found=
        for extra in "" Alt Shift Ctrl Alt+Shift Ctrl+Alt Ctrl+Shift; do
            base=${want%+*}
            cand=$base${extra:++$extra}+${want##*+}
            # Mod+Shift+E ga yana Shift qo'shilmasin
            [[ -n $extra && $(tr '+' '\n' <<< "$cand" | sort | uniq -d) ]] && continue
            if [[ -z ${used[$(norm "$cand")]:-} ]]; then found=$cand; break; fi
        done
        if [[ -z $found ]]; then warn "$target: bo'sh tugma topilmadi"; continue; fi
        used[$(norm "$found")]=1
        printf '    %s { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "%s" "%s"; }\n' "$found" "$target" "$fn" >> "$tmp"
        echo "  $target: $found"
    done <<'LIST'
Mod+Space launcher toggle
Mod+Shift+P theme toggle
Mod+Shift+E power toggle
Mod+Alt+L lock lock
Mod+Alt+V clipboard toggle
Mod+P wallpaper toggle
Mod+Period emoji toggle
Mod+Comma settings toggle
Mod+Shift+R record toggle
Mod+Shift+S shot region
Mod+F1 keys toggle
LIST
    echo "}" >> "$tmp"

    cp "$NIRI" "$NIRI.bak-$(date +%s)"
    local had_ours=
    [[ -f $OURS ]] && { cp "$OURS" "$old"; had_ours=1; }
    local main_before
    main_before=$(mktemp); cp "$NIRI" "$main_before"
    mv "$tmp" "$OURS"
    grep -q '^include "chesnok-shell.kdl"' "$NIRI" || printf '\ninclude "chesnok-shell.kdl"\n' >> "$NIRI"

    if command -v niri >/dev/null && ! niri validate -c "$NIRI"; then
        warn "niri config xato berdi, o'zgarishlar qaytarildi"
        cat "$main_before" > "$NIRI"
        if [[ $had_ours ]]; then mv "$old" "$OURS"; else rm -f "$OURS"; fi
        for f in "${backups[@]}"; do cp "${f%%:*}" "${f#*:}"; rm -f "${f%%:*}"; done
    fi
    for f in "${backups[@]}"; do rm -f "${f%%:*}"; done
    rm -f "$old" "$main_before"
}

[[ ${1:-} == --binds-only ]] || packages
copy_files
binds
echo "Tayyor. Qayta kiring (logout/login). waybar ishlayotgan bo'lsa, config dan uning spawn qatorini o'chiring."
