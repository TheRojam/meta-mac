#!/usr/bin/env bash
set -euo pipefail

# We will be using the `meta` key as mac-os 'Cmd' key, so we
# must prevent it from triggering the desktop's launcher overlay:
if [[ "${XDG_CURRENT_DESKTOP:-}" == *"KDE"* ]]; then
  # KDE Plasma: disable the Meta-only shortcut that opens the application menu
  kwriteconfig6 --file "$HOME/.config/kwinrc" --group ModifierOnlyShortcuts --key Meta "" 2>/dev/null \
    || kwriteconfig5 --file "$HOME/.config/kwinrc" --group ModifierOnlyShortcuts --key Meta ""
  qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || qdbus org.kde.KWin /KWin reconfigure 2>/dev/null || true
else
  # GNOME: prevent Meta from triggering the activities overlay
  gsettings set org.gnome.mutter overlay-key ''
fi

# Pick the keyd config variant matching the current desktop
# (default.conf = GNOME, default-kde-plasma.conf = KDE Plasma)
CONF="keyd/default.conf"
if [[ "${XDG_CURRENT_DESKTOP:-}" == *"KDE"* ]]; then
  CONF="keyd/default-kde-plasma.conf"
fi

sudo mkdir -p /etc/keyd/
sudo cp "$CONF" /etc/keyd/default.conf

# Construct the app.conf file from apps/*.conf dir
DIR="$HOME/.config/keyd/"
mkdir -p "$DIR"
echo "" > "$DIR/app.conf"
(
  cd apps
  for APP in *.conf; do
    cat "$APP" >> "$DIR/app.conf"
    (echo && echo) >> "$DIR/app.conf"
  done
)

# Make sure keyd-application-mapper runs at login so the app-specific
# bindings in app.conf are applied on window focus changes.
# (On GNOME it installs a shell extension automatically on first run;
#  on KDE/X11/Sway we add an autostart entry.)
AUTOSTART="$HOME/.config/autostart/keyd-application-mapper.desktop"
if [[ ! -f "$AUTOSTART" && "${XDG_CURRENT_DESKTOP:-}" != *"GNOME"* ]]; then
  mkdir -p "$HOME/.config/autostart"
  cat > "$AUTOSTART" <<'EOF'
[Desktop Entry]
Type=Application
Name=keyd-application-mapper
Exec=keyd-application-mapper -d
EOF
fi

echo "Done. Reload keyd with: sudo keyd reload"
