#!/usr/bin/env bash
set -euo pipefail

# Native installs are rebuilt in place; no AppImage self-replacement is required.
readonly raw_base="https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main"
readonly builder="${BBPORT_BUILDER:-}"
parent_pid=
restart=0
while (($#)); do
    case "$1" in
        --parent-pid) parent_pid="${2:?missing PID}"; shift 2 ;;
        --restart) restart=1; shift ;;
        *) shift ;;
    esac
done

if [[ -n "$parent_pid" ]]; then
    while kill -0 "$parent_pid" 2>/dev/null; do sleep 1; done
fi

if [[ -n "$builder" && -f "$builder" ]]; then
    bash "$builder" update
else
    command -v curl >/dev/null || {
        echo "bbport-update requires curl." >&2
        exit 1
    }
    curl -fsSL "$raw_base/bbport-builder.sh" | bash -s -- update
fi

if ((restart)); then
    exec "${XDG_BIN_HOME:-$HOME/.local/bin}/bbport"
fi
