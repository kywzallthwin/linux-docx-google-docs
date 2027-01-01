# linux-docx-google-docs

Open native Google Docs (shown as `.docx` on an rclone Google Drive mount)
directly in Google Docs in Firefox, while real Word `.docx` files open in
LibreOffice Writer.

## Compatibility

- **Tested:** Fedora 45, KDE Plasma 6.8.4 on Wayland, Firefox 162, rclone 1.76.1.
- **Expected to work:** most Linux desktops with XDG desktop integration, Bash, `jq`, `notify-send`, Firefox, LibreOffice, and rclone, including Fedora, Arch Linux, openSUSE, and Debian/Ubuntu/Kubuntu families.
- **Desktop environments:** desktop-independent XDG environments such as KDE Plasma, GNOME, XFCE, Cinnamon, MATE, and LXQt.
- **Caveats:** `open-docx` currently assumes Firefox at `/usr/bin/firefox`, LibreOffice at `/usr/bin/libreoffice`, and the laptop folder ID in a systemd user unit. Flatpak/Snap installs, custom paths, or non-systemd setups need edits to those assumptions.
- **Not supported as-is:** non-Linux systems.

Only Fedora 45 KDE Plasma 6.8.4 Wayland has been tested; other distributions and desktops are expected to work where the requirements are met.

## Problem

When Google Drive is mounted with `rclone mount`, native Google Docs are
exposed as `.docx` files (the export format). They are not real Word files:
on the mount they are 0-byte / size `-1` placeholders. Double-clicking one
locally just opens an empty file, or causes a browser download loop if
Firefox is the `.docx` handler.

## Solution

`open-docx` is registered as the default `.docx` handler:

| File | Opens in |
| --- | --- |
| Native Google Doc inside an rclone mount (`application/vnd.google-apps.document`) | Firefox -> Google Docs editor |
| Real Word `.docx` inside an rclone mount | LibreOffice Writer |
| Plain local `.docx` on the SSD | LibreOffice Writer |

For files inside either mount it runs:

```bash
rclone lsjson [--drive-root-folder-id=<id>] "gdrive:<relative path>" \
  --stat --metadata --config "$HOME/.config/rclone/rclone.conf"
```

and checks `Metadata["content-type"]`:

- `application/vnd.google-apps.document` -> opens
  `https://docs.google.com/document/d/<ID>/edit` in Firefox
- anything else -> `libreoffice --writer`

The default mounts are `~/GoogleDrive` and `~/GoogleDrive-Laptop`. For the
second mount the root folder ID is read automatically from
`~/.config/systemd/user/rclone-gdrive-laptop.service`
(`--drive-root-folder-id=...`). Edit the variables at the top of `open-docx`
if your mount paths or service file differ.

If a mounted file is 0 bytes and rclone cannot resolve it (e.g. offline), a
notification is shown instead of opening an empty document.

## Speed

A Drive metadata lookup costs ~2-4 s because every `rclone lsjson` call goes
over the network, so `open-docx` caches results locally:

- Cache file: `~/.cache/open-docx/cache.tsv`
  (`timestamp<TAB>path<TAB>Drive ID<TAB>content-type`).
- On a cache miss, it lists the file's whole folder once
  (`rclone lsjson --files-only --max-depth 1 --metadata`) and caches every
  `.docx` in it. The first file in a folder takes ~2 s; siblings and repeat
  opens take milliseconds.
- A short "Opening document…" notification appears on a cache miss.
- Entries expire after 7 days: a stale hit still opens immediately from cache
  and refreshes that folder in the background.
- Delete `~/.cache/open-docx/cache.tsv` to force a fresh lookup.

## Files

- `open-docx` -> installed to `~/.local/bin/open-docx`
- `google-docs.desktop.in` -> installed to
  `~/.local/share/applications/google-docs.desktop`
- `install.sh`, `uninstall.sh`

## Install

```bash
./install.sh
```

This backs up `~/.config/mimeapps.list` to
`~/.config/mimeapps.list.bak.google-docs`, installs the handler and desktop
entry, registers the MIME type, and sets it as the default for `.docx`.

## Verify

```bash
xdg-mime query default application/vnd.openxmlformats-officedocument.wordprocessingml.document
# -> google-docs.desktop
```

Then double-click:

- a 0-byte `.docx` in `~/GoogleDrive` -> opens Firefox Google Docs
- a non-zero-byte `.docx` in a mount -> opens LibreOffice Writer
- a local `.docx` -> opens LibreOffice Writer

## Requirements

- Linux with desktop integration (`xdg-mime`, `update-desktop-database`, `jq`,
  `notify-send`, Firefox, LibreOffice)
- rclone configured with a Google Drive remote named `gdrive:`
- rclone Google Drive mounts active (e.g. `systemd --user` services)

## Notes

- No uploads, copies, or caches are created.
- Edits made in Google Docs save to the Drive file; local files are never
  modified by Google Docs.
- Native Google Docs require network access to open.
- `rclone.conf` is used only to query metadata; it is never copied by this
  project.

## Rollback

```bash
./uninstall.sh
```

or restore `~/.config/mimeapps.list.bak.google-docs`, remove the installed
`open-docx` and `google-docs.desktop`, and run
`update-desktop-database ~/.local/share/applications`.

## License

MIT — see [LICENSE](LICENSE).
