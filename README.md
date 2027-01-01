# chesnok-shell

A Quickshell shell for mangowm on Void Linux.

Material 3 bar with dynamic island, media player, calendar, notifications,
clipboard, screensaver, lock screen, wallpaper picker, system tray and quick
settings. Themes follow your wallpaper (pywal).

The `main` branch of the repository is the niri version.
The `mango` branch and this archive are the mangowm version.

## Install (Void Linux + mangowm)

Clone the `mango` branch and run `install.sh`:

```sh
git clone -b mango https://github.com/chesnook/chesnok-shell.git
cd chesnok-shell
./install.sh
```

For the niri version, clone the default branch instead:

```sh
git clone https://github.com/chesnook/chesnok-shell.git
cd chesnok-shell
./install.sh
```

You can also download `chesnok-shell-mango.zip` from the
[releases page](https://github.com/chesnook/chesnok-shell/releases) and run
`unzip chesnok-shell-mango.zip && cd chesnok-shell && ./install.sh`.

`install.sh` installs packages and fonts, copies the shell, copies all bundled
wallpapers to `~/Pictures/wallpapers/`, and adds key bindings.
If a key is already used, it adds Alt, Shift, or Ctrl.
Use `./install.sh --binds-only` to skip package installation.
Run it as your normal user, not with `sudo`.

If `waybar` runs, remove its spawn line from your mangowm config.

## Manual install

1. Copy the contents of `shell/` to `~/.config/quickshell/chesnok-shell/`:

   ```sh
   mkdir -p ~/.config/quickshell/chesnok-shell
   cp shell/*.qml shell/*.js shell/emoji.json LICENSE ~/.config/quickshell/chesnok-shell/
   ```

2. Copy `assets/wallpapers/*` to `~/Pictures/wallpapers/`:

   ```sh
   mkdir -p ~/Pictures/wallpapers
   cp -n assets/wallpapers/* ~/Pictures/wallpapers/
   ```

3. Copy `/etc/mango/config.conf` to `~/.config/mango/config.conf` if you have
   none, then add:

   ```ini
   exec_once=qs -c chesnok-shell
   exec_once=awww-daemon
   exec_once=wl-paste --watch cliphist store

   bind=SUPER+SHIFT,e,spawn,qs -c chesnok-shell ipc call power toggle
   bind=SUPER+SHIFT,l,spawn,qs -c chesnok-shell ipc call lock lock
   bind=SUPER+ALT,v,spawn,qs -c chesnok-shell ipc call clipboard toggle
   bind=SUPER,p,spawn,qs -c chesnok-shell ipc call wallpaper toggle
   bind=SUPER,period,spawn,qs -c chesnok-shell ipc call emoji toggle
   bind=SUPER,comma,spawn,qs -c chesnok-shell ipc call settings toggle
   bind=SUPER+SHIFT,r,spawn,qs -c chesnok-shell ipc call record toggle
   ```

   If a key is already bound, remove the old bind.

4. Screenshots need `grim` and `slurp`.
5. Emoji need an emoji font (`noto-fonts-emoji`).
6. Log in again (or reboot) so DBus and PipeWire start.

## Key bindings

| Action            | Key             | Command                                     |
|-------------------|-----------------|---------------------------------------------|
| Power menu        | `SUPER+SHIFT+E` | `qs -c chesnok-shell ipc call power toggle` |
| Lock screen       | `SUPER+SHIFT+L` | `qs -c chesnok-shell ipc call lock lock` |
| Clipboard history | `SUPER+ALT+V`   | `qs -c chesnok-shell ipc call clipboard toggle` |
| Wallpaper picker  | `SUPER+P`       | `qs -c chesnok-shell ipc call wallpaper toggle` |
| Emoji picker      | `SUPER+Period`  | `qs -c chesnok-shell ipc call emoji toggle` |
| Settings          | `SUPER+Comma`   | `qs -c chesnok-shell ipc call settings toggle` |
| Screen recording  | `SUPER+SHIFT+R` | `qs -c chesnok-shell ipc call record toggle` |

All keys are optional. You can change them in your mangowm config.

Settings are saved in `~/.config/chesnok-shell.json`. Delete it to reset them.

## Wallpapers

All wallpapers are in `assets/wallpapers/` (38 images). `install.sh` copies
them to `~/Pictures/wallpapers/`. The archive is about 141 MB because of these
images. The shell code itself is less than 1 MB.

The wallpaper picker (`SUPER+P`) lists that folder. It shows `.jpg`, `.jpeg`,
`.png` and `.webp` files. When you pick an image, the shell applies it with
`awww` and updates pywal colors. Put your own images into
`~/Pictures/wallpapers/`.

## Project structure

- `shell/` — Quickshell configuration (QML files, JS files, `emoji.json`)
- `assets/wallpapers/` — bundled wallpapers
- `scripts/publish.sh` — helper to publish the repository
- `install.sh` — installer for Void Linux + mangowm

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

## Uninstall

1. Remove `~/.config/quickshell/chesnok-shell/`.
2. Remove the `source=...chesnok-shell.conf` line from
   `~/.config/mango/config.conf` and delete
   `~/.config/mango/chesnok-shell.conf`.
3. Remove `~/Pictures/wallpapers/` if you do not need the wallpapers.

## License

MIT
