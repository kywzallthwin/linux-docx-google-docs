#!/usr/bin/env bash
# Remove the open-docx handler and restore the previous .docx association.
set -euo pipefail

apps="$HOME/.local/share/applications"
mime="$HOME/.config/mimeapps.list"

rm -f "$HOME/.local/bin/open-docx" "$apps/google-docs.desktop"

if [ -f "$mime.bak.google-docs" ]; then
  cp -a "$mime.bak.google-docs" "$mime"
fi

update-desktop-database "$apps" >/dev/null 2>&1 || true

echo "Uninstalled."
