#!/usr/bin/env bash
# chesnok-shell wallpaper helper
# Usage:
#   wallpaper.sh            -> random wallpaper
#   wallpaper.sh --random   -> random wallpaper
#   wallpaper.sh --restore  -> last used wallpaper, or random
#   wallpaper.sh /path/img  -> use this wallpaper
set -euo pipefail

WALL_DIR="${WALL_DIR:-$HOME/Pictures/wallpapers}"
CACHE_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/chesnok-shell-wallpaper"
AWWW=(awww img --resize crop --transition-type fade)

ensure_daemon() {
    if ! pgrep -x awww-daemon >/dev/null 2>&1; then
        awww-daemon >/dev/null 2>&1 &
        sleep 1
    fi
}

pick_random() {
    find -L "$WALL_DIR" -maxdepth 2 -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
        | shuf -n 1
}

apply() {
    local path="$1"
    [[ -f "$path" ]] || { echo "wallpaper not found: $path" >&2; exit 1; }
    ensure_daemon
    "${AWWW[@]}" "$path"
    wal -i "$path" -n -q
    printf '%s\n' "$path" > "$CACHE_FILE"
    echo "$path"
}

case "${1:-}" in
    ""|--random)
        apply "$(pick_random)"
        ;;
    --restore)
        if [[ -s "$CACHE_FILE" ]]; then
            apply "$(cat "$CACHE_FILE")"
        else
            apply "$(pick_random)"
        fi
        ;;
    *)
        apply "$1"
        ;;
esac
