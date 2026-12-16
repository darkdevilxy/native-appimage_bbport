#!/usr/bin/env bash
set -euo pipefail

# Stable installer entry point. Pinning the builder and patches avoids stale
# branch responses from raw.githubusercontent.com during installation.
readonly base="https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport"
readonly builder_ref="d3431e3"
readonly patch_ref="beedbb4"
readonly root="${BBPORT_ROOT:-$HOME/.local/share/bbport}"

command -v curl >/dev/null || {
    echo "bbport installer requires curl." >&2
    exit 1
}

mkdir -p "$root/.cache"
curl -fsSL "$base/$patch_ref/patches-linux-port.patch" \
    -o "$root/.cache/patches-linux-port.patch"
curl -fsSL "$base/$patch_ref/patches-launcher-update.patch" \
    -o "$root/.cache/patches-launcher-update.patch"
curl -fsSL "$base/$builder_ref/bbport-builder.sh" \
    | bash -s -- install "$@"
