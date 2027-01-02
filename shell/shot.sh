#!/bin/sh
# Omarchy uslubidagi skrinshot: ekran muzlaydi, tanlanadi, clipboard + fayl
dir=$HOME/Pictures/Screenshots
mkdir -p "$dir"
file=$dir/$(date +%F_%H-%M-%S).png
freeze=
thaw() { [ -n "$freeze" ] && kill "$freeze" 2>/dev/null; freeze=; }
trap thaw EXIT

if [ "$1" = screen ]; then
    out=$(niri msg focused-output | sed -n '1s/.*(\(.*\))$/\1/p')
    grim ${out:+-o "$out"} "$file" || exit 1
else
    pgrep -x slurp >/dev/null && exit 0
    if command -v wayfreeze >/dev/null; then wayfreeze & freeze=$!
    elif command -v hyprpicker >/dev/null; then hyprpicker -r -z & freeze=$!
    fi
    [ -n "$freeze" ] && sleep 0.2
    # sudrasangiz hudud, bir bossangiz butun monitor
    area=$(slurp -o) || exit 0
    grim -g "$area" "$file" || exit 1
    thaw
fi
wl-copy -t image/png < "$file"

if command -v satty >/dev/null; then
    [ "$(notify-send -i "$file" -A default=Edit -t 8000 "Screenshot" "Tahrirlash uchun bosing")" = default ] &&
        satty --filename "$file" --output-filename "$file" --copy-command wl-copy
else
    notify-send -i "$file" "Screenshot" "$file"
fi
