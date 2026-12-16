#!/usr/bin/env bash
set -euo pipefail

# Curl-able entry point:
# curl -fsSL https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main/install.sh | bash
readonly raw_base="https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main"
script_source="${BASH_SOURCE[0]:-}"

if [[ -n "$script_source" && -f "${script_source%/*}/bbport-builder.sh" ]]; then
    exec bash "${script_source%/*}/bbport-builder.sh" install "$@"
fi

command -v curl >/dev/null || {
    echo "bbport installer requires curl. Install curl, then run this command again." >&2
    exit 1
}
curl -fsSL "$raw_base/bbport-builder.sh" | bash -s -- install "$@"
