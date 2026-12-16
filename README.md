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

The launcher's **Maintenance** tab also provides optional FSR 4.1 asset generation.
Select the AMD Windows upscaler and loader DLLs for FSR 4.1.1 or 4.1.2, then start
generation. The DLLs remain user-provided and are not uploaded or committed; generated
assets are stored under `~/.local/share/bbport/assets/`.
