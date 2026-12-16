#!/usr/bin/env bash
set -euo pipefail

# Native installs are rebuilt in place; no AppImage self-replacement is required.
readonly raw_base="https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main"
readonly builder="${BBPORT_BUILDER:-}"

if [[ -n "$builder" && -f "$builder" ]]; then
    exec bash "$builder" update "$@"
fi
command -v curl >/dev/null || {
    echo "bbport-update requires curl." >&2
    exit 1
}
curl -fsSL "$raw_base/bbport-builder.sh" | bash -s -- update "$@"
