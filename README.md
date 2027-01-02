# chesnok-shell

A Quickshell shell for Niri on Void Linux.

Material 3 bar with dynamic island, media player, calendar, notifications,
clipboard, screensaver, lock screen, wallpaper picker, key bindings list,
system tray and quick settings. Themes follow your wallpaper (pywal).

## Screenshots

| App launcher | Theme picker |
| --- | --- |
| ![App launcher](screenshots/01-launcher.png) | ![Theme picker](screenshots/02-theme-picker.png) |

| System | Network |
| --- | --- |
| ![System](screenshots/03-system.png) | ![Network](screenshots/04-network.png) |

| Quick settings | Desktop |
| --- | --- |
| ![Quick settings](screenshots/05-quick-settings.png) | ![Desktop](screenshots/06-desktop.png) |

## Install (Void Linux + niri)

```sh
git clone https://github.com/chesnook/chesnok-shell.git
cd chesnok-shell
./install.sh
```

This installs packages and fonts, copies the shell, copies all bundled
wallpapers to `~/Pictures/wallpapers/`, and adds key bindings.
If a key is already used, it adds Alt, Shift, or Ctrl. It also comments old
`liquidbar`/`swaylock` spawn/bind lines, old `Mod+P` binds, old `Mod+Space`
binds, old `Mod+Alt+L` lock binds and the `power-off-monitors` (`Mod+Shift+P`)
bind, so `Mod+P` opens the wallpaper picker, `Mod+Space` opens the app
launcher, `Mod+Shift+P` opens the theme picker, `Mod+Alt+L` locks the screen
and the screen does not turn off.

## Manual install

1. Copy the contents of `shell/` to `~/.config/quickshell/chesnok-shell/`.
   Copy `assets/wallpapers/*` to `~/Pictures/wallpapers/`.
2. Add to the Niri config (`~/.config/niri/config.kdl`):

   ```kdl
   spawn-at-startup "qs" "-c" "chesnok-shell"
   ```

3. Add key bindings (optional):

   - `Mod+Space` — app launcher
   - `Mod+Shift+P` — theme picker
   - `Mod+Shift+E` — power menu
   - `Mod+Alt+L` — lock screen
   - `Mod+Alt+V` — clipboard history
   - `Mod+P` — wallpaper picker
   - `Mod+Period` — emoji
   - `Mod+Comma` — settings
   - `Mod+Shift+R` — screen recording
   - `Mod+F1` — key bindings list

   ```kdl
   spawn-at-startup "awww-daemon"
   spawn-at-startup "sh" "-c" "wl-paste --watch cliphist store"

   binds {
       Mod+Space   { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "launcher" "toggle"; }
       Mod+Shift+P { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "theme" "toggle"; }
       Mod+Shift+E { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "power" "toggle"; }
       Mod+Alt+L   { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "lock" "lock"; }
       Mod+Alt+V   { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "clipboard" "toggle"; }
       Mod+P       { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "wallpaper" "toggle"; }
       Mod+Period  { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "emoji" "toggle"; }
       Mod+Comma   { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "settings" "toggle"; }
       Mod+Shift+R { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "record" "toggle"; }
       Mod+F1      { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "keys" "toggle"; }
   }
   ```

   If a key is already bound, remove the old bind. Also comment out
   `Mod+Shift+P { power-off-monitors; }` if you do not want it.

4. Emoji need an emoji font (`noto-fonts-emoji`).
5. Log in again (or reboot) so DBus and PipeWire start.

## What is new

- Keys list: `Mod+F1` opens a searchable list of all niri key bindings.
  It reads the niri config and its included files each time you open it.
  The list is also in the Quick page (`Tugmalar`).
- Keys list has Uzbek, Russian and English text.
- Translation: `Tugmalar` and `Tugma yoki amal qidirish...` added to `Tr.qml`.
- Splash animation: fixed transparency of the expanding card.
- `shell.qml`: fixed a duplicate QML id in the power menu (`keys` -> `powerKeys`).
- `install.sh`: adds the `Mod+F1` binding.
- App launcher: `Mod+Space` (`qs -c chesnok-shell ipc call launcher toggle`).
- Theme picker: `Mod+Shift+P` (`qs -c chesnok-shell ipc call theme toggle`).
  `install.sh` comments old `Mod+Space` and `Mod+Shift+P` binds (including
  `power-off-monitors`).

## Wallpapers

All wallpapers are in `assets/wallpapers/`. `install.sh` copies them to
`~/Pictures/wallpapers/`. The wallpaper picker (`Mod+P`) lists that folder.
When you pick an image, the shell applies it and updates pywal colors.

## Project structure

- `shell/` — Quickshell configuration (QML files, JS files, `emoji.json`)
- `assets/wallpapers/` — bundled wallpapers
- `scripts/publish.sh` — helper to publish the repository
- `install.sh` — installer for Void Linux + niri

## Mouse wheel

- Clock or player — volume
- Workspaces — switch
- Settings pill — brightness
- Right click on player — play/pause
- Volume slider icon — mute

## Pages

- System — CPU, memory, disk and per-app volume
- Keys — searchable list of niri key bindings

## Design

Material 3: `M3Slider`, `M3Switch`, `M3IconButton`, `StateLayer`.
Animation tokens: `Motion.qml`, `Anim.qml`.

## License

MIT