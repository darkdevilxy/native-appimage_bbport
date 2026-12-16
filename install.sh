#!/usr/bin/env bash
set -euo pipefail

# Curl-able entry point:
# curl -fsSL https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main/install.sh | bash
readonly raw_base="https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main"

if [[ -f "${BASH_SOURCE[0]%/*}/bbport-builder.sh" ]]; then
    exec bash "${BASH_SOURCE[0]%/*}/bbport-builder.sh" install "$@"
fi

command -v curl >/dev/null || {
    echo "bbport installer requires curl. Install curl, then run this command again." >&2
    exit 1
}
curl -fsSL "$raw_base/bbport-builder.sh" | bash -s -- install "$@"
