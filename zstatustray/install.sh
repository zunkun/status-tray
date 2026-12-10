#!/bin/bash
#
# ZStatusTray Extension - Install Script
#
# Installs this independent fork (UUID zstatustray@local) alongside the
# original Status Tray extension, to
# ~/.local/share/gnome-shell/extensions/zstatustray@local
#
# Usage: ./install.sh [--symlink]
#   --symlink  link back to this folder for development (changes take effect
#              after a shell restart / relogin)
#

set -e

EXTENSION_UUID="zstatustray@local"
EXTENSIONS_DIR="$HOME/.local/share/gnome-shell/extensions"
SRC_DIR="$(cd "$(dirname "$0")/src" && pwd)"
TARGET_DIR="$EXTENSIONS_DIR/$EXTENSION_UUID"
SCHEMA_DIR="$SRC_DIR/schemas"

echo "ZStatusTray Extension Installer"
echo "================================"
echo ""
echo "Source: $SRC_DIR"
echo "Target: $TARGET_DIR"
echo ""

# Compile GSettings schemas
if [ -d "$SCHEMA_DIR" ]; then
    echo "Compiling GSettings schemas..."
    glib-compile-schemas "$SCHEMA_DIR"
    echo "  OK Schemas compiled"
    echo ""
fi

mkdir -p "$EXTENSIONS_DIR"

# Remove existing installation (symlink or directory)
if [ -L "$TARGET_DIR" ]; then
    echo "Removing existing symlink..."
    rm "$TARGET_DIR"
elif [ -d "$TARGET_DIR" ]; then
    echo "Removing existing directory..."
    rm -rf "$TARGET_DIR"
fi

if [ "$1" == "--symlink" ]; then
    echo "Installing (symlink mode for development)..."
    ln -s "$SRC_DIR" "$TARGET_DIR"
else
    echo "Installing (copy mode)..."
    cp -r "$SRC_DIR" "$TARGET_DIR"
fi

echo ""
echo "Installation complete!"
echo ""
echo "To enable the extension:"
echo "  gnome-extensions enable $EXTENSION_UUID"
echo ""
echo "To restart GNOME Shell:"
echo "  - X11: Alt+F2 -> type 'r' -> Enter"
echo "  - Wayland: Log out and log back in"
echo ""
echo "To view logs:"
echo "  journalctl -f -o cat /usr/bin/gnome-shell | grep ZStatusTray"
echo ""
