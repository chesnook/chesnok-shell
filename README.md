# chesnok-omarchy-bar

Island-style full bar plugin for **Omarchy 4** (`omarchy-shell`, Quickshell).
It is a copy of Omarchy's built-in bar (`omarchy.bar`, MIT) packaged as a
third-party plugin: `chesnok.bar`. The entry point is `Bar.qml`.

## Install

Use `omarchy plugin add` with this repository URL:

```sh
omarchy plugin add https://github.com/chesnook/chesnok-omarchy-bar.git --enable
```

If an older copy of this plugin is installed, remove it first:

```sh
omarchy plugin remove chesnok.bar
```

Without `--enable`, Omarchy asks whether to enable the plugin after it clones
and validates it. Plugins run unsandboxed inside the shell process, so read
the code before you enable it.

There is always exactly one bar. Enabling this plugin replaces the built-in
`omarchy.bar`. To go back to the built-in bar:

```sh
omarchy plugin enable omarchy.bar
```

## Update and remove

```sh
omarchy plugin update chesnok.bar
omarchy plugin remove chesnok.bar
```

`omarchy plugin update chesnok.bar` does a fast-forward pull of the plugin
checkout. It shows the diff before applying it and refuses to overwrite local
changes.

## What is inside

- `manifest.json` — plugin manifest (id `chesnok.bar`, kind `bar`, entry
  point `Bar.qml`)
- `Bar.qml`, `BarModel.js` — the bar itself
- `widgets/` — bar widgets (`omarchy.*` ids): active window, indicators,
  keyboard layout, menu bar, microphone, screen title, spacer, tray, window
  list, workspaces
- `indicators/` — status indicators used by the Indicators widget: dictation,
  DND, night light, passwordless login, passwordless sudo, reminder, remote
  session, screen recording, stay awake
- `LICENSE` — MIT

## Notes

- This is a full copy of Omarchy's bar. When Omarchy updates its built-in bar,
  this plugin does not update by itself; copy the changes and push them to
  this repository.
- Widget layout and settings stay in `~/.config/omarchy/shell.json`, in the
  `bar:` subtree, like the built-in bar. Widget ids do not change, so an
  existing bar layout keeps working.
- Because this is a replacement bar, service-backed third-party widgets may
  have reduced function here. Switch back to `omarchy.bar` if such a widget
  needs its companion service.
- The files are also kept in the `chesnok-shell` repository (`omarchy` branch,
  release `v1.1.0`). This repository is the install source.
- Check the plugin with `omarchy plugin validate .`

## Troubleshooting

- `plugin id 'chesnok.bar' is already used`: remove the old copy first with
  `omarchy plugin remove chesnok.bar`, then add it again.
- `failed to clone`: check the URL and your network connection.
- `refusing to add: validation failed`: run `omarchy plugin validate .` and
  fix the reported item.

## License

MIT. See `LICENSE`. Credit to Omarchy for the original `omarchy.bar` source.
