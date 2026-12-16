#!/usr/bin/env bash
set -euo pipefail

readonly upstream_repo="https://github.com/Supermedo/bloodborne_pc.git"
readonly releases_api="https://api.github.com/repos/Supermedo/bloodborne_pc/releases/latest"
readonly install_root="${BBPORT_ROOT:-$HOME/.local/share/bbport}"
readonly source_dir="$install_root/source"
readonly asset_dir="$install_root/assets/fsr4_shaders"
readonly bin_dir="${XDG_BIN_HOME:-$HOME/.local/bin}"
readonly raw_base="https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main"
readonly self_dir=""

die() { echo "bbport: $*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

latest_tag() {
    python3 -c '
import json, sys
r = json.load(sys.stdin)
if r.get("draft") or r.get("prerelease") or not r.get("tag_name"):
    raise SystemExit("no stable GitHub release was found")
print(r["tag_name"])
'
}

install_dependencies() {
    local missing=() tool
    for tool in git curl python3 pkg-config cmake ninja cc; do
        have "$tool" || missing+=("$tool")
    done
    if have pkg-config && pkg-config --exists vulkan sdl3; then :; else
        missing+=("Vulkan/SDL3 development packages")
    fi
    if ! { have glslang || have glslangValidator; }; then
        missing+=("glslang")
    fi
    if have python3 && ! python3 -c '
import gi
gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
' >/dev/null 2>&1; then
        missing+=("GTK4/libadwaita PyGObject bindings")
    fi
    if ((${#missing[@]} == 0)); then return; fi

    echo "Missing build requirements: ${missing[*]}"
    local manager= packages=()
    if have apt-get; then
        manager=apt-get
        packages=(build-essential cmake ninja-build pkg-config git curl python3 python3-gi
            libgtk-4-dev libadwaita-1-dev libvulkan-dev libsdl3-dev libzydis-dev glslang-tools)
    elif have dnf; then
        manager=dnf
        packages=(gcc-c++ cmake ninja-build pkgconf-pkg-config git curl python3-gobject
            gtk4 libadwaita-devel vulkan-loader-devel vulkan-headers SDL3-devel zydis-devel glslang)
    elif have pacman; then
        manager=pacman
        packages=(base-devel cmake ninja pkgconf git curl python-gobject gtk4 libadwaita
            vulkan-headers vulkan-icd-loader sdl3 zydis glslang)
    elif have zypper; then
        manager=zypper
        packages=(gcc-c++ cmake ninja pkg-config git curl python3-gobject-Gdk
            gtk4-devel libadwaita-devel vulkan-devel SDL3-devel zydis-devel glslang)
    elif have apk; then
        manager=apk
        packages=(build-base cmake ninja pkgconf git curl python3 py3-gobject3
            gtk4.0-dev libadwaita-dev vulkan-loader-dev vulkan-headers sdl3-dev zydis-dev glslang)
    else
        die "unsupported distribution; install the missing tools/packages manually: ${missing[*]}"
    fi

    echo "The installer needs to install packages using $manager."
    read -r -p "Run the package manager with sudo? [y/N] " answer </dev/tty
    [[ "$answer" =~ ^[Yy]$ ]] || die "dependency installation cancelled"
    case "$manager" in
        apt-get) sudo apt-get update && sudo apt-get install -y "${packages[@]}" ;;
        dnf) sudo dnf install -y "${packages[@]}" ;;
        pacman) sudo pacman -Sy --needed "${packages[@]}" ;;
        zypper) sudo zypper --non-interactive install "${packages[@]}" ;;
        apk) sudo apk add "${packages[@]}" ;;
    esac
}

apply_patch_file() {
    local patch_name="$1" patch_file
    if [[ -n "$self_dir" && -f "$self_dir/$1" ]]; then
        patch_file="$self_dir/$1"
    else
        patch_file="$install_root/.cache/$1"
        mkdir -p "$(dirname "$patch_file")"
        if [[ ! -f "$patch_file" ]]; then
            curl -fsSL "$raw_base/$patch_name" -o "$patch_file"
        fi
    fi
    if git -C "$source_dir" apply --reverse --check "$patch_file" >/dev/null 2>&1; then
        return
    fi
    git -C "$source_dir" apply --check "$patch_file" ||
        die "Linux portability patch does not apply to upstream release"
    git -C "$source_dir" apply "$patch_file"
}

patch_linux_build() {
    apply_patch_file patches-linux-port.patch
    apply_patch_file patches-launcher-update.patch
}

checkout_latest() {
    mkdir -p "$install_root"
    local tag
    tag="$(curl -fsSL -H 'Accept: application/vnd.github+json' "$releases_api" | latest_tag)"
    if [[ ! -d "$source_dir/.git" ]]; then
        rm -rf "$source_dir"
        git clone --recursive --branch "$tag" "$upstream_repo" "$source_dir"
    else
        # The Linux and launcher changes are maintained as patches. Remove a partial
        # previous application and generated build files before applying them again.
        # Persistent FSR assets live outside this checkout and are not affected.
        git -C "$source_dir" reset --hard HEAD >/dev/null
        git -C "$source_dir" clean -fd >/dev/null
        git -C "$source_dir" fetch --tags --force origin
        git -C "$source_dir" checkout --force "$tag"
        git -C "$source_dir" submodule update --init --recursive
    fi
    patch_linux_build
    printf '%s\n' "$tag" > "$install_root/version"
    echo "Building SuperMedo release $tag"
}

fetch_assets() {
    mkdir -p "$asset_dir"
    # Keep the assets outside the checkout so updates never delete them.
    ln -sfn "$asset_dir" "$source_dir/fsr4_shaders"
    (cd "$source_dir" && BB_FSR4_TIERS="${BB_FSR4_TIERS:-1080 2160}" \
        bash tools/fetch_fsr4_assets.sh)
}

build() {
    local jobs="${BB_BUILD_JOBS:-}"
    if [[ -z "$jobs" ]]; then
        if have nproc; then
            jobs="$(nproc)"
        else
            jobs="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)"
        fi
    fi
    [[ "$jobs" =~ ^[1-9][0-9]*$ ]] || die "BB_BUILD_JOBS must be a positive integer"
    echo "Building with $jobs parallel jobs"
    (
        cd "$source_dir"
        export CMAKE_BUILD_PARALLEL_LEVEL="$jobs"
        export NINJAFLAGS="-j$jobs"
        BB_PGO=off BB_LTO=OFF bash build.sh
    )
}

install_wrappers() {
    mkdir -p "$bin_dir" "$HOME/.local/share/applications"
    cat > "$bin_dir/bbport" <<EOF
#!/usr/bin/env bash
set -euo pipefail
export BB_DATA_DIR=${install_root@Q}
export BB_FSR4_DIR=${asset_dir@Q}
export BBPORT_EXEC=${bin_dir@Q}/bbport
cd ${source_dir@Q}
exec python3 launcher/bbport_launcher.py "\$@"
EOF
    chmod 755 "$bin_dir/bbport"
    if [[ -f "$self_dir/bbport-updater.sh" ]]; then
        cp "$self_dir/bbport-updater.sh" "$bin_dir/bbport-update"
    else
        curl -fsSL "$raw_base/bbport-updater.sh" -o "$bin_dir/bbport-update"
    fi
    chmod 755 "$bin_dir/bbport-update"
}

main() {
    local action="${1:-install}"
    install_dependencies
    checkout_latest
    fetch_assets
    build
    install_wrappers
    echo "Installed Bloodborne BB Port in $install_root"
    echo "Launch with: $bin_dir/bbport"
    echo "Update later with: $bin_dir/bbport-update"
}

main "$@"
