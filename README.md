# Native Linux BB Port Builder

This repository contains only the Linux builder, installer, and updater. It does not
vendor the upstream game source, generated binaries, or FSR assets.

Install from a checkout:

```bash
bash install.sh
```

Or use the curl-able installer:

```bash
curl -fsSL https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main/install.sh | bash
```

For a cache-independent pinned installer:

```bash
curl -fsSL https://raw.githubusercontent.com/darkdevilxy/native-appimage_bbport/main/install-direct.sh | bash
```

The installer:

- resolves the latest stable release from `Supermedo/bloodborne_pc`;
- asks before using `sudo` to install dependencies;
- applies the maintained Linux portability patch;
- initializes submodules and builds native Linux binaries;
- fetches FSR4 assets locally, outside Git;
- installs under `~/.local/share/bbport`;
- creates `~/.local/bin/bbport`, `~/.local/bin/bbport-update`, and a desktop entry.

`bbport-update` repeats the latest-release checkout, asset fetch, and native build.
Unsupported distributions are reported rather than modified.

Builds use all detected CPU cores by default. Set `BB_BUILD_JOBS` to override this,
for example:

```bash
BB_BUILD_JOBS=8 bbport-update
```

The launcher's **Maintenance** tab can fetch the official AMD SDK 2.4 DLLs and generate
FSR 4.1.2 assets. The DLLs remain local and generated assets are stored under
`~/.local/share/bbport/assets/`.

FSR 4.1.2 generation records the AMD Windows DLLs through Proton/umu and translates
the captured D3D12 replay into Linux assets. The Maintenance log reports DLL download,
tool-build, and `FSR capture N/20` progress. Capture uses the first installed
compatibility Proton (GE-Proton, Proton-GE, or Proton-CachyOS), the host Radeon Vulkan
ICD through the Nix/umu sandbox, and all available CPU cores for compiler steps.
Each capture is bounded to 120 seconds so a missing GPU/runtime dependency fails with a
diagnostic instead of hanging indefinitely. Set `FSR4CAP_TIMEOUT` to change the limit.

For a manual generation run:

```bash
cd ~/.local/share/bbport/source
FSR_VERSION=4.1.2 tools/fsr4cap/build_assets.sh \
  ~/.local/share/bbport/assets/fsr4_sdk_2.4/amd_fidelityfx_upscaler_dx12.dll \
  ~/.local/share/bbport/assets/fsr4_sdk_2.4/amd_fidelityfx_loader_dx12.dll
```

The capture environment requires a working Vulkan driver and an installed Proton
compatibility tool. If a previous attempt is stuck, stop only the capture executable
before retrying:

```bash
pkill -TERM -x fsr4cap.exe
```

The Maintenance tab also includes save backup and Steam integration actions. For Google
Drive backups, install `rclone`, create a remote named `gdrive` with `rclone config`,
then use **Maintenance → Google Drive save backup**. Set `BBPORT_GDRIVE_REMOTE` if a
different remote name is preferred, for example `my-drive:`.
**Add to Steam** opens Steam's non-Steam game dialog; select `~/.local/bin/bbport`.
