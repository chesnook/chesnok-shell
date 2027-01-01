# chesnok-shell

A Quickshell shell for Niri on Void Linux.

Material 3 bar with dynamic island, media player, calendar, notifications,
clipboard, screensaver, lock screen, wallpaper picker, system tray and quick
settings. Themes follow your wallpaper (pywal).

## Install (Void Linux + niri)

```sh
git clone https://github.com/chesnook/chesnok-shell.git
cd chesnok-shell
./install.sh
```

This installs packages and fonts, copies the shell, copies all bundled
wallpapers to `~/Pictures/wallpapers/`, and adds key bindings.
If a key is already used, it adds Alt, Shift, or Ctrl.

## Manual install

1. Copy the QML files, `*.js`, `emoji.json`, and `wallpaper.sh` to
   `~/.config/quickshell/chesnok-shell/`.
   Copy `wallpapers/*` to `~/Pictures/wallpapers/`.
2. Add to the Niri config (`~/.config/niri/config.kdl`):

   ```kdl
   spawn-at-startup "qs" "-c" "chesnok-shell"
   ```

3. Add key bindings (optional):

   - `Mod+Shift+E` — power menu
   - `Mod+Shift+L` — lock screen
   - `Mod+Alt+V` — clipboard history
   - `Mod+P` — wallpaper picker
   - `Mod+Period` — emoji
   - `Mod+Comma` — settings
   - `Mod+Shift+R` — screen recording

   ```kdl
   spawn-at-startup "awww-daemon"
   spawn-at-startup "sh" "-c" "$HOME/.config/quickshell/chesnok-shell/wallpaper.sh --restore"
   spawn-at-startup "sh" "-c" "wl-paste --watch cliphist store"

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

   If a key is already bound, remove the old bind.

4. Emoji need an emoji font (`noto-fonts-emoji`).
5. Log in again (or reboot) so DBus and PipeWire start.

## Wallpapers

All wallpapers are in `wallpapers/`. `install.sh` copies them to
`~/Pictures/wallpapers/`. The wallpaper picker (`Mod+P`) lists that folder.

Use the helper script to set a wallpaper and update pywal colors:

```sh
~/.config/quickshell/chesnok-shell/wallpaper.sh            # random
~/.config/quickshell/chesnok-shell/wallpaper.sh --random   # random
~/.config/quickshell/chesnok-shell/wallpaper.sh --restore  # last used
~/.config/quickshell/chesnok-shell/wallpaper.sh /path/img  # one image
```

The script starts `awww-daemon` if needed.

## Mouse wheel

- Clock or player — volume
- Workspaces — switch
- Settings pill — brightness
- Right click on player — play/pause
- Volume slider icon — mute

## Pages

- System — CPU, memory, disk and per-app volume

## Design

Material 3: `M3Slider`, `M3Switch`, `M3IconButton`, `StateLayer`.
Animation tokens: `Motion.qml`, `Anim.qml`.

## License

MIT
```