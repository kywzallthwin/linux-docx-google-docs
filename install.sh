#!/usr/bin/env bash
# Install the open-docx handler and register it as the default .docx opener.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
bin="$HOME/.local/bin"
apps="$HOME/.local/share/applications"
mime="$HOME/.config/mimeapps.list"
docx="application/vnd.openxmlformats-officedocument.wordprocessingml.document"

mkdir -p "$bin" "$apps" "$HOME/.config"

install -m 755 "$here/open-docx" "$bin/open-docx"

sed "s|@OPEN_DOCX@|$bin/open-docx|g" "$here/google-docs.desktop.in" \
  > "$apps/google-docs.desktop"
chmod 644 "$apps/google-docs.desktop"

if [ -f "$mime" ] && [ ! -f "$mime.bak.google-docs" ]; then
  cp -a "$mime" "$mime.bak.google-docs"
fi

update-desktop-database "$apps" >/dev/null 2>&1 || true

# Replace existing docx associations with the handler.
if [ -f "$mime" ]; then
  tmp="$(mktemp)"
  sed "s|^$docx=.*$|$docx=google-docs.desktop;|" "$mime" > "$tmp"
  cat "$tmp" > "$mime"
  rm -f "$tmp"
fi
xdg-mime default google-docs.desktop "$docx"

echo "Installed. Default .docx handler:"
xdg-mime query default "$docx"
