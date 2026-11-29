#!/usr/bin/env bash
# Installs this fork's updater for the current user, from this folder:
#
#   ~/.local/bin/neo-update, neo-update-on-wake        the scripts
#   ~/.config/systemd/user/neo-update.{service,timer}  daily run
#   ~/.config/systemd/user/neo-update-wake.service     run on wake from sleep
#   ~/.local/share/applications/neo.desktop            the launcher entry
#   ~/.local/share/icons/neo.png                       its icon (build/icon.png)
#
# Then turns on the timer and the wake watcher. Run it again after changing
# any of these files: it replaces the installed copies.
#
#   scripts/linux/install.sh

set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
bin="$HOME/.local/bin"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
appimage="$HOME/Applications/NEO.AppImage"

missing=""
for cmd in git node npm notify-send gdbus stdbuf systemctl getent; do
  command -v "$cmd" >/dev/null || missing="$missing $cmd"
done
[ -z "$missing" ] || echo "Warning: the updater needs these, which aren't installed:$missing"
git -C "$repo" remote get-url fork >/dev/null 2>&1 \
  || echo "Warning: this clone has no remote named 'fork', so the updater can't push main to your fork."

install -Dm755 "$here/neo-update" "$bin/neo-update"
# the script looks for the clone in ~/Projects/neo; point it here if it's elsewhere
if [ "$repo" != "$HOME/Projects/neo" ]; then
  sed -i "s|^REPO=.*|REPO=\"$repo\"|" "$bin/neo-update"
fi
install -Dm755 "$here/neo-update-on-wake" "$bin/neo-update-on-wake"
for unit in neo-update.service neo-update.timer neo-update-wake.service; do
  install -Dm644 "$here/$unit" "$units/$unit"
done
install -Dm644 "$repo/build/icon.png" "$icons/neo.png"
mkdir -p "$apps" "$(dirname "$appimage")"
sed -e "s|@APPIMAGE@|$appimage|" -e "s|@ICON@|$icons/neo.png|" "$here/neo.desktop" > "$apps/neo.desktop"

systemctl --user daemon-reload
systemctl --user enable --now neo-update.timer
systemctl --user enable neo-update-wake.service
systemctl --user restart neo-update-wake.service # so a changed watcher takes over

echo "Installed. The updater runs daily and on every wake from sleep."
echo "Clone: $repo"
[ -f "$appimage" ] || echo "No AppImage yet; build and install the first one now with: systemctl --user start neo-update.service"
