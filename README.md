# VIctory-M1Pro (Apple M1 Pro 16 GB)

**Source code only, nothing from the game.** You must supply your own copy of the game (`game_scarlett_master.exe`) and Apple's Game Porting Toolkit / Metal Shader Converter on your own machine. `cargo xtask policy` enforces that no game assets, shaders, dumps, or proprietary binaries are ever committed.

For ongoing updates, benchmarks, and notes on this M1 Pro 16 GB configuration, see **[pragyaangaur/VIctory-macOS#632](https://github.com/pragyaangaur/VIctory-macOS/issues/632)**.

## Prerequisites

- Apple Silicon Mac (tuned for **Apple M1 Pro, 16 GB Unified Memory**, `--console series-s`)
- CrossOver Wine 26.3.0 + Apple Game Porting Toolkit (D3DMetal 4.0-beta3) and Metal Shader Converter (`libmetalirconverter.dylib`)
- Rust toolchain with the `x86_64-pc-windows-gnullvm` target (`rustup target add x86_64-pc-windows-gnullvm`) and `llvm-mingw`
- Your own legally obtained copy of the game (`game_scarlett_master.exe`)

## How to Run

### 1. Environment & `wide-sites.txt`

Review `env.sh` and adjust `VICTORY_PROJECT_DIR` (plus the game executable path in `play-m1pro-16gb.sh` / `play-macbox-720p.sh` if using the root scripts directly):

```sh
. ./env.sh
```

Generate `wide-sites.txt` once from your game binary (splits 256-bit stores into 128-bit halves so Rosetta fault tracking does not hit `EmulateForward` crashes):

```sh
cargo xtask wide-stores /path/to/game_scarlett_master.exe > wide-sites.txt
```

### 2. Option A: Run with VIctory-macOS (D3DMetal + Wine)

Build the Windows guest runner (`victory.exe`) and native dependencies:

```sh
./setup.sh
cargo build --release -p victory --target x86_64-pc-windows-gnullvm
```

Warm the shader and Metal pipeline caches, then launch:

```sh
# Using the portable launcher (pass path to game_scarlett_master.exe):
./tools/macos/play-m1pro-16gb.sh /path/to/game_scarlett_master.exe --warm
./tools/macos/play-m1pro-16gb.sh /path/to/game_scarlett_master.exe

# Or using the root M1 Pro 16 GB launcher (uses env.sh + GTA VI (VIctory).app for macOS Game Mode):
./play-m1pro-16gb.sh --warm
./play-m1pro-16gb.sh
```

For faster 720p output on 16 GB:

```sh
VICTORY_OUTPUT=1280x720 VICTORY_PRESENT_MAX=1280x720 ./play-m1pro-16gb.sh
```

### 3. Option B: Run with `macbox-gdk` (Native Metal + Metal IR Converter, 720p)

Build `gdk-run.exe` and the native `macbox_metal.dll` bridge from `macbox-gdk/`:

```sh
cd macbox-gdk
./setup.sh
cargo build --release -p gdk-run --target x86_64-pc-windows-gnullvm
cd ..
```

Warm the DXIL shader cache and launch (automatically applies `macbox-720p-patches.txt`, `wide-sites.txt`, and launches via `GTA VI (VIctory).app` when `MACBOX_GAME_MODE=1`):

```sh
./play-macbox-720p.sh --warm
./play-macbox-720p.sh
```

## Upstream Repositories & Credits

This repository brings together code and vendored runner snapshots from:

- **[pragyaangaur/VIctory-macOS](https://github.com/pragyaangaur/VIctory-macOS)** — Primary macOS port at the repository root (incorporating M1 Pro 16 GB memory/relay/ray-skip optimizations and PRs `#381`, `#445`, `#456`, `#462`, `#495`, `#498`, `#517`, `#530`, `#535`, `#556`, `#567`, `#586`, `#589`, `#591`–`#593`, `#595`, `#597`, `#599`, `#600`, `#605`, `#606`, `#608`, `#610`, `#611`, `#614`, `#615`, `#620`, `#634`, `#637`, `#638`, `#643`, `#673`, `#677`, `#680`, `#682`, `#694`, `#1005`, `#1058`), plus an upstream AmericasLauncher snapshot (`2e23119b`) vendored under `runners/sources/victory-macos/`.
- **[0xjohnnydev/macbox-gdk](https://github.com/0xjohnnydev/macbox-gdk)** — Native Metal + Metal IR Converter runner, included both in `macbox-gdk/` (`test/m1-16gb-720p` @ `4ec4754` on top of upstream `c870988`, adding `MACBOX_TEXTURE_MAX_DIM` mip bias, Apple10 `0x697` IR converter flags, command-queue GPU error recovery, `MACBOX_PATCH_BYTES` runtime patch loader, `MACBOX_WRAP_GPU_ONLY=1`, and 64 MiB buffer heaps) and as an unmodified AmericasLauncher snapshot (`68188b2`) vendored under `runners/sources/macbox/`.
- **[halfwave50/VIctory-macOS-halfwave50](https://github.com/halfwave50/VIctory-macOS-halfwave50)** (`main-mac` @ `9f8a9b6`) — Base macOS fork, `VICTORY_FLIGHTS=1`, `VICTORY_FREE_LOCKS=1` (PR `#7`), PRs `#4`, `#6`, `#8`, and `VICTORY_RENDER_SCALE` (issue `#1`).
- **[advantyx/VIctyx](https://github.com/advantyx/VIctyx)** (`main`) — Write-combined copy-back skips (`VICTORY_WC_NO_BACK` / `VICTORY_WC_NO_BACK_MIN_KB` @ `69b3f09`, `7086565`), `VICTORY_PRELUDE_POOL` (`770ae7a`), and `VICTORY_RAY_SKIP` skinning pass (`b25591f`, `6d9d54c`).
- **[vix0e0e/VIctory-LITE](https://github.com/vix0e0e/VIctory-LITE)** (`main`) — Smart BC world texture mip capping (`VICTORY_TEXTURE_MAX_DIM` / `VICTORY_TEXTURE_MAX_DIM_AUX` @ `e66dcc2`), `[numthreads(8,8,1)]` `ambient_estimate` gather + CAS sharpen + dynamic aniso cap (`9f9de31`, adapted for Wine `vkd3d-shader 1.18`), and compute pipeline skip hashes (`99099e9`, `1d3507c`).
