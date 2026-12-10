#!/bin/bash
#
# Build an installable zip for Extension Manager ("Install from file") or
# `gnome-extensions install`.
#
# Unlike the extensions.gnome.org upload, a local install does not compile the
# GSettings schema, so gschemas.compiled is included in the zip here.
#
# Usage: ./package.sh [OUTPUT_DIR]   (default: ./dist)
#

set -e

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
SRC_DIR="$SCRIPT_DIR/src"
UUID="zstatustray@zunkun.github.com"
OUT_DIR="${1:-$SCRIPT_DIR/dist}"
OUTPUT_FILE="$OUT_DIR/$UUID.shell-extension.zip"

echo "Packaging ZStatusTray..."

glib-compile-schemas "$SRC_DIR/schemas"

mkdir -p "$OUT_DIR"
rm -f "$OUTPUT_FILE"

# python3 replaces `zip`/`gnome-extensions pack`: it needs no extra packages
# and writes explicit directory entries, which `gnome-extensions install`
# requires (it fails to copy a zip whose directories are implicit).
python3 - "$SRC_DIR" "$OUTPUT_FILE" <<'PY'
import os
import sys
import zipfile

src, out = sys.argv[1], sys.argv[2]
files = ["extension.js", "iconLookup.js", "prefs.js", "metadata.json", "stylesheet.css"]
dirs = ["schemas", "icons"]

with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as archive:
    for name in files:
        archive.write(os.path.join(src, name), name)
    for name in dirs:
        archive.writestr(f"{name}/", b"")
        for dirpath, _, filenames in os.walk(os.path.join(src, name)):
            for filename in filenames:
                if filename == "gschemas.compiled":
                    continue  # added once, below
                path = os.path.join(dirpath, filename)
                arcname = os.path.relpath(path, src)
                archive.write(path, arcname)
    archive.write(os.path.join(src, "schemas", "gschemas.compiled"),
                  "schemas/gschemas.compiled")
PY

echo ""
echo "Package created: $OUTPUT_FILE"
echo ""
unzip -l "$OUTPUT_FILE"
