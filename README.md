# chesnok-shell

chesnok-shell — a Quickshell shell for Niri on Void Linux.
Material You inspired bar with dynamic island, media player, calendar,
notifications, clipboard, screensaver, lock screen, wallpaper picker,
system tray and quick settings. Themes follow your wallpaper (pywal).

## Quick install (Void Linux + niri)

```sh
./install.sh
```

Installs packages and fonts, copies the shell and adds niri key bindings. If a key is taken, it adds Alt, Shift or Ctrl. / Paket va shriftlarni o'rnatadi, keybind qo'shadi; tugma band bo'lsa Alt, Shift yoki Ctrl qo'shiladi.

## Manual install

1. Copy the QML files to `~/.config/quickshell/chesnok-shell/`.
2. Add to Niri config (`~/.config/niri/config.kdl`):
   ```
   spawn-at-startup "qs" "-c" "chesnok-shell"
   ```
3. Add key bindings (optional):
   - `Mod+Shift+E` — power menu
   - `Mod+Shift+L` — lock screen
   - `Mod+Alt+V` — clipboard history
   - `Mod+P` — wallpaper picker
   - `Mod+period` — emoji, `Mod+comma` — settings
   - `Mod+Shift+R` — screen recording
   If a key is already bound, install.sh adds Alt, Shift or Ctrl.

```kdl
spawn-at-startup "awww-daemon"
spawn-at-startup "sh" "-c" "wl-paste --watch cliphist store"

input {
    keyboard {
        xkb {
            layout "us,ru,uz"
            options "grp:alt_shift_toggle"
        }
    }
}

binds {
    Mod+Shift+E { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "power" "toggle"; }
    Mod+Shift+L { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "lock" "lock"; }
    Mod+Alt+V   { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "clipboard" "toggle"; }
    Mod+P       { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "wallpaper" "toggle"; }
    Mod+Period  { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "emoji" "toggle"; }
    Mod+Comma   { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "settings" "toggle"; }
    Mod+Shift+R { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "record" "toggle"; }
}
```

Copy `*.js` and `emoji.json` together with the QML files. / `*.js` va `emoji.json` ni ham nusxalang.
If a key is already bound in your config, remove the old bind. / Band tugmaning eskisini o'chiring.
Emoji need an emoji font (`noto-fonts-emoji`). Emoji names: Unicode CLDR (Unicode License).
4. Log in again (or reboot) so DBus and PipeWire start.

## Mouse wheel / Sichqoncha g'ildiragi

- Clock or player / soat yoki pleyer — volume / ovoz
- Workspaces / ish stollari — switch / almashtirish
- Settings pill / sozlamalar tugmasi — brightness / yorqinlik
- Right click on player / pleyerda o'ng tugma — play, pause
- Volume slider icon / ovoz slayderi belgisi — mute / ovozsiz

## Pages / Sahifalar

- System / Tizim — CPU, memory, disk and per-app volume; click the CPU pill (right click: top) / protsessor, xotira, disk va ovoz mikseri

## Design / Dizayn

Material 3: `M3Slider`, `M3Switch`, `M3IconButton`, `StateLayer` (ripple), `QuickPage`. Animation tokens: `Motion.qml`, `Anim.qml`.

## O'rnatish

1. QML fayllarni `~/.config/quickshell/chesnok-shell/` ga nusxalang.
2. Niri sozlamasiga (`~/.config/niri/config.kdl`) qo'shing:
   ```
   spawn-at-startup "qs" "-c" "chesnok-shell"
   ```
3. Tugmalar bog'lanishlari (ixtiyoriy):
   - `Mod+Shift+E` — quvvat menyusi
   - `Mod+Shift+L` — ekran qulflash
   - `Mod+Alt+V` — clipboard tarixi
   - `Mod+P` — fon rasmi tanlash
   - `Mod+Period` — emoji, `Mod+Comma` — sozlamalar
   - `Mod+Shift+R` — ekran yozish
   Tugma band bo'lsa, install.sh Alt, Shift yoki Ctrl qo'shadi.
4. Qayta kiring (yoki reboot qiling) — DBus va PipeWire ishga tushadi.

## License

MIT
