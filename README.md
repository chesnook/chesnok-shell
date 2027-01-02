# chesnok-omarchy-bar

An island-style full bar plugin for **Omarchy 4** (`omarchy-shell`, Quickshell).
It is a copy of Omarchy's built-in bar (`omarchy.bar`, MIT license) packaged as a
third-party plugin: `chesnok.bar`.

- Plugin id: `chesnok.bar`
- Plugin kind: `bar` (full bar, replaces the built-in bar)
- Entry point: `Bar.qml`
- Minimum Omarchy: 4 (needs the plugin system of `omarchy-shell`)
- License: MIT (see `LICENSE`)

This bar lives in the `omarchy` branch of the
[chesnok-shell](https://github.com/chesnook/chesnok-shell) repository.
The `main` branch is the niri shell and the `mango` branch is the mangowm shell.
The files are not part of the default branch, so `omarchy plugin add <repo-url>`
does not work directly with the repository URL. Use one of the two methods
below (release zip or branch clone).

## What is inside

```
manifest.json          plugin manifest (id, name, version, kinds, entry point)
Bar.qml                main bar UI
BarModel.js            helpers for bar items and widgets
widgets/               bar widgets and their *.manifest.json files
indicators/            status indicators used by the Indicators widget
LICENSE                MIT license
README.md              this file
```

### Bundled widgets

Each widget has a `*.manifest.json` next to its QML file. They are copied from
Omarchy's built-in bar, so their ids stay `omarchy.*` and existing bar layout
entries keep working with this bar.

| Widget | Manifest id | Notes |
| --- | --- | --- |
| Active window | `omarchy.active-window` | Focused window title |
| Indicators | `omarchy.indicators` | Manual state indicators |
| Keyboard layout | `omarchy.keyboard-layout` | Current keyboard layout |
| Menu bar | `omarchy.menu-bar` | App menu bar |
| Microphone | `omarchy.microphone` | Microphone state |
| Screen title | `omarchy.screen-title` | Screen title |
| Spacer | `omarchy.spacer` | Empty space between widgets |
| Tray | `omarchy.tray` | System tray |
| Window list | `omarchy.window-list` | Open windows |
| Workspaces | `omarchy.workspaces` | Workspace switcher |

`ActiveWindow.manifest.json` also clones `OpenWindows.qml` for the open windows
popup.

### Bundled indicators

`widgets/Indicators.qml` uses the files in `indicators/`:

- `Dictation`
- `Dnd` (do not disturb)
- `NightLight`
- `PasswordlessLogin`
- `PasswordlessSudo`
- `Reminder`
- `RemoteSession`
- `ScreenRecording`
- `StayAwake`

## Requirements

- Omarchy 4 with `omarchy-shell` and its `omarchy plugin` command
- A running graphical session (Quickshell / Wayland)
- No extra packages and no install script are needed; the plugin has no build
  step. `omarchy plugin add` only clones the repo, validates `manifest.json`
  and enables the plugin.

Plugins run unsandboxed inside the long-lived shell process. Read the code
before you enable it. This plugin is a copy of Omarchy's own `omarchy.bar`
source, so it behaves like the built-in bar.

## Install

### Option A — from the release zip

The release asset `chesnok-omarchy-bar.zip` contains this folder as a ready
git repository (including `.git`). The plugin installer runs `git clone` on
the path you give it, so keep the folder a git repo.

```sh
unzip chesnok-omarchy-bar.zip
cd chesnok-omarchy-bar
omarchy plugin add "$PWD" --enable
```

If you leave out `--enable`, Omarchy asks whether to enable the plugin.

### Option B — clone the `omarchy` branch

```sh
git clone -b omarchy https://github.com/chesnook/chesnok-shell.git chesnok-omarchy-bar
cd chesnok-omarchy-bar
omarchy plugin add "$PWD" --enable
```

### Option C — direct URL (only after you publish it as its own repo)

If you later copy this branch into its own repository whose default branch has
`manifest.json` at the root, then the short form works:

```sh
omarchy plugin add https://github.com/USERNAME/chesnok-omarchy-bar.git --enable
```

### Before you install

- Remove an older copy of this plugin first:
  `omarchy plugin remove chesnok.bar`
- If you installed an earlier version with an `install.sh` that used the
  username prefix (`$USER.bar`, for example `chesnok.bar`), remove that id too.
  If it has the same id, the remove command is the same.
- There is always exactly one bar. Enabling this plugin replaces the built-in
  `omarchy.bar`. To go back, enable `omarchy.bar` again or remove `chesnok.bar`.

## Enable, disable, update, remove

```sh
omarchy plugin list                    # find chesnok.bar and its state
omarchy plugin enable chesnok.bar     # turn the bar on
omarchy plugin disable chesnok.bar    # turn it off (built-in bar returns)
omarchy plugin remove chesnok.bar     # remove the plugin
```

Update behaviour:

- Installed from a clone of the `omarchy` branch: `omarchy plugin update
  chesnok.bar` pulls fast-forward changes from the local repo you added. To
  get new changes from GitHub, first run `git pull` in your source clone, then
  run `omarchy plugin update chesnok.bar`.
- Installed from the release zip: the zip has no remote, so update by
  removing and re-adding the new zip:
  `omarchy plugin remove chesnok.bar`, unzip the new release, then
  `omarchy plugin add "$PWD" --enable`.
- `omarchy plugin update chesnok.bar` shows the diff before applying it and
  refuses to overwrite local changes.

Local changes: Omarchy reloads plugin code when you save a file under
`~/.config/omarchy/plugins/chesnok.bar/`. Keep edits in the source clone too,
or `omarchy plugin update` may refuse to overwrite them.

## Bar layout and settings

The bar reads its layout and settings from `~/.config/omarchy/shell.json`, in
the `bar:` subtree, like the built-in bar:

- position (top/bottom)
- background
- layout (sections: left, centerBegin, center, centerEnd, tray, right and the
  widget ids inside them)

The host shell injects `barConfig`, `barWidgetRegistry`, `pluginRegistry`,
`shell` and `manifest` into `Bar.qml`. Widget ids are the `omarchy.*` ids from
the table above. Widget placement is managed by Omarchy (bar settings or
`Setup > Plugins`), not by this repo.

Because this is a replacement bar, it can render installed widgets, but
service-backed third-party widgets may have reduced function here: the bar is
not allowed to request another plugin's live service object. Switch back to
`omarchy.bar` if such a widget needs its companion service.

## Validation and checks

Run the same checks as the installer before publishing or after editing:

```sh
omarchy plugin validate .
```

Checks include: valid JSON, numeric `schemaVersion: 1`, required fields
(`id`, `name`, `version`, `kinds`, `entryPoints`), a non-reserved id, safe
relative entry points that exist, and no symlinks in the folder. The bundled
widget manifests keep their `omarchy.*` ids; this top-level manifest uses
`chesnok.bar`.

## Upstream and maintenance

- Based on Omarchy's built-in bar (`omarchy.bar`), MIT. See `LICENSE`.
- This is a full copy. When Omarchy updates its built-in bar, this plugin does
  not update by itself. Copy new upstream changes into the `omarchy` branch
  and make a new release asset.
- `chesnok-shell` `main` branch = niri version; `mango` branch = mangowm
  version; `omarchy` branch = this Omarchy bar plugin.
- Release asset name: `chesnok-omarchy-bar.zip`.

## Troubleshooting

- `plugin id 'chesnok.bar' is already used`: remove the old plugin first:
  `omarchy plugin remove chesnok.bar`.
- `failed to clone`: the path is not a git repository. Use the release zip
  (it contains `.git`) or a git clone, not a plain file copy.
- `refusing to add: validation failed`: run `omarchy plugin validate .` in the
  plugin folder and fix the reported field or file.
- `plugin add` option `--enable` missing: Omarchy asks whether to enable. Or
  run `omarchy plugin enable chesnok.bar`.
- Bar disappears after enabling: enable the built-in bar back with
  `omarchy plugin enable omarchy.bar`, then check the shell logs.
- Existing widget layout missing: this bar uses the same `omarchy.*` widget
  ids. Check `bar:` layout in `~/.config/omarchy/shell.json`.

## License

MIT. See `LICENSE`. Credit to Omarchy for the original `omarchy.bar` source.
