#!/usr/bin/env bash
set -euo pipefail

# Curl-able entry point:
# curl -fsSL https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main/install.sh | bash
readonly raw_base="https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main"

command -v curl >/dev/null || {
    echo "bbport installer requires curl. Install curl, then run this command again." >&2
    exit 1
}
curl -fsSL "$raw_base/bbport-builder.sh" | bash -s -- install "$@"
