# chesnok-omarchy-bar

Island-style full bar plugin for **Omarchy 4** (`omarchy-shell`, Quickshell).
It is a copy of Omarchy's built-in bar (`omarchy.bar`, MIT) with plugin id
`chesnok.bar` and entry point `Bar.qml` (MIT, see `LICENSE`).

## Install

```sh
omarchy plugin add https://github.com/chesnook/chesnok-omarchy-bar.git --enable
```

If an older copy is installed, remove it first: `omarchy plugin remove chesnok.bar`.
Without `--enable`, Omarchy asks whether to enable the plugin.

## Update and remove

```sh
omarchy plugin update chesnok.bar
omarchy plugin remove chesnok.bar
```

## Notes

- This is a full bar: it replaces the built-in `omarchy.bar`. To go back:
  `omarchy plugin enable omarchy.bar`.
- It is a copy of Omarchy's bar. When Omarchy updates its built-in bar, this
  plugin does not update by itself.
- The same files, a zip and the release are also in the `chesnok-shell` repo
  (`omarchy` branch, release `v1.1.0`).
- Validation: `omarchy plugin validate .`

## License

MIT, see `LICENSE`. Credit to Omarchy for the original bar source.
