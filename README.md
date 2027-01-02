# chesnok-shell

A Quickshell shell for Niri on Void Linux.

Material 3 bar with dynamic island, media player, calendar, notifications,
clipboard, screensaver, lock screen, wallpaper picker, key bindings list,
system tray and quick settings. Themes follow your wallpaper (pywal).

<p align="center">
  <img src="screenshots/chesnok.gif" alt="chesnok-shell" width="720">
</p>

<p align="center">
  Telegram: <a href="https://t.me/q0blv">@q0blv</a>
</p>

## Screenshots

<div align="center">
<table>
  <tr>
    <td align="center"><a href="screenshots/01-app-launcher.webp"><img src="screenshots/01-app-launcher.webp" width="440" alt="App launcher"></a><br><b>App launcher</b></td>
    <td align="center"><a href="screenshots/02-theme-picker.webp"><img src="screenshots/02-theme-picker.webp" width="440" alt="Theme picker"></a><br><b>Theme picker</b></td>
  </tr>
  <tr>
    <td align="center"><a href="screenshots/03-wallpaper-picker.webp"><img src="screenshots/03-wallpaper-picker.webp" width="440" alt="Wallpaper picker"></a><br><b>Wallpaper picker</b></td>
    <td align="center"><a href="screenshots/04-system.webp"><img src="screenshots/04-system.webp" width="440" alt="System"></a><br><b>System</b></td>
  </tr>
  <tr>
    <td align="center"><a href="screenshots/05-network.webp"><img src="screenshots/05-network.webp" width="440" alt="Network"></a><br><b>Network</b></td>
    <td align="center"><a href="screenshots/06-quick-settings.webp"><img src="screenshots/06-quick-settings.webp" width="440" alt="Quick settings"></a><br><b>Quick settings</b></td>
  </tr>
  <tr>
    <td align="center"><a href="screenshots/07-power-menu.webp"><img src="screenshots/07-power-menu.webp" width="440" alt="Power menu"></a><br><b>Power menu</b></td>
    <td align="center"><a href="screenshots/08-desktop.webp"><img src="screenshots/08-desktop.webp" width="440" alt="Desktop"></a><br><b>Desktop</b></td>
  </tr>
</table>
</div>

## Install (Void Linux + niri)

```sh
git clone https://github.com/chesnook/chesnok-shell.git
cd chesnok-shell
./install.sh
```

This installs packages and fonts, copies the shell, copies all bundled
wallpapers to `~/Pictures/wallpapers/`, and adds key bindings.
If a key is already used, it adds Alt, Shift, or Ctrl. It also comments old
`liquidbar`/`swaylock` spawn/bind lines, old `Mod+P`, `Mod+Space`,
`Mod+Shift+P`, `Mod+Shift+S`, and `Mod+Alt+L` binds, and the
`power-off-monitors` bind. Then `Mod+P` opens the wallpaper picker,
`Mod+Space` opens the app launcher, `Mod+Shift+P` opens the theme picker,
`Mod+Alt+L` locks the screen, `Mod+Shift+S` runs the screenshot tool, and the
screen does not turn off. `Mod+Shift+S` freezes the screen, lets you select an
area with `slurp`, copies the image to the clipboard, saves it to
`~/Pictures/Screenshots/`, and offers to open it in `satty`.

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
   - `Mod+Shift+S` — screenshot (area, or full monitor with `-o`)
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
       Mod+Shift+S { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "shot" "region"; }
       Mod+F1      { spawn "qs" "-c" "chesnok-shell" "ipc" "call" "keys" "toggle"; }
   }
   ```

   If a key is already bound, remove the old bind. Also comment out
   `Mod+Shift+P { power-off-monitors; }` if you do not want it.

4. Emoji need an emoji font (`noto-fonts-emoji`).
   Screenshots need `grim`, `slurp`, `wl-clipboard`, `libnotify`, and optional
   `satty` and `hyprpicker` (installed by `install.sh`).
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
- Lock screen: `Mod+Alt+L` (`qs -c chesnok-shell ipc call lock lock`) shows a
  blurred wallpaper and lock icon.
- Screenshot: `Mod+Shift+S` (`qs -c chesnok-shell ipc call shot region`).
  `shot.sh` freezes the screen with `hyprpicker`, selects an area with `slurp`,
  saves to `~/Pictures/Screenshots/`, copies to the clipboard, and offers
  editing with `satty`. `Recorder.qml` uses a GPU encoder when available.
- `install.sh`: copies `shot.sh`, installs `grim`, `satty`, `hyprpicker`, and
  adds the `Mod+Shift+S` binding.
- License changed to Unlicense (public domain).

## Wallpapers

All wallpapers are in `assets/wallpapers/`. `install.sh` copies them to
`~/Pictures/wallpapers/`. The wallpaper picker (`Mod+P`) lists that folder.
When you pick an image, the shell applies it and updates pywal colors.

## Project structure

- `shell/` — Quickshell configuration (QML files, JS files, `emoji.json`, `shot.sh`)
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

## Author

- GitHub: [@chesnook](https://github.com/chesnook)
- Telegram: [@q0blv](https://t.me/q0blv)

## License

[Unlicense](LICENSE) — public domain. You can use, change, and share this code for any purpose without conditions.
